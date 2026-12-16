import {roundedCallCharge} from "../../wallet/domain/call-funding.js";
import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type {
  SessionRecord,
  UserRecord,
} from "../../auth/application/ports.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";
import { InteractionGuard } from "../../blocks/index.js";
import type {
  CallActor,
  CallRecord,
  VideoRequestRecord,
} from "../domain/call-session.js";

type Tx = Prisma.TransactionClient;
import {UsageBilling} from '../../wallet/application/usage-billing.service.js';
type Pair = {
  now: Date;
  interaction: { blocked: boolean; version: string | null };
  users: UserRecord[];
  sessions: SessionRecord[];
  host:
    | {
        languages: string[];
        online_device_id: string | null;
        ready: boolean;
        eligible: boolean;
        video_eligible: boolean;
        video_enabled: boolean;
        effective_until: Date | null;
        presence_version: string;
      }
    | undefined;
};

@Injectable()
export class PrismaCallsRepository {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(InteractionGuard) private readonly interactions: InteractionGuard,
    @Inject(UsageBilling) readonly billing:UsageBilling,
  ) {}

  async clock(tx: Tx | Database = this.db) {
    const [row] = await tx.$queryRaw<
      { now: Date }[]
    >`SELECT clock_timestamp() AS now`;
    return row!.now;
  }

  async find(
    id: string,
    tx: Tx | Database = this.db,
  ): Promise<CallRecord | undefined> {
    return (
      await tx.$queryRaw<
        CallRecord[]
      >`SELECT * FROM call_sessions WHERE id=${id}::uuid`
    )[0];
  }
  async active(actor: CallActor) {
    const [call] = await this.db.$queryRaw<
      CallRecord[]
    >`SELECT c.* FROM call_sessions c
      JOIN call_participants p ON p.call_id=c.id WHERE p.user_id=${actor.userId}::uuid`;
    if (!call) return undefined;
    // Invitations belong to the session/device that owns the online lease.
    if (!this.owns(call, actor)) return undefined;
    return call;
  }
  async quickMatch(call: CallRecord) {
    const [attempt] = await this.db.$queryRaw<
      { attempt_id: string; match_result: string | null }[]
    >`SELECT attempt_id,match_result FROM quick_match_attempts
      WHERE caller_id=${call.caller_id}::uuid
        AND caller_device_id=${call.caller_device_id}::uuid
        AND attempt_id=${call.idempotency_key}::uuid
        AND call_id=${call.id}::uuid`;
    return attempt ?? null;
  }
  owns(call: CallRecord, actor: CallActor) {
    return (
      (call.caller_id === actor.userId &&
        call.caller_device_id === actor.deviceId &&
        call.caller_session_id === actor.sessionId) ||
      (call.host_id === actor.userId &&
        call.host_device_id === actor.deviceId &&
        call.host_session_id === actor.sessionId)
    );
  }
  authorize(
    call: CallRecord | undefined,
    actor: CallActor,
  ): asserts call is CallRecord {
    if (!call || ![call.caller_id, call.host_id].includes(actor.userId))
      throw new ApiError("CALL_NOT_FOUND", 404);
    if (!this.owns(call, actor))
      throw new ApiError("CALL_DEVICE_MISMATCH", 403);
  }

  /** Publication, sorted accounts, interaction pair, sorted sessions, host profile, then call row. */
  private async pair(
    tx: Tx,
    callerId: string,
    hostId: string,
    callerSession: string,
    hostSession?: string,
  ): Promise<Pair> {
    await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
    await this.interactions.lock(tx, callerId, hostId);
    const rows = await tx.$queryRaw<
      UserRecord[]
    >`SELECT * FROM users WHERE id IN (${callerId}::uuid,${hostId}::uuid) ORDER BY id FOR UPDATE`;
    const users = await Promise.all(
      rows.map((user) => withCurrentLegalConsent(tx, user)),
    );
    const [profile] = await tx.$queryRaw<
      { online_device_id: string | null }[]
    >`SELECT online_device_id FROM host_profiles WHERE user_id=${hostId}::uuid`;
    const sessions = hostSession
      ? await tx.$queryRaw<
          SessionRecord[]
        >`SELECT * FROM sessions WHERE id IN (${callerSession}::uuid,${hostSession}::uuid) ORDER BY id FOR UPDATE`
      : await tx.$queryRaw<
          SessionRecord[]
        >`SELECT * FROM sessions WHERE id=${callerSession}::uuid OR id=(
          SELECT id FROM sessions WHERE user_id=${hostId}::uuid AND device_id=${profile?.online_device_id ?? null}::uuid
          AND revoked_at IS NULL AND expires_at>clock_timestamp()
          AND ((SELECT availability_session_id FROM host_profiles WHERE user_id=${hostId}::uuid) IS NULL OR
            id=(SELECT availability_session_id FROM host_profiles WHERE user_id=${hostId}::uuid))
          ORDER BY created_at DESC,id DESC LIMIT 1) ORDER BY id FOR UPDATE`;
    const [host] = await tx.$queryRaw<
      NonNullable<Pair["host"]>[]
    >`SELECT p.languages,p.online_device_id,p.presence_version,host_availability_until(p) AS effective_until,
      EXISTS(SELECT 1 FROM discovery_hosts h WHERE h.id=p.user_id) AS ready,
      EXISTS(SELECT 1 FROM discovery_hosts h WHERE h.id=p.user_id AND h.online AND h.voice_enabled)
        AND COALESCE(host_availability_until(p)>clock_timestamp(),false) AS eligible,
      EXISTS(SELECT 1 FROM discovery_hosts h WHERE h.id=p.user_id AND h.online AND h.video_enabled)
        AND COALESCE(host_availability_until(p)>clock_timestamp(),false) AS video_eligible,
      p.video_enabled
      FROM host_profiles p WHERE p.user_id=${hostId}::uuid FOR UPDATE`;
    return { users, sessions, host, now: await this.clock(tx), interaction: await this.interactions.state(tx, callerId, hostId) };
  }
  private valid(
    pair: Pair,
    callerId: string,
    hostId: string,
    callerSession: string,
    hostSession: string,
    callerDevice: string,
    hostDevice: string,
  ) {
    const caller = pair.users.find((u) => u.id === callerId),
      host = pair.users.find((u) => u.id === hostId);
    const alive = (id: string, uid: string, device: string) =>
      pair.sessions.some(
        (s) =>
          s.id === id &&
          s.user_id === uid &&
          s.device_id === device &&
          !s.revoked_at &&
          s.expires_at.getTime() > pair.now.getTime(),
      );
    return (
      !!caller &&
      !!host &&
      !!pair.host?.ready &&
      caller.status === "ACTIVE" &&
      host.status === "ACTIVE" &&
      caller.role === "USER" &&
      host.role === "HOST" &&
      caller.onboarding_step === "DONE" &&
      !!caller.profile_completed_at &&
      !caller.legal_acceptance_required &&
      !host.legal_acceptance_required &&
      alive(callerSession, callerId, callerDevice) &&
      alive(hostSession, hostId, hostDevice)
    );
  }

  private async pendingWarning(tx:Tx,a:string,b:string) {
    const [row]=await tx.$queryRaw<{pending:boolean}[]>`SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id IN(${a}::uuid,${b}::uuid)
      AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`;
    return row.pending;
  }

  async create(actor: CallActor, hostId: string, key: string, mode: "voice" | "video" = "voice") {
    return this.db.$transaction((tx) => this.createInTransaction(tx, actor, hostId, key, mode));
  }

  /** Quick Match shares the exact admission, lock order, reservation and push transaction. */
  async createInTransaction(tx: Tx, actor: CallActor, hostId: string, key: string,
    mode: "voice" | "video", languages: string[] = [], retryExisting = true) {
    if (actor.userId === hostId) throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    const pair = await this.pair(tx, actor.userId, hostId, actor.sessionId);
    await this.interactions.assertCanInteract(tx, actor.userId, hostId);
    if (languages.length && !pair.host?.languages.some((code) => languages.includes(code)))
      throw new ApiError("QUICK_MATCH_LANGUAGE_CHANGED", 409);
    const [retry] = await tx.$queryRaw<
      CallRecord[]
    >`SELECT * FROM call_sessions WHERE caller_id=${actor.userId}::uuid
      AND caller_device_id=${actor.deviceId}::uuid AND idempotency_key=${key}::uuid`;
    if (retry) {
      if (!retryExisting) throw new ApiError("IDEMPOTENCY_CONFLICT", 409);
      if (
        retry.host_id !== hostId ||
        retry.initial_mode !== mode ||
        retry.caller_session_id !== actor.sessionId
      )
        throw new ApiError("IDEMPOTENCY_CONFLICT", 409);
      return retry;
    }
    // Account locks serialize fresh attempts; idempotent recovery never spends another allowance.
    const [attempts] = await tx.$queryRaw<{ total: number; pair: number; retry_at: Date | null; pair_retry_at: Date | null }[]>`
      SELECT count(*)::int total,count(*) FILTER (WHERE host_id=${hostId}::uuid)::int pair,
        min(created_at)+interval '1 minute' retry_at,
        min(created_at) FILTER (WHERE host_id=${hostId}::uuid)+interval '1 minute' pair_retry_at FROM call_sessions
      WHERE caller_id=${actor.userId}::uuid AND created_at>clock_timestamp()-interval '1 minute'`;
    if (attempts!.total >= 10 || attempts!.pair >= 3) {
      const retryAt = attempts!.pair >= 3 ? attempts!.pair_retry_at : attempts!.retry_at;
      throw new ApiError("CALL_RATE_LIMITED", 429, null,
        Math.max(1, Math.ceil(((retryAt?.getTime() ?? pair.now.getTime() + 60_000) - pair.now.getTime()) / 1000)));
    }
    if(await this.pendingWarning(tx,actor.userId,hostId))throw new ApiError('CALL_HOST_UNAVAILABLE',409);
    const hostSession = pair.sessions.find((s) => s.user_id === hostId);
    if (
      !hostSession ||
      !(mode === "video" ? pair.host?.video_eligible : pair.host?.eligible) ||
      !pair.host?.online_device_id ||
      hostSession.device_id !== pair.host.online_device_id ||
      !this.valid(
        pair,
        actor.userId,
        hostId,
        actor.sessionId,
        hostSession.id,
        actor.deviceId,
        hostSession.device_id,
      )
    )
      throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    // The interaction guard shares account/pair locks with block writes.
    const busy = await tx.$queryRaw<
      { user_id: string }[]
    >`SELECT user_id FROM call_participants
      WHERE user_id IN (${actor.userId}::uuid,${hostId}::uuid)`;
    if (busy.length)
      throw new ApiError(
        busy.some((p) => p.user_id === hostId)
          ? "CALL_HOST_BUSY"
          : "CALL_ALREADY_IN_CALL",
        409,
      );
    const id = randomUUID();
    const [call] = await tx.$queryRaw<CallRecord[]>`INSERT INTO call_sessions
      (id,caller_id,host_id,caller_session_id,host_session_id,host_availability_version,interaction_version,caller_device_id,host_device_id,idempotency_key,room_name,mode,initial_mode,video_grants_ready,ring_expires_at)
      VALUES(${id}::uuid,${actor.userId}::uuid,${hostId}::uuid,${actor.sessionId}::uuid,${hostSession.id}::uuid,${pair.host.presence_version}::uuid,${pair.interaction.version}::uuid,
        ${actor.deviceId}::uuid,${hostSession.device_id}::uuid,${key}::uuid,${"call_" + id},${mode},${mode},${mode === "video"},LEAST(clock_timestamp()+interval '30 seconds',${pair.host.effective_until})) RETURNING *`;
    await tx.$executeRaw`INSERT INTO call_participants(user_id,call_id) VALUES(${actor.userId}::uuid,${id}::uuid),(${hostId}::uuid,${id}::uuid)`;
    await this.billing.admitCall(tx,call!,actor.pricingVersion);
    await this.enqueuePush(tx, call!, "incoming");
    return call;
  }

  private async locked<T>(
    id: string,
    work: (tx: Tx, call: CallRecord, pair: Pair) => Promise<T>,
  ) {
    const original = await this.find(id);
    if (!original) throw new ApiError("CALL_NOT_FOUND", 404);
    return this.db.$transaction(async (tx) => {
      const pair = await this.pair(
        tx,
        original.caller_id,
        original.host_id,
        original.caller_session_id,
        original.host_session_id,
      );
      const [call] = await tx.$queryRaw<
        CallRecord[]
      >`SELECT * FROM call_sessions WHERE id=${id}::uuid FOR UPDATE`;
      return work(tx, call!, pair);
    });
  }
  private async enqueuePush(tx: Tx, call: CallRecord, event: "incoming" | "cancel") {
    await tx.$executeRaw`INSERT INTO call_push_deliveries(id,call_id,event,expires_at)
      VALUES(${randomUUID()}::uuid,${call.id}::uuid,${event},${call.ring_expires_at})
      ON CONFLICT(call_id,event) DO NOTHING`;
  }
  private revoked(call: CallRecord, pair: Pair) {
    return pair.interaction.blocked || pair.interaction.version !== call.interaction_version;
  }

  /** Durable generations also catch a lost event followed by unblock before the worker restarts. */
  async enforceBlocks(id: string) {
    return this.locked(id, (tx, call, pair) => this.revoked(call, pair)
      ? this.finish(tx, call, "BLOCKED") : Promise.resolve(call));
  }

  async between(a: string, b: string) {
    return this.db.$queryRaw<CallRecord[]>`SELECT * FROM call_sessions WHERE state<>'ENDED' AND
      ((caller_id=${a}::uuid AND host_id=${b}::uuid) OR (caller_id=${b}::uuid AND host_id=${a}::uuid))`;
  }
  private async quickMatchCancelled(tx: Tx, call: CallRecord) {
    const rows = await tx.$queryRaw<{ cancelled: boolean }[]>`SELECT true AS cancelled FROM quick_match_attempts
      WHERE caller_id=${call.caller_id}::uuid AND caller_device_id=${call.caller_device_id}::uuid
      AND attempt_id=${call.idempotency_key}::uuid AND call_id=${call.id}::uuid AND status='CANCELLED'`;
    return rows.length > 0;
  }

  private async finish(tx: Tx, call: CallRecord, reason: string) {
    if (call.state === "ENDED") return call;
    await this.billing.settleCall(tx,call,false,await this.clock(tx),true);
    const [ended] = await tx.$queryRaw<
      CallRecord[]
    >`UPDATE call_sessions SET state='ENDED',end_reason=${reason},
      ended_at=clock_timestamp(),version=version+1,cleanup_pending=true,
      cleanup_until=clock_timestamp()+interval '12 minutes',prepare_lease_id=NULL,prepare_lease_until=NULL,
      reconcile_at=clock_timestamp() WHERE id=${call.id}::uuid RETURNING *`;
    await tx.$executeRaw`UPDATE call_video_requests SET status='CANCELLED',resolved_at=clock_timestamp() WHERE call_id=${call.id}::uuid AND status='PENDING'`;
    await tx.$executeRaw`DELETE FROM call_participants WHERE call_id=${call.id}::uuid`;
    await this.enqueuePush(tx, call, "cancel");
    return ended;
  }
  async action(
    actor: CallActor,
    id: string,
    action: "accept" | "decline" | "end",
    reason: string,
  ) {
    return this.locked(id, async (tx, call, pair) => {
      this.authorize(call, actor);
      if (action !== "end" && actor.userId !== call.host_id)
        throw new ApiError("CALL_FORBIDDEN", 403);
      if (call.state === "ENDED") return call;
      if (this.revoked(call, pair)) return this.finish(tx, call, "BLOCKED");
      if (await this.quickMatchCancelled(tx, call)) {
        return this.finish(tx, call, call.state === "ACTIVE" ? "HUNG_UP" : "CANCELLED");
      }
      if (
        call.state === "RINGING" &&
        call.ring_expires_at.getTime() <= pair.now.getTime()
      )
        return this.finish(tx, call, "NO_ANSWER");
      if (action === "end") {
        if (reason === "NO_ANSWER")
          throw new ApiError("CALL_INVALID_TRANSITION", 409);
        if (
          reason === "CANCELLED" &&
          actor.userId !== call.caller_id
        )
          throw new ApiError("CALL_INVALID_TRANSITION", 409);
        // An outbound cancellation remains a leave intent if acceptance wins the race.
        return this.finish(tx, call, reason === "CANCELLED" && call.state === "ACTIVE" ? "HUNG_UP" : reason);
      }
      if (action === "decline") {
        if (call.state !== "RINGING")
          throw new ApiError("CALL_INVALID_TRANSITION", 409);
        if (reason === "NO_ANSWER")
          throw new ApiError("CALL_INVALID_TRANSITION", 409);
        return this.finish(tx, call, "DECLINED");
      }
      if (call.state !== "RINGING") return call;
      if(await this.pendingWarning(tx,call.caller_id,call.host_id))return this.finish(tx,call,'UNAVAILABLE');
      if (
        !(call.mode === "video"
          ? pair.host?.video_eligible
          : pair.host?.eligible) ||
        pair.host?.online_device_id !== call.host_device_id ||
        (call.host_availability_version !== null && call.host_availability_version !== pair.host?.presence_version) ||
        !this.valid(
          pair,
          call.caller_id,
          call.host_id,
          call.caller_session_id,
          call.host_session_id,
          call.caller_device_id,
          call.host_device_id,
        )
      )
        return this.finish(tx, call, "UNAVAILABLE");
      // Revocation was checked under the same locks before acceptance or its retries.
      const [connecting] = await tx.$queryRaw<
        CallRecord[]
      >`UPDATE call_sessions SET state='CONNECTING',version=version+1,
        connect_expires_at=clock_timestamp()+interval '20 seconds',reconcile_at=clock_timestamp()
        WHERE id=${id}::uuid RETURNING *`;
      await this.enqueuePush(tx, call, "cancel");
      return connecting;
    });
  }
  async cancelOutbound(actor: CallActor, id: string) {
    return this.locked(id, (tx, call) => {
      this.authorize(call, actor);
      if (actor.userId !== call.caller_id) throw new ApiError("CALL_FORBIDDEN", 403);
      return this.finish(tx, call, call.state === "ACTIVE" ? "HUNG_UP" : "CANCELLED");
    });
  }

  async claimPreparation(id: string) {
    const lease = randomUUID();
    const claimed = await this.db
      .$executeRaw`UPDATE call_sessions SET prepare_lease_id=${lease}::uuid,
      prepare_lease_until=clock_timestamp()+interval '5 seconds'
      WHERE id=${id}::uuid AND state='CONNECTING' AND NOT room_ready
      AND connect_expires_at>clock_timestamp()
      AND (prepare_lease_until IS NULL OR prepare_lease_until<clock_timestamp())`;
    return claimed === 1 ? lease : undefined;
  }
  async ready(id: string, lease: string) {
    await this.db
      .$executeRaw`UPDATE call_sessions SET room_ready=true,prepare_lease_id=NULL,prepare_lease_until=NULL
      WHERE id=${id}::uuid AND state='CONNECTING' AND NOT room_ready
      AND prepare_lease_id=${lease}::uuid AND prepare_lease_until>clock_timestamp()
      AND connect_expires_at>clock_timestamp()`;
    return (await this.find(id))!;
  }
  async preparationFailed(id: string, lease: string) {
    return this.locked(id, (tx, call, pair) => {
      if (
        call.state !== "CONNECTING" ||
        call.room_ready ||
        call.prepare_lease_id !== lease ||
        !call.prepare_lease_until ||
        call.prepare_lease_until.getTime() <= pair.now.getTime()
      )
        return Promise.resolve(call);
      return this.finish(tx, call, "DROPPED");
    });
  }
  async terminate(id: string, reason: string) {
    return this.locked(id, (tx, call) => this.finish(tx, call, reason));
  }

  async cleanupSucceeded(id: string) {
    // A confirmed close starts the rejoin grace. Repeated successful checks do not extend it forever.
    await this.db.$executeRaw`UPDATE call_sessions SET
      cleanup_until=CASE WHEN cleanup_pending THEN clock_timestamp()+interval '12 minutes' ELSE cleanup_until END,
      cleanup_pending=false WHERE id=${id}::uuid AND state='ENDED'`;
  }
  async cleanupFailed(id: string) {
    // Failed termination remains durable even when the original rejoin grace has elapsed.
    await this.db.$executeRaw`UPDATE call_sessions SET cleanup_pending=true
      WHERE id=${id}::uuid AND state='ENDED'`;
  }

  async reconcile(original: CallRecord, ready: boolean | undefined) {
    return this.locked(original.id, async (tx, call, pair) => {
      if (call.state === "ENDED") return call;
      if (this.revoked(call, pair)) return this.finish(tx, call, "BLOCKED");
      if (await this.quickMatchCancelled(tx, call)) {
        return this.finish(tx, call, call.state === "ACTIVE" ? "HUNG_UP" : "CANCELLED");
      }
      if (
        !this.valid(
          pair,
          call.caller_id,
          call.host_id,
          call.caller_session_id,
          call.host_session_id,
          call.caller_device_id,
          call.host_device_id,
        )
      )
        return this.finish(tx, call, "UNAVAILABLE");
      if (call.state === "RINGING") {
        if (call.ring_expires_at.getTime() <= pair.now.getTime())
          return this.finish(tx, call, "NO_ANSWER");
        if (
          !(call.mode === "video"
            ? pair.host?.video_eligible
            : pair.host?.eligible) ||
          pair.host?.online_device_id !== call.host_device_id ||
          (call.host_availability_version !== null && call.host_availability_version !== pair.host?.presence_version)
        )
          return this.finish(tx, call, "UNAVAILABLE");
        return call;
      }
      await this.expireVideo(tx, call.id);
      // Never apply an observation obtained before a concurrent state transition.
      if (call.version !== original.version) return call;
      if(!await this.billing.settleCall(tx,call,ready,pair.now))return this.finish(tx,call,'BALANCE_EXHAUSTED');
      if (call.state === "CONNECTING") {
        if (call.connect_expires_at!.getTime() <= pair.now.getTime())
          return this.finish(tx, call, "DROPPED");
        if (ready) {
          const [active] = await tx.$queryRaw<
            CallRecord[]
          >`UPDATE call_sessions SET state='ACTIVE',connected_at=clock_timestamp(),
            disconnected_at=NULL,version=version+1 WHERE id=${call.id}::uuid RETURNING *`;
          return active;
        }
      } else {
        if (ready === true) {
          await tx.$executeRaw`UPDATE call_sessions SET disconnected_at=NULL WHERE id=${call.id}::uuid`;
        } else {
          // Provider failures are bounded too; no durable call remains live forever.
          await tx.$executeRaw`UPDATE call_sessions SET disconnected_at=clock_timestamp(),version=version+1 WHERE id=${call.id}::uuid AND disconnected_at IS NULL`;
          const updated = (await this.find(call.id, tx))!;
          if (updated.disconnected_at!.getTime() + 10_000 <= pair.now.getTime())
            return this.finish(tx, updated, "DROPPED");
        }
      }
      return (await this.find(call.id, tx))!;
    });
  }
  private async expireVideo(tx: Tx, id: string) {
    const changed =
      await tx.$executeRaw`UPDATE call_video_requests SET status='TIMEOUT',resolved_at=clock_timestamp()
      WHERE call_id=${id}::uuid AND status='PENDING' AND expires_at<=clock_timestamp()`;
    if (changed)
      await tx.$executeRaw`UPDATE call_sessions SET version=version+1 WHERE id=${id}::uuid`;
  }
  async latestVideo(id: string, tx: Tx | Database = this.db) {
    return (
      await tx.$queryRaw<
        VideoRequestRecord[]
      >`SELECT * FROM call_video_requests WHERE call_id=${id}::uuid ORDER BY created_at DESC,id DESC LIMIT 1`
    )[0];
  }
  async mediaState(actor:CallActor,id:string,ready:boolean,video:boolean){
    return this.locked(id,async(tx,call)=>{this.authorize(call,actor);await this.billing.acknowledge(tx,call,actor.userId,ready,video);return call;});
  }
  async videoAllowed(call: CallRecord) {
    const [row] = await this.db.$queryRaw<
      { enabled: boolean }[]
    >`SELECT video_enabled AS enabled FROM host_profiles WHERE user_id=${call.host_id}::uuid`;
    return row?.enabled ?? false;
  }
  async requestVideo(actor: CallActor, id: string, key: string) {
    return this.locked(id, async (tx, call, pair) => {
      this.authorize(call, actor);
      if (actor.userId !== call.caller_id)
        throw new ApiError("CALL_FORBIDDEN", 403);
      if (this.revoked(call, pair)) throw new ApiError("INTERACTION_BLOCKED", 403);
      await this.expireVideo(tx, id);
      const [retry] = await tx.$queryRaw<
        VideoRequestRecord[]
      >`SELECT * FROM call_video_requests WHERE call_id=${id}::uuid AND request_key=${key}::uuid`;
      if (retry) return retry;
      if (call.state !== "ACTIVE")
        throw new ApiError("CALL_INVALID_TRANSITION", 409);
      if (call.mode !== "voice") throw new ApiError("CALL_NOT_VOICE", 409);
      if (
        !pair.host?.video_enabled ||
        !this.valid(
          pair,
          call.caller_id,
          call.host_id,
          call.caller_session_id,
          call.host_session_id,
          call.caller_device_id,
          call.host_device_id,
        )
      )
        throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
      const latest = await this.latestVideo(id, tx);
      if (latest?.status === "PENDING") return latest;
      const [count] = await tx.$queryRaw<
        { count: number }[]
      >`SELECT count(*)::int AS count FROM call_video_requests WHERE call_id=${id}::uuid`;
      if (count!.count >= 3) throw new ApiError("CALL_UPGRADE_LIMIT", 409);
      if (
        latest?.resolved_at &&
        ["DECLINED", "TIMEOUT"].includes(latest.status) &&
        latest.resolved_at.getTime() + 60_000 > pair.now.getTime()
      )
        throw new ApiError("CALL_UPGRADE_COOLDOWN", 409, null, 60);
      const [request] = await tx.$queryRaw<
        VideoRequestRecord[]
      >`INSERT INTO call_video_requests(id,call_id,request_key,expires_at)
        VALUES(${randomUUID()}::uuid,${id}::uuid,${key}::uuid,clock_timestamp()+interval '15 seconds') RETURNING *`;
      await tx.$executeRaw`UPDATE call_sessions SET version=version+1 WHERE id=${id}::uuid`;
      return request!;
    });
  }
  async answerVideo(
    actor: CallActor,
    id: string,
    requestId: string,
    action: "accept" | "decline" | "cancel",
  ) {
    return this.locked(id, async (tx, call, pair) => {
      this.authorize(call, actor);
      if (
        actor.userId !== (action === "cancel" ? call.caller_id : call.host_id)
      )
        throw new ApiError("CALL_FORBIDDEN", 403);
      if (call.state === "ENDED") throw new ApiError("CALL_ALREADY_ENDED", 409);
      if (this.revoked(call, pair)) return this.finish(tx, call, "BLOCKED");
      if (await this.quickMatchCancelled(tx, call)) {
        return this.finish(tx, call, call.state === "ACTIVE" ? "HUNG_UP" : "CANCELLED");
      }
      await this.expireVideo(tx, id);
      const [request] = await tx.$queryRaw<
        VideoRequestRecord[]
      >`SELECT * FROM call_video_requests WHERE call_id=${id}::uuid AND id=${requestId}::uuid`;
      if (!request) throw new ApiError("CALL_UPGRADE_GONE", 409);
      const target =
        action === "accept"
          ? "ACCEPTED"
          : action === "decline"
            ? "DECLINED"
            : "CANCELLED";
      if(action==='accept'&&call.billing_mode==='PAID_TEST'){
        const [billing]=await tx.$queryRaw<{pricing_version_id:string;reserved_subunits:bigint;customer_accrual_numerator:bigint;charged_subunits:bigint}[]>`SELECT pricing_version_id,reserved_subunits,customer_accrual_numerator,charged_subunits FROM call_billing_states WHERE call_id=${id}::uuid`;
        const [pricing]=await tx.$queryRaw<import("../../wallet/domain/wallet-types.js").WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${billing!.pricing_version_id}::uuid`;
        const balance=await this.billing.wallet.account(tx,call.caller_id,'SPENDING','DIAMOND_SUBUNIT',true);
        if(balance.frozen||this.billing.wallet.available(balance,pricing!)+billing!.reserved_subunits<(pricing!.billing_policy==="WHOLE_DIAMOND_SECONDS"?roundedCallCharge(billing!.customer_accrual_numerator+pricing!.video_subunits_per_minute,pricing!.subunits_per_diamond)-billing!.charged_subunits:pricing!.video_subunits_per_minute/60n))throw new ApiError('CALL_INSUFFICIENT_BALANCE',409);
      }
      if (request.status === target) return (await this.find(id, tx))!;
      if (
        request.status !== "PENDING" ||
        call.mode !== "voice" ||
        call.state !== "ACTIVE"
      )
        throw new ApiError("CALL_UPGRADE_GONE", 409);
      if (
        action === "accept" &&
        (!pair.host?.video_enabled ||
          !this.valid(
            pair,
            call.caller_id,
            call.host_id,
            call.caller_session_id,
            call.host_session_id,
            call.caller_device_id,
            call.host_device_id,
          ))
      )
        throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
      await tx.$executeRaw`UPDATE call_video_requests SET status=${target},resolved_at=clock_timestamp() WHERE id=${requestId}::uuid`;
      await tx.$executeRaw`UPDATE call_sessions SET version=version+1,mode=CASE WHEN ${action}='accept' THEN 'video' ELSE mode END WHERE id=${id}::uuid`;
      return (await this.find(id, tx))!;
    });
  }
  async videoGranted(id: string) {
    await this.db
      .$executeRaw`UPDATE call_sessions SET video_grants_ready=true WHERE id=${id}::uuid AND mode='video' AND state IN ('CONNECTING','ACTIVE')`;
    return (await this.find(id))!;
  }
  async videoRequestCount(id: string) {
    return (
      await this.db.$queryRaw<
        { count: number }[]
      >`SELECT count(*)::int AS count FROM call_video_requests WHERE call_id=${id}::uuid`
    )[0]!.count;
  }
  async claim() {
    const lease = randomUUID();
    return this.db.$queryRaw<
      Array<CallRecord & { lease_id: string }>
    >`UPDATE call_sessions SET lease_id=${lease}::uuid,
      lease_until=clock_timestamp()+interval '15 seconds' WHERE id IN (
        SELECT id FROM call_sessions WHERE reconcile_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp())
        AND (state<>'ENDED' OR cleanup_pending OR cleanup_until>clock_timestamp()) ORDER BY CASE WHEN billing_mode='PAID_TEST' AND state<>'ENDED' THEN 0 ELSE 1 END,reconcile_at FOR UPDATE SKIP LOCKED LIMIT 10) RETURNING *`;
  }
  async release(id: string, lease: string) {
    await this.db
      .$executeRaw`UPDATE call_sessions SET lease_id=NULL,lease_until=NULL,
      reconcile_at=clock_timestamp()+CASE WHEN state='ENDED' THEN interval '3 seconds' ELSE interval '1 second' END
      WHERE id=${id}::uuid AND lease_id=${lease}::uuid`;
  }
  async peerPhoto(actor: CallActor, id: string) {
    const call = await this.find(id);
    this.authorize(call, actor);
    const peerId =
      actor.userId === call.host_id ? call.caller_id : call.host_id;
    const interaction = await this.interactions.state(this.db, actor.userId, peerId);
    if (interaction.blocked || interaction.version !== call.interaction_version)
      throw new ApiError("CALL_PHOTO_NOT_FOUND", 404);
    // Only a proven participant may read the other participant's approved avatar.
    // Bind media RLS to the server-derived owner, never to an owner supplied by the client.
    const [peer] = await this.db.mediaOwner(
      peerId,
      (tx) => tx.$queryRaw<
        { object_key: string | null; avatar_preset_id: string | null }[]
      >`SELECT a.object_key,u.avatar_preset_id FROM users u
      LEFT JOIN media_assets a ON a.id=u.avatar_asset_id AND a.user_id=u.id
        AND a.purpose='AVATAR' AND a.status='APPROVED' AND a.object_key IS NOT NULL
      WHERE u.id=${peerId}::uuid`,
    );
    if (peer?.object_key) return { key: peer.object_key, publicObject: false };
    if (peer?.avatar_preset_id)
      return {
        key: `presets/${peer.avatar_preset_id}.webp`,
        publicObject: true,
      };
    throw new ApiError("CALL_PHOTO_NOT_FOUND", 404);
  }

  async peer(id: string, callId: string) {
    const [peer] = await this.db.$queryRaw<
      {
        id: string;
        nickname: string | null;
        role: string;
        languages: string[];
        avatar_asset_id: string | null;
        avatar_preset_id: string | null;
      }[]
    >`
      SELECT u.id,u.nickname,u.role,
        CASE WHEN u.role='HOST' AND cardinality(p.languages)>0 THEN p.languages ELSE u.languages END AS languages,
        u.avatar_asset_id,u.avatar_preset_id FROM users u
      LEFT JOIN host_profiles p ON p.user_id=u.id WHERE u.id=${id}::uuid`;
    const version = peer!.avatar_asset_id ?? peer!.avatar_preset_id;
    return {
      id: peer!.id,
      name: peer!.nickname ?? "Dilki",
      photo_url: version
        ? `/calls/${callId}/peer-photo?v=${encodeURIComponent(version)}`
        : null,
      verified: peer!.role === "HOST",
      languages: peer!.languages,
    };
  }
}
