import { WalletService } from "../../wallet/application/wallet.service.js";
import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { createHash } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { CallActor } from "../domain/call-session.js";
import { CallConfig } from "../infrastructure/call-config.js";
import { PrismaCallsRepository } from "../infrastructure/prisma-calls.repository.js";
import { CallsService } from "./calls.service.js";

type Tx = Prisma.TransactionClient;
type MatchResult = "PREFERRED" | "FALLBACK" | "ANY";
type Attempt = {
  caller_session_id: string;
  request_hash: string | null;
  status: "SEARCHING" | "MATCHED" | "NO_HOSTS" | "CANCELLED";
  call_id: string | null;
  match_result: MatchResult | null;
  expired: boolean;
};

@Injectable()
export class QuickMatchService {
  constructor(
    @Inject(WalletService) private readonly wallet: WalletService,
    @Inject(Database) private readonly db: Database,
    @Inject(PrismaCallsRepository)
    private readonly repository: PrismaCallsRepository,
    @Inject(CallsService) private readonly calls: CallsService,
    @Inject(CallConfig) private readonly config: CallConfig,
  ) {}

  private gate(actor: CallActor) {
    if (!this.calls.enabled(actor.userId))
      throw new ApiError("CALL_FEATURE_UNAVAILABLE", 403);
  }

  private async caller(tx: Tx, actor: CallActor) {
    const rows = await tx.$queryRaw<
      { id: string }[]
    >`SELECT u.id FROM users u JOIN sessions s ON s.user_id=u.id
      WHERE u.id=${actor.userId}::uuid AND u.status='ACTIVE' AND u.role='USER' AND u.onboarding_step='DONE'
      AND u.profile_completed_at IS NOT NULL AND NOT u.legal_acceptance_required
      AND s.id=${actor.sessionId}::uuid AND s.device_id=${actor.deviceId}::uuid
      AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()`;
    if (!rows.length) throw new ApiError("CALL_FORBIDDEN", 403);
    const busy = await tx.$queryRaw<
      { user_id: string }[]
    >`SELECT user_id FROM call_participants WHERE user_id=${actor.userId}::uuid`;
    if (busy.length) throw new ApiError("CALL_ALREADY_IN_CALL", 409);
  }

  /** Only this attempt is serialized. Participant locks retain the normal call lock order. */
  private attempt<T>(
    actor: CallActor,
    id: string,
    cancelled: boolean,
    work: (tx: Tx, row: Attempt) => Promise<T>,
  ) {
    return this.db.$transaction(async (tx) => {
      await tx.$executeRaw`INSERT INTO quick_match_attempts(caller_id,caller_device_id,attempt_id,caller_session_id,status)
        VALUES(${actor.userId}::uuid,${actor.deviceId}::uuid,${id}::uuid,${actor.sessionId}::uuid,${cancelled ? "CANCELLED" : "SEARCHING"})
        ON CONFLICT(caller_id,caller_device_id,attempt_id) DO NOTHING`;
      const [row] = await tx.$queryRaw<
        Attempt[]
      >`SELECT *,expires_at<=clock_timestamp() AS expired FROM quick_match_attempts
        WHERE caller_id=${actor.userId}::uuid AND caller_device_id=${actor.deviceId}::uuid AND attempt_id=${id}::uuid FOR UPDATE`;
      if (row!.caller_session_id !== actor.sessionId)
        throw new ApiError("IDEMPOTENCY_CONFLICT", 409);
      return work(tx, row!);
    });
  }

  private state(row: Attempt) {
    if (row.status === "CANCELLED")
      throw new ApiError("QUICK_MATCH_CANCELLED", 409);
    if (row.status === "NO_HOSTS")
      throw new ApiError("QUICK_MATCH_NO_HOSTS_AVAILABLE", 409);
    if (row.status === "SEARCHING" && row.expired)
      throw new ApiError("QUICK_MATCH_EXPIRED", 409);
  }

  /** The admission allowlist bounds this pool; only IDs cross the candidate query.
   * Public TEST admission instead uses the same eligible-host query without enumerating every account.
   */
  private async candidates(
    actor: CallActor,
    mode: "voice" | "video",
    languages: string[],
    excluded: string[],
  ) {
    const admitted = [
      ...new Set([...this.config.accounts, ...this.wallet.accounts]),
    ].filter(
      (id) =>
        id !== actor.userId && !excluded.includes(id) && this.calls.enabled(id) &&
        this.wallet.admits(id) === this.wallet.admits(actor.userId),
    );
    const publicPool = this.wallet.allTestAccounts && this.wallet.admits(actor.userId);
    if (!publicPool && !admitted.length) return [];
    return this.db.$queryRaw<
      { id: string }[]
    >(Prisma.sql`SELECT h.id FROM host_profiles p
      JOIN LATERAL (SELECT * FROM discovery_hosts h WHERE h.id=p.user_id OFFSET 0) h ON true
      WHERE ${publicPool ? Prisma.sql`true` : Prisma.sql`p.user_id IN (${Prisma.join(admitted.map((id) => Prisma.sql`${id}::uuid`))})`}
      AND h.id<>${actor.userId}::uuid
      AND NOT (h.id=ANY(${excluded}::uuid[]))
      AND GREATEST(p.online_until,p.background_until)>statement_timestamp() AND h.online
      AND ${mode === "video" ? Prisma.sql`h.video_enabled` : Prisma.sql`h.voice_enabled`}
      AND ${languages.length ? Prisma.sql`p.languages && ARRAY[${Prisma.join(languages)}]::text[]` : Prisma.sql`true`}
      AND NOT EXISTS(SELECT 1 FROM call_participants c WHERE c.user_id=h.id)
      AND NOT EXISTS(SELECT 1 FROM user_blocks b WHERE (b.blocker_id=${actor.userId}::uuid AND b.blocked_id=h.id)
        OR (b.blocker_id=h.id AND b.blocked_id=${actor.userId}::uuid))
      ORDER BY random() LIMIT 8`);
  }

  async start(
    actor: CallActor,
    id: string,
    mode: "voice" | "video",
    requested: string[],
  ) {
    this.gate(actor);
    const languages = [...new Set(requested)].sort();
    const hash = createHash("sha256")
      .update(JSON.stringify({ mode, languages }))
      .digest("hex");
    const initial = await this.attempt(actor, id, false, async (tx, row) => {
      if (row.request_hash && row.request_hash !== hash)
        throw new ApiError("IDEMPOTENCY_CONFLICT", 409);
      this.state(row);
      if (row.status !== "MATCHED") await this.caller(tx, actor);
      await tx.$executeRaw`UPDATE quick_match_attempts SET request_hash=${hash}
        WHERE caller_id=${actor.userId}::uuid AND caller_device_id=${actor.deviceId}::uuid AND attempt_id=${id}::uuid`;
      return row;
    });
    if (initial.call_id)
      return this.response(actor, id, initial.call_id, initial.match_result!);
    const excluded: string[] = [];
    const changedLanguages: string[] = [];
    let preferred = languages.length > 0;
    for (let round = 0; round < 4; round++) {
      let candidates = await this.candidates(
        actor,
        mode,
        preferred ? languages : [],
        preferred ? [...excluded, ...changedLanguages] : excluded,
      );
      if (!candidates.length && preferred) {
        preferred = false;
        candidates = await this.candidates(actor, mode, [], excluded);
      }
      if (!candidates.length) {
        const existing = await this.attempt(
          actor,
          id,
          false,
          async (tx, row) => {
            this.state(row);
            if (row.call_id) return row;
            await this.caller(tx, actor);
            await tx.$executeRaw`UPDATE quick_match_attempts SET status='NO_HOSTS'
            WHERE caller_id=${actor.userId}::uuid AND caller_device_id=${actor.deviceId}::uuid AND attempt_id=${id}::uuid`;
            return null;
          },
        );
        if (existing?.call_id)
          return this.response(
            actor,
            id,
            existing.call_id,
            existing.match_result!,
          );
        throw new ApiError("QUICK_MATCH_NO_HOSTS_AVAILABLE", 409);
      }
      for (const host of candidates) {
        try {
          const matched = await this.attempt(
            actor,
            id,
            false,
            async (tx, row) => {
              this.state(row);
              if (row.call_id)
                return { callId: row.call_id, result: row.match_result! };
              if (!this.calls.enabled(host.id))
                throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
              // This transaction rolls back completely on contention, releasing failed pair locks.
              const call = await this.repository.createInTransaction(
                tx,
                actor,
                host.id,
                id,
                mode,
                preferred ? languages : [],
                false,
              );
              const result: MatchResult = languages.length
                ? preferred
                  ? "PREFERRED"
                  : "FALLBACK"
                : "ANY";
              await tx.$executeRaw`UPDATE quick_match_attempts SET status='MATCHED',call_id=${call.id}::uuid,match_result=${result}
              WHERE caller_id=${actor.userId}::uuid AND caller_device_id=${actor.deviceId}::uuid AND attempt_id=${id}::uuid`;
              return { callId: call.id, result };
            },
          );
          return this.response(actor, id, matched.callId, matched.result);
        } catch (error) {
          if (
            !(error instanceof ApiError) ||
            ![
              "CALL_HOST_BUSY",
              "CALL_HOST_UNAVAILABLE",
              "INTERACTION_BLOCKED",
              "QUICK_MATCH_LANGUAGE_CHANGED",
            ].includes(error.code)
          )
            throw error;
          if (error.code === "QUICK_MATCH_LANGUAGE_CHANGED")
            changedLanguages.push(host.id);
          else excluded.push(host.id);
        }
      }
    }
    // Contention is retryable; it is not evidence that the entire online pool is empty.
    throw new ApiError("QUICK_MATCH_BUSY", 503, null, 1);
  }

  private async response(
    actor: CallActor,
    id: string,
    callId: string,
    result: MatchResult,
  ) {
    return {
      ...(await this.calls.get(actor, callId)),
      attempt_id: id,
      match_result: result,
    };
  }

  async cancel(actor: CallActor, id: string) {
    const callId = await this.attempt(actor, id, true, async (tx, row) => {
      await tx.$executeRaw`UPDATE quick_match_attempts SET status='CANCELLED'
        WHERE caller_id=${actor.userId}::uuid AND caller_device_id=${actor.deviceId}::uuid AND attempt_id=${id}::uuid`;
      return row.call_id;
    });
    // A durable tombstone wins even if cancellation arrived before the start request.
    // Acknowledgment waits for call termination; a failed response can be retried safely.
    if (callId) await this.calls.cancelOutbound(actor, callId);
    return { cancelled: true };
  }
}
