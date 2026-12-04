import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/application/ports.js";
import { BlocksService } from "../../blocks/application/blocks.service.js";
import type { CreateReportRequest } from "../api/dto/create-report.request.js";

/** The longest comment kept, in user-perceived characters (the app counts graphemes too). */
export const reportCommentMax = 500;
const crockford = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
const segmenter = new Intl.Segmenter("en", { granularity: "grapheme" });

function caseRef() {
  const bytes = randomBytes(10);
  return "R-" + [...bytes].map((byte) => crockford[byte & 31]).join("");
}

@Injectable()
export class ReportsService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(BlocksService) private readonly blocks: BlocksService,
  ) {}

  /**
   * The person a PROFILE report is about: a host whose public profile exists. Being blocked by
   * the host does not stop a report; the reporter already saw the profile. Call contexts resolve
   * their other participant from durable records; chat participation uses the same rule.
   */
  private async profileTarget(
    tx: Prisma.TransactionClient | Database,
    reporterId: string,
    id: string,
  ) {
    if (id === reporterId) throw new ApiError("REPORT_SELF", 422);
    const [target] = await tx.$queryRaw<
      { id: string; nickname: string }[]
    >`SELECT h.id,h.nickname
      FROM discovery_hosts h WHERE h.id=${id}::uuid`;
    if (!target) throw new ApiError("REPORT_TARGET_NOT_FOUND", 404);
    return target;
  }

  private assertContext(kind: string) {
    if (!["PROFILE", "CALL", "CHAT"].includes(kind))
      throw new ApiError("REPORT_CONTEXT_UNSUPPORTED", 422, { context: kind });
  }

  private async contextTarget(
    tx: Prisma.TransactionClient | Database,
    reporterId: string,
    kind: string,
    id: string,
  ) {
    if (kind === "PROFILE") return this.profileTarget(tx, reporterId, id);
    if (kind === "CHAT") {
      const [target] = await tx.$queryRaw<
        { id: string; nickname: string }[]
      >`SELECT u.id,u.nickname FROM chat_threads c
        JOIN users u ON u.id=CASE WHEN c.user_id=${reporterId}::uuid THEN c.host_id ELSE c.user_id END
        WHERE c.id=${id}::uuid AND ${reporterId}::uuid IN(c.user_id,c.host_id)`;
      if (!target) throw new ApiError("REPORT_TARGET_NOT_FOUND", 404);
      return target;
    }
    // Account participation authorizes reports from active calls and call history, including after relogin.
    const [target] = await tx.$queryRaw<
      { id: string; nickname: string }[]
    >`SELECT u.id,u.nickname
      FROM call_sessions c JOIN users u ON u.id=CASE WHEN c.caller_id=${reporterId}::uuid THEN c.host_id ELSE c.caller_id END
      WHERE c.id=${id}::uuid AND ${reporterId}::uuid IN (c.caller_id,c.host_id)`;
    if (!target) throw new ApiError("REPORT_TARGET_NOT_FOUND", 404);
    return target;
  }

  async target(user: UserRecord, kind: string, id: string) {
    assertPostOnboardingAccess(user);
    this.assertContext(kind);
    const target = await this.contextTarget(
      this.db,
      user.id,
      kind,
      id.toLowerCase(),
    );
    return { target: { id: target.id, name: target.nickname } };
  }

  /** Files the report and blocks the target in one transaction. Retries with the same key return the same case. */
  async create(
    user: UserRecord,
    body: CreateReportRequest,
    idempotencyKey: string,
  ) {
    assertPostOnboardingAccess(user);
    this.assertContext(body.context.kind);
    const targetId = body.target_id.toLowerCase();
    const contextId = body.context.id.toLowerCase();
    if (body.context.kind === "PROFILE" && contextId !== targetId)
      throw new ApiError("VALIDATION_FAILED", 422, {
        fields: [{ path: "context.id", code: "TARGET_MISMATCH" }],
      });
    if (body.evidence_asset_ids?.length)
      throw new ApiError("REPORT_EVIDENCE_UNSUPPORTED", 422);
    const trimmed = body.comment?.trim() ?? "";
    if ([...segmenter.segment(trimmed)].length > reportCommentMax)
      throw new ApiError("VALIDATION_FAILED", 422, {
        fields: [{ path: "comment", code: "TOO_LONG" }],
      });
    const comment = trimmed.length ? trimmed : null;
    // Retain hashes of existing PROFILE attempts across the rollout.
    const identity = [targetId, body.reason, comment, body.context.kind];
    if (body.context.kind !== "PROFILE") identity.push(contextId);
    const requestHash = createHash("sha256")
      .update(JSON.stringify(identity))
      .digest("hex");

    const outcome = await this.db.$transaction(async (tx) => {
      const prior = await this.prior(tx, user.id, idempotencyKey, requestHash);
      if (prior) return { caseRef: prior, block: null };
      const target = await this.contextTarget(
        tx,
        user.id,
        body.context.kind,
        contextId,
      );
      if (target.id !== targetId)
        throw new ApiError("VALIDATION_FAILED", 422, {
          fields: [{ path: "target_id", code: "TARGET_MISMATCH" }],
        });
      const block = await this.blocks.blockIn(tx, user.id, targetId);
      for (let attempt = 0; attempt < 3; attempt++) {
        const [row] = await tx.$queryRaw<
          { case_ref: string }[]
        >`INSERT INTO user_reports
          (id,case_ref,reporter_id,target_id,reason,comment,context_kind,context_id,idempotency_key,request_hash)
          VALUES (${randomUUID()}::uuid,${caseRef()},${user.id}::uuid,${targetId}::uuid,${body.reason},${comment},
            ${body.context.kind},${contextId}::uuid,${idempotencyKey}::uuid,${requestHash})
          ON CONFLICT DO NOTHING RETURNING case_ref`;
        if (row)
          return {
            caseRef: row.case_ref,
            block: block.created ? block.blockedAt : null,
          };
        // A concurrent request with the same key committed first, or (rarely) the case reference collided.
        const raced = await this.prior(
          tx,
          user.id,
          idempotencyKey,
          requestHash,
        );
        if (raced) return { caseRef: raced, block: null };
      }
      throw new ApiError("SERVER_ERROR", 500);
    });
    if (outcome.block)
      await this.blocks.notify({
        blockerId: user.id,
        blockedId: targetId,
        blockedAt: outcome.block,
      });
    return { case_id: outcome.caseRef };
  }

  private async prior(
    tx: Prisma.TransactionClient,
    reporterId: string,
    key: string,
    requestHash: string,
  ) {
    const [row] = await tx.$queryRaw<
      { case_ref: string; request_hash: string }[]
    >`SELECT case_ref,request_hash
      FROM user_reports WHERE reporter_id=${reporterId}::uuid AND idempotency_key=${key}::uuid`;
    if (!row) return null;
    if (row.request_hash !== requestHash)
      throw new ApiError("IDEMPOTENCY_KEY_REUSED", 409);
    return row.case_ref;
  }
}
