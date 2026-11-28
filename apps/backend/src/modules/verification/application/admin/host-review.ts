import { randomUUID } from "node:crypto";
import type { Pool } from "pg";
import { StorageProvider } from "../../../uploads/infrastructure/storage.provider.js";
import {
  rejectReasons,
  verificationMediaDeadline,
  verificationPolicy,
} from "../../domain/verification-policy.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";

/** Migration credentials, never an app bearer token, authorize human review. Decisions are immutable. */
export async function reviewHostVerification(
  owner: Pool,
  id: string,
  reviewer: string,
  decision: "APPROVED" | "REJECTED",
  reason?: string,
  permanent = false,
) {
  if (
    !reviewer.trim() ||
    reviewer.length > 128 ||
    !["APPROVED", "REJECTED"].includes(decision) ||
    (decision === "REJECTED" &&
      !rejectReasons.includes(reason as (typeof rejectReasons)[number])) ||
    (decision === "APPROVED" && (reason !== undefined || permanent))
  )
    throw new Error("Invalid review decision");
  const client = await owner.connect();
  try {
    await client.query("BEGIN");
    const {
      rows: [role],
    } = await client.query("SELECT current_user AS role");
    if (
      role.role !== "dilki_owner" &&
      !/^dilki_admin(?:_[a-z0-9_]+)?$/.test(role.role)
    )
      throw new Error("Host review requires the migration role");
    const {
      rows: [found],
    } = await client.query(
      "SELECT user_id FROM host_verifications WHERE id=$1::uuid",
      [id],
    );
    if (!found) throw new ApiError("ADMIN_VERIFICATION_NOT_FOUND", 404);
    const {
      rows: [user],
    } = await client.query(
      "SELECT status FROM lock_host_for_review($1::uuid)",
      [found.user_id],
    );
    const {
      rows: [application],
    } = await client.query(
      "SELECT * FROM host_verifications WHERE id=$1::uuid FOR UPDATE",
      [id],
    );
    if (application.status !== "PENDING") {
      if (
        application.status === decision &&
        application.reason_code === (reason ?? null) &&
        application.permanent === permanent
      ) {
        await client.query("COMMIT");
        return application;
      }
      throw new ApiError("ADMIN_VERIFICATION_ALREADY_DECIDED", 409);
    }
    if (decision === "APPROVED" && user.status !== "ACTIVE")
      throw new ApiError("ADMIN_ACCOUNT_RESTRICTED", 409);
    const {
      rows: [saved],
    } = await client.query(
      `UPDATE host_verifications SET status=$2,reason_code=$3,permanent=$4,reviewer_id=$5,decided_at=now()
      WHERE id=$1::uuid RETURNING *`,
      [id, decision, reason ?? null, permanent, reviewer],
    );
    await client.query(
      `INSERT INTO host_verification_events(id,verification_id,reviewer_id,type,reason_code)
      VALUES($1::uuid,$2::uuid,$3,$4,$5)`,
      [randomUUID(), id, reviewer, decision, reason ?? null],
    );
    await client.query("COMMIT");
    return saved;
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

interface ReviewDetails {
  server_time: Date;
  id: string;
  user_id: string;
  public_id: string;
  nickname: string | null;
  status: string;
  submitted_at: Date;
  sla_due_at: Date;
  decided_at: Date | null;
  reviewer_id: string | null;
  reviewer_name: string | null;
  reason_code: string | null;
  permanent: boolean;
  language: string;
  sentences: string[];
  account_status: string;
  private_video: string | null;
  media_state: "available" | "expired" | "missing";
  expires_in: number | null;
  expires_at: string | null;
  deletion_due_at: string | null;
}
export function inspectHostVerification(
  owner: Pool,
  storage: StorageProvider,
  id: string,
  reviewer: string,
): Promise<ReviewDetails & { private_video: string }>;
export function inspectHostVerification(
  owner: Pool,
  storage: StorageProvider,
  id: string,
  reviewer: string,
  allowUnavailable: true,
): Promise<ReviewDetails>;
export async function inspectHostVerification(
  owner: Pool,
  storage: StorageProvider,
  id: string,
  reviewer: string,
  allowUnavailable = false,
): Promise<ReviewDetails> {
  if (!reviewer.trim() || reviewer.length > 128)
    throw new Error("Reviewer identity is required");
  const client = await owner.connect();
  try {
    await client.query("BEGIN");
    const {
      rows: [role],
    } = await client.query("SELECT current_user AS role");
    if (
      role.role !== "dilki_owner" &&
      !/^dilki_admin(?:_[a-z0-9_]+)?$/.test(role.role)
    )
      throw new Error("Host review requires the migration role");
    const {
      rows: [row],
    } = await client.query<
      ReviewDetails & { object_key: string | null; media_status: string }
    >(
      `SELECT statement_timestamp() AS server_time,v.id,v.user_id,v.status,v.submitted_at,v.sla_due_at,v.decided_at,v.reviewer_id,v.reason_code,v.permanent,
      c.language,c.sentences,m.object_key,m.status AS media_status,u.nickname,u.public_id,u.status AS account_status,
      COALESCE(a.name,v.reviewer_id) AS reviewer_name
      FROM host_verifications v JOIN host_verification_challenges c ON c.id=v.challenge_id
      JOIN media_assets m ON m.id=v.asset_id JOIN users u ON u.id=v.user_id
      LEFT JOIN admins a ON a.id::text=v.reviewer_id WHERE v.id=$1::uuid`,
      [id],
    );
    if (!row) throw new ApiError("ADMIN_VERIFICATION_NOT_FOUND", 404);
    const deadline = verificationMediaDeadline(row.decided_at);
    let expired = deadline !== null && deadline.getTime() <= Date.now();
    const missing = !row.object_key || row.media_status === "DELETED";
    if (!allowUnavailable && expired)
      throw new ApiError("HOST_VERIFICATION_MEDIA_EXPIRED", 410);
    if (!allowUnavailable && missing)
      throw new ApiError("ADMIN_VERIFICATION_MEDIA_UNAVAILABLE", 404);
    let access: Awaited<
      ReturnType<StorageProvider["reviewerLocation"]>
    > | null = null;
    if (!expired && !missing) {
      try {
        access = await storage.reviewerLocation(row.object_key!, deadline);
      } catch (error) {
        if (
          !allowUnavailable ||
          !(error instanceof ApiError) ||
          error.code !== "HOST_VERIFICATION_MEDIA_EXPIRED"
        )
          throw error;
        expired = true;
      }
    }
    await client.query(
      "INSERT INTO host_verification_events(id,verification_id,reviewer_id,type) VALUES($1::uuid,$2::uuid,$3,'VIEWED')",
      [randomUUID(), id, reviewer],
    );
    await client.query("COMMIT");
    const { object_key, media_status, ...application } = row;
    return {
      ...application,
      private_video: access?.location ?? null,
      media_state: expired ? "expired" : missing ? "missing" : "available",
      expires_in: access?.expires_in ?? null,
      expires_at: access?.expires_at ?? null,
      deletion_due_at: deadline?.toISOString() ?? null,
    };
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

/** Read-only rollout inventory. It never returns object locations or deletes bytes. */
export async function previewVerificationRetention(owner: Pool) {
  const client = await owner.connect();
  try {
    await client.query("BEGIN READ ONLY");
    const {
      rows: [role],
    } = await client.query("SELECT current_user AS role");
    if (
      role.role !== "dilki_owner" &&
      !/^dilki_admin(?:_[a-z0-9_]+)?$/.test(role.role)
    )
      throw new Error("Retention preview requires the migration role");
    const {
      rows: [summary],
    } = await client.query<{
      total: number;
      reviewed: number;
      unsubmitted: number;
    }>(
      `SELECT count(*)::int AS total,
      count(*) FILTER (WHERE v.id IS NOT NULL)::int AS reviewed,
      count(*) FILTER (WHERE v.id IS NULL)::int AS unsubmitted
      FROM media_assets m LEFT JOIN host_verifications v ON v.asset_id=m.id
      WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL
      AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours')
        OR v.decided_at<=now()-$1*interval '24 hours')`,
      [verificationPolicy.retentionDays],
    );
    const { rows: examples } = await client.query<{
      asset_id: string;
      application_id: string | null;
      review_status: string | null;
      decided_at: Date | null;
      deletion_due_at: Date;
    }>(
      `SELECT m.id AS asset_id,v.id AS application_id,v.status AS review_status,
      v.decided_at,CASE WHEN v.id IS NULL THEN m.created_at+interval '24 hours'
      ELSE v.decided_at+$1*interval '24 hours' END AS deletion_due_at
      FROM media_assets m LEFT JOIN host_verifications v ON v.asset_id=m.id
      WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL
      AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours') OR v.decided_at<=now()-$1*interval '24 hours')
      ORDER BY deletion_due_at,m.id LIMIT 20`,
      [verificationPolicy.retentionDays],
    );
    await client.query("COMMIT");
    return {
      dry_run: true,
      retention_days: verificationPolicy.retentionDays,
      ...summary,
      examples,
    };
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}
