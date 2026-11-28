import { Inject, Injectable } from "@nestjs/common";
import { AdminDatabase } from "../../../admin-access/index.js";
import { StorageProvider } from "../../../uploads/infrastructure/storage.provider.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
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
    ] = await Promise.all([
      this.db.pool
        .query(`SELECT count(*) FILTER(WHERE status='PENDING')::int AS pending,
        count(*) FILTER(WHERE status='PENDING' AND sla_due_at<=now())::int AS overdue,
        count(*) FILTER(WHERE status='APPROVED' AND decided_at>=(date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'))::int AS approved_today,
        count(*) FILTER(WHERE status='REJECTED' AND decided_at>=(date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'))::int AS rejected_today
        FROM host_verifications`),
      this.list({ status: "PENDING", limit: 5 }),
    ]);
    return {
      ...counts,
      oldest_pending: queue.items,
      server_time: new Date().toISOString(),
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
  async localVideo(id: string, reviewer: string) {
    if (!this.storage.config.local) throw new ApiError("NOT_FOUND", 404);
    const details = await inspectHostVerification(
      this.db.pool,
      this.storage,
      id,
      reviewer,
    );
    return details.private_video;
  }
}
