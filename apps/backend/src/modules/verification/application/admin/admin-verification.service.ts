import { Inject, Injectable } from "@nestjs/common";
import { AdminDatabase } from "../../../admin-access/index.js";
import { StorageProvider } from "../../../uploads/infrastructure/storage.provider.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
import { verificationMediaDeadline } from "../../domain/verification-policy.js";
import {
  inspectHostVerification,
  reviewHostVerification,
} from "./host-review.js";
import type {
  AdminListVerificationsRequest,
  AdminDecideVerificationRequest,
} from "../../api/admin/dto/admin-verification.dto.js";

@Injectable()
export class AdminVerificationService {
  constructor(
    @Inject(AdminDatabase) private readonly db: AdminDatabase,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  async list(query: AdminListVerificationsRequest) {
    const { status, cursor, limit } = query;
    const order = status === "PENDING" ? "ASC" : "DESC";
    const comparison = status === "PENDING" ? ">" : "<";
    const { rows } = await this.db.pool.query(
      `SELECT v.id,v.user_id,u.public_id,u.nickname,
      c.language,v.status,v.submitted_at,v.sla_due_at FROM host_verifications v
      JOIN users u ON u.id=v.user_id JOIN host_verification_challenges c ON c.id=v.challenge_id
      WHERE v.status=$1 AND ($2::uuid IS NULL OR (v.submitted_at,v.id) ${comparison}
        (SELECT submitted_at,id FROM host_verifications WHERE id=$2::uuid))
      ORDER BY v.submitted_at ${order},v.id ${order} LIMIT $3`,
      [status, cursor ?? null, limit + 1],
    );
    const items = rows.slice(0, limit);
    return {
      items,
      next_cursor: rows.length > limit ? (items.at(-1)!.id as string) : null,
    };
  }
  async dashboard() {
    const [
      {
        rows: [counts],
      },
      queue,
      activity,
      recent,
    ] = await Promise.all([
      this.db.pool.query(`SELECT
        (SELECT count(*)::int FROM host_verifications WHERE status='PENDING') AS pending,
        (SELECT count(*)::int FROM host_verifications WHERE status='PENDING' AND sla_due_at<=now()) AS overdue,
        (SELECT count(*)::int FROM host_verifications WHERE status='APPROVED' AND decided_at>=(date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata')) AS approved_today,
        (SELECT count(*)::int FROM host_verifications WHERE status='REJECTED' AND decided_at>=(date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata')) AS rejected_today,
        statement_timestamp() AS server_time`),
      this.list({ status: "PENDING", limit: 5 }),
      this.db.pool.query(`WITH days AS (
        SELECT generate_series((now() AT TIME ZONE 'Asia/Kolkata')::date-13,
          (now() AT TIME ZONE 'Asia/Kolkata')::date,interval '1 day')::date AS day
      ), submitted AS (
        SELECT (submitted_at AT TIME ZONE 'Asia/Kolkata')::date AS day,count(*)::int n
        FROM host_verifications WHERE submitted_at>=(((now() AT TIME ZONE 'Asia/Kolkata')::date-13)::timestamp AT TIME ZONE 'Asia/Kolkata') GROUP BY 1
      ), reviewed AS (
        SELECT (decided_at AT TIME ZONE 'Asia/Kolkata')::date AS day,count(*)::int n
        FROM host_verifications WHERE status IN('APPROVED','REJECTED')
          AND decided_at>=(((now() AT TIME ZONE 'Asia/Kolkata')::date-13)::timestamp AT TIME ZONE 'Asia/Kolkata') GROUP BY 1
      ) SELECT to_char(d.day,'YYYY-MM-DD') AS day,COALESCE(s.n,0)::int submitted,COALESCE(r.n,0)::int reviewed
      FROM days d LEFT JOIN submitted s USING(day) LEFT JOIN reviewed r USING(day) ORDER BY d.day`),
      this.db.pool
        .query(`SELECT v.id,u.public_id,u.nickname,v.status,v.decided_at
        FROM host_verifications v JOIN users u ON u.id=v.user_id
        WHERE v.status IN('APPROVED','REJECTED') AND v.decided_at IS NOT NULL
        ORDER BY v.decided_at DESC,v.id DESC LIMIT 5`),
    ]);
    return {
      ...counts,
      oldest_pending: queue.items,
      review_activity: activity.rows,
      recent_decisions: recent.rows,
    };
  }
  async get(id: string, reviewer: string) {
    const {
      private_video,
      media_state,
      expires_in,
      expires_at,
      deletion_due_at,
      ...details
    } = await inspectHostVerification(
      this.db.pool,
      this.storage,
      id,
      reviewer,
      true,
    );
    return {
      ...details,
      video: {
        kind:
          media_state === "available"
            ? this.storage.config.local
              ? "local"
              : "signed"
            : media_state,
        url: this.storage.config.local ? null : private_video,
        expires_at,
        deletion_due_at,
      },
    };
  }
  async decide(
    id: string,
    reviewer: string,
    body: AdminDecideVerificationRequest,
  ) {
    if (
      (body.decision === "REJECTED" && !body.reason_code) ||
      (body.decision === "APPROVED" && body.reason_code !== undefined)
    )
      throw new ApiError("ADMIN_DECISION_INVALID", 422);
    const row = await reviewHostVerification(
      this.db.pool,
      id,
      reviewer,
      body.decision,
      body.reason_code,
    );
    return { id: row.id as string, status: row.status as string };
  }
  async localVideo(id: string) {
    if (!this.storage.config.local) throw new ApiError("NOT_FOUND", 404);
    // Review opening/reload records VIEWED; byte-range requests only recheck access and retention.
    const {
      rows: [video],
    } = await this.db.pool.query(
      `SELECT v.decided_at,m.object_key,m.status FROM host_verifications v
      JOIN media_assets m ON m.id=v.asset_id WHERE v.id=$1::uuid`,
      [id],
    );
    if (!video) throw new ApiError("ADMIN_VERIFICATION_NOT_FOUND", 404);
    const deadline = verificationMediaDeadline(video.decided_at);
    if (deadline && deadline.getTime() <= Date.now())
      throw new ApiError("HOST_VERIFICATION_MEDIA_EXPIRED", 410);
    if (!video.object_key || video.status === "DELETED")
      throw new ApiError("ADMIN_VERIFICATION_MEDIA_UNAVAILABLE", 404);
    return (await this.storage.reviewerLocation(video.object_key, deadline))
      .location;
  }
}
