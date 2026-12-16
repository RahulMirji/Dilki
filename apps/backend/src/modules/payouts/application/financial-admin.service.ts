import { Inject, Injectable } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import type { PoolClient } from "pg";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { AdminDatabase, type AdminRequest } from "../../admin-access/index.js";
import { RazorpayXGateway } from "../infrastructure/razorpayx-gateway.js";
import {
  WithdrawalsService,
  type PayoutReconcileResult,
} from "./withdrawals.service.js";
import {
  financialCursor,
  financialDate,
  financialHash,
  financialInvalid,
  financialLimit,
  financialReason,
  financialSearch,
  financialUuid,
  nextFinancialCursor,
} from "./admin-financial-query.js";
import type {
  FinancialPageQuery,
  FinancialWithdrawalQuery,
} from "../api/dto/admin-financial.dto.js";

type Principal = AdminRequest["admin"];
type FinancialRow = {
  id: string;
  account_id: string;
  public_id: string;
  nickname: string | null;
  role: string;
  account_status: string;
  amount_paise: string;
  net_paise: string;
  fee_paise: string;
  withholding_paise: string;
  provider_fees_paise: string;
  provider_tax_paise: string;
  status: string;
  funds_status: string;
  destination: {
    method_type: string;
    masked_account: string;
    method_id: string;
    version: number;
  };
  payout_mode: string;
  provider_id: string | null;
  provider_status: string | null;
  utr: string | null;
  failure_code: string | null;
  uncertain: boolean;
  attempts: number;
  accepted_at: Date;
  updated_at: Date;
  completed_at: Date | null;
  next_withdrawal_at: Date;
  event_review: boolean;
  active_operation_id: string | null;
};
type OperationRow = {
  id: string;
  withdrawal_id: string;
  actor_id: string;
  session_id: string;
  auth_version: number;
  request_key: string;
  request_hash: string;
  reason: string;
  state: string;
  outcome: string | null;
  attempts: number;
  lease_id: string | null;
  lease_until: Date | null;
  accepted_at: Date;
  updated_at: Date;
  completed_at: Date | null;
  next_attempt_at: Date;
  deadline_at: Date;
};
const attentionSql = `(w.status='REVIEW' OR w.uncertain OR w.failure_code='PAYOUT_EVIDENCE_MISMATCH' OR EXISTS(SELECT 1 FROM payout_webhook_events e WHERE e.provider_id=w.provider_id AND e.state='REVIEW'))`;
const financialSelect = `SELECT w.id,w.account_id,u.public_id,u.nickname,u.role,u.status account_status,
 w.amount_paise::text,w.net_paise::text,w.fee_paise::text,w.withholding_paise::text,w.provider_fees_paise::text,w.provider_tax_paise::text,
 w.status,w.funds_status,w.destination,w.provider_request->>'mode' payout_mode,w.provider_id,w.provider_status,w.utr,w.failure_code,w.uncertain,w.attempts,
 w.accepted_at,w.updated_at,w.completed_at,w.next_withdrawal_at,
 EXISTS(SELECT 1 FROM payout_webhook_events e WHERE e.provider_id=w.provider_id AND e.state='REVIEW') event_review,
 (SELECT o.id FROM payout_reconcile_operations o WHERE o.withdrawal_id=w.id AND o.state IN('QUEUED','RUNNING')) active_operation_id
 FROM host_withdrawals w JOIN users u ON u.id=w.account_id`;

@Injectable()
export class FinancialAdminService {
  constructor(
    @Inject(AdminDatabase) private readonly admin: AdminDatabase,
    @Inject(WithdrawalsService)
    private readonly withdrawals: WithdrawalsService,
    @Inject(RazorpayXGateway) private readonly gateway: RazorpayXGateway,
  ) {}
  private async authorize(principal: Principal, client?: PoolClient) {
    if (!principal.payout_review)
      throw new ApiError("ADMIN_PAYOUT_REVIEW_FORBIDDEN", 403);
    const { rows } = await (client ?? this.admin.pool).query(
      `SELECT a.id FROM admins a JOIN admin_sessions s ON s.admin_id=a.id
   WHERE a.id=$1::uuid AND s.id=$2::uuid AND s.token_hash=$3 AND a.active AND a.payout_review
   AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp() AND s.auth_version=a.auth_version${client ? " FOR SHARE OF s" : ""}`,
      [principal.id, principal.session_id, principal.token_hash],
    );
    if (!rows.length) throw new ApiError("ADMIN_PAYOUT_REVIEW_FORBIDDEN", 403);
  }
  private view(row: FinancialRow) {
    const attention_reasons: string[] = [];
    if (row.status === "REVIEW") attention_reasons.push("MANUAL_REVIEW");
    if (row.uncertain) attention_reasons.push("PROVIDER_OUTCOME_UNKNOWN");
    if (row.failure_code === "PAYOUT_EVIDENCE_MISMATCH")
      attention_reasons.push(row.failure_code);
    if (row.event_review) attention_reasons.push("PROVIDER_EVENT_REVIEW");
    const block_reasons: string[] = [];
    if (["FAILED", "CANCELLED", "REVERSED"].includes(row.status))
      block_reasons.push("PAYOUT_TERMINAL");
    if (!row.provider_id && row.attempts > 0)
      block_reasons.push("PAYOUT_OUTCOME_UNKNOWN");
    if (this.gateway.mode === "disabled")
      block_reasons.push("PAYOUTS_UNAVAILABLE");
    if (
      !row.provider_id &&
      (this.withdrawals.env.values.PAYOUTS_DISPATCH_ENABLED === "false" ||
        !this.gateway.admits(row.account_id))
    )
      block_reasons.push("DISPATCH_PAUSED");
    if (row.active_operation_id) block_reasons.push("RECONCILIATION_ACTIVE");
    return {
      id: row.id,
      account_id: row.account_id,
      applicant: {
        id: row.account_id,
        public_id: row.public_id,
        nickname: row.nickname,
        role: row.role,
        account_status: row.account_status,
      },
      account_status: row.account_status,
      realm: "TEST",
      amount_paise: row.amount_paise,
      net_paise: row.net_paise,
      fee_paise: row.fee_paise,
      tds_paise: row.withholding_paise,
      gst_paise: "0",
      provider_fees_paise: row.provider_fees_paise,
      provider_tax_paise: row.provider_tax_paise,
      status: row.status,
      funds_status: row.funds_status,
      destination: {
        method_type: row.destination.method_type,
        masked_account: row.destination.masked_account,
        method_id: row.destination.method_id,
        version: row.destination.version,
      },
      payout_mode: row.payout_mode,
      provider_id: row.provider_id,
      provider_status: row.provider_status,
      utr: row.utr,
      failure_code: row.failure_code,
      uncertain: row.uncertain,
      attempts: row.attempts,
      accepted_at: row.accepted_at.toISOString(),
      updated_at: row.updated_at.toISOString(),
      completed_at: row.completed_at?.toISOString() ?? null,
      next_withdrawal_at: row.next_withdrawal_at.toISOString(),
      attention: attention_reasons.length > 0,
      attention_reasons,
      allowed_actions: block_reasons.length ? [] : ["RECONCILE"],
      block_reasons,
      active_operation_id: row.active_operation_id,
    };
  }
  async list(principal: Principal, query: FinancialWithdrawalQuery = {}) {
    await this.authorize(principal);
    const filter = {
      tab: query.tab ?? "ALL",
      status: query.status ?? null,
      funds_status: query.funds_status ?? null,
      provider_status: financialSearch(query.provider_status),
      account: financialSearch(query.account),
      q: financialSearch(query.q),
      from: financialDate(query.from),
      to: financialDate(query.to),
      limit: financialLimit(query.limit),
    };
    if (
      !["ATTENTION", "IN_PROGRESS", "COMPLETED", "FAILED", "ALL"].includes(
        filter.tab,
      ) ||
      (filter.from && filter.to && filter.from > filter.to)
    )
      throw financialInvalid();
    const cursor = financialCursor(query.cursor, filter),
      values: unknown[] = [],
      where = ["w.realm='TEST'"];
    const param = (value: unknown) => {
      values.push(value);
      return "$" + values.length;
    };
    if (filter.tab === "ATTENTION") where.push(attentionSql);
    if (filter.tab === "IN_PROGRESS")
      where.push(
        "w.status IN('REQUESTED','SUBMITTING','PENDING_APPROVAL','QUEUED','PROCESSING')",
      );
    if (filter.tab === "COMPLETED") where.push("w.status='COMPLETED'");
    if (filter.tab === "FAILED")
      where.push("w.status IN('FAILED','CANCELLED','REVERSED')");
    if (filter.status) where.push(`w.status=${param(filter.status)}`);
    if (filter.funds_status)
      where.push(`w.funds_status=${param(filter.funds_status)}`);
    if (filter.provider_status)
      where.push(`w.provider_status=${param(filter.provider_status)}`);
    if (filter.account) {
      const p = param(filter.account);
      where.push(`(w.account_id::text=${p} OR u.public_id=${p})`);
    }
    if (filter.q) {
      const p = param(filter.q);
      where.push(`(w.id::text=${p} OR w.provider_id=${p} OR w.utr=${p})`);
    }
    if (filter.from)
      where.push(`w.accepted_at>=${param(filter.from)}::timestamptz`);
    if (filter.to)
      where.push(`w.accepted_at<=${param(filter.to)}::timestamptz`);
    if (cursor)
      where.push(
        `(w.accepted_at,w.id)<(${param(cursor.at)}::timestamptz,${param(cursor.id)}::uuid)`,
      );
    const { rows } = await this.admin.pool.query<FinancialRow>(
      `${financialSelect} WHERE ${where.join(" AND ")} ORDER BY w.accepted_at DESC,w.id DESC LIMIT ${param(filter.limit + 1)}`,
      values,
    );
    const page = rows.slice(0, filter.limit),
      last = page.at(-1);
    return {
      items: page.map((row) => this.view(row)),
      next_cursor:
        rows.length > filter.limit && last
          ? nextFinancialCursor(filter, last.accepted_at, last.id)
          : null,
      mode: this.gateway.mode,
      realm: "TEST",
    };
  }
  async detail(principal: Principal, id: string) {
    id = financialUuid(id);
    await this.authorize(principal);
    const {
      rows: [row],
    } = await this.admin.pool.query<FinancialRow>(
      `${financialSelect} WHERE w.id=$1::uuid AND w.realm='TEST'`,
      [id],
    );
    if (!row) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
    const [
      {
        rows: [hold],
      },
      { rows: journals },
    ] = await Promise.all([
      this.admin.pool.query(
        `SELECT amount_paise::text,state FROM host_withdrawal_holds WHERE withdrawal_id=$1::uuid`,
        [id],
      ),
      this.admin.pool.query(
        `SELECT id,source,source_id,created_at FROM ledger_journals WHERE realm='TEST' AND unit='INR_PAISE' AND source IN('WITHDRAWAL','WITHDRAWAL_REVERSAL') AND source_id=$1 ORDER BY created_at,id LIMIT 4`,
        [id],
      ),
    ]);
    return {
      ...this.view(row),
      hold: hold ?? null,
      journals: journals.map((j) => ({
        ...j,
        created_at: j.created_at.toISOString(),
      })),
    };
  }
  async events(
    principal: Principal,
    id: string,
    query: FinancialPageQuery = {},
  ) {
    id = financialUuid(id);
    await this.authorize(principal);
    const exists = await this.admin.pool.query(
      "SELECT id FROM host_withdrawals WHERE id=$1::uuid AND realm='TEST'",
      [id],
    );
    if (!exists.rowCount) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
    const filter = { withdrawal: id, limit: financialLimit(query.limit) },
      cursor = financialCursor(query.cursor, filter);
    const { rows } = await this.admin.pool.query(
      `SELECT e.id,e.actor,a.name actor_name,e.action,e.reason,e.created_at,e.kyc_revision,e.method_version,e.public_reason_code FROM payout_audit_events e LEFT JOIN admins a ON a.id::text=e.actor
   WHERE e.entity_id=$1::uuid AND ($2::timestamptz IS NULL OR (e.created_at,e.id)<($2::timestamptz,$3::uuid)) ORDER BY e.created_at DESC,e.id DESC LIMIT $4`,
      [id, cursor?.at ?? null, cursor?.id ?? null, filter.limit + 1],
    );
    const page = rows.slice(0, filter.limit),
      last = page.at(-1);
    return {
      items: page.map((r) => ({
        ...r,
        created_at: r.created_at.toISOString(),
      })),
      next_cursor:
        rows.length > filter.limit && last
          ? nextFinancialCursor(filter, last.created_at, last.id)
          : null,
    };
  }
  async summary(principal: Principal) {
    const result: {
      kyc_pending: number | null;
      withdrawals_attention: number | null;
    } = { kyc_pending: null, withdrawals_attention: null };
    if (principal.kyc_review) {
      const { rows } = await this.admin.pool.query(
        `SELECT count(*)::integer n FROM host_financial_kyc k WHERE k.status='IN_REVIEW' AND EXISTS(SELECT 1 FROM admins a JOIN admin_sessions s ON s.admin_id=a.id WHERE a.id=$1::uuid AND s.id=$2::uuid AND s.token_hash=$3 AND a.active AND a.kyc_review AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp() AND s.auth_version=a.auth_version)`,
        [principal.id, principal.session_id, principal.token_hash],
      );
      const authorized = await this.admin.pool.query(
        `SELECT 1 FROM admins a JOIN admin_sessions s ON s.admin_id=a.id WHERE a.id=$1::uuid AND s.id=$2::uuid AND s.token_hash=$3 AND a.active AND a.kyc_review AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp() AND s.auth_version=a.auth_version`,
        [principal.id, principal.session_id, principal.token_hash],
      );
      if (authorized.rowCount) result.kyc_pending = rows[0].n;
    }
    if (principal.payout_review) {
      await this.authorize(principal);
      result.withdrawals_attention = (
        await this.admin.pool.query(
          `SELECT count(*)::integer n FROM host_withdrawals w WHERE w.realm='TEST' AND ${attentionSql}`,
        )
      ).rows[0].n;
    }
    return result;
  }
  private operationView(row: OperationRow) {
    return {
      id: row.id,
      withdrawal_id: row.withdrawal_id,
      request_key: row.request_key,
      state: row.state,
      outcome: row.outcome,
      attempts: row.attempts,
      accepted_at: row.accepted_at.toISOString(),
      updated_at: row.updated_at.toISOString(),
      completed_at: row.completed_at?.toISOString() ?? null,
      next_attempt_at: row.next_attempt_at.toISOString(),
      deadline_at: row.deadline_at.toISOString(),
    };
  }
  async operation(principal: Principal, id: string) {
    id = financialUuid(id);
    await this.authorize(principal);
    const {
      rows: [row],
    } = await this.admin.pool.query<OperationRow>(
      "SELECT * FROM payout_reconcile_operations WHERE id=$1::uuid",
      [id],
    );
    if (!row) throw new ApiError("ADMIN_OPERATION_NOT_FOUND", 404);
    return this.operationView(row);
  }
  async operationByKey(principal: Principal, withdrawal: string, key: string) {
    withdrawal = financialUuid(withdrawal);
    key = financialUuid(key);
    await this.authorize(principal);
    const {
      rows: [row],
    } = await this.admin.pool.query<OperationRow>(
      "SELECT * FROM payout_reconcile_operations WHERE actor_id=$1::uuid AND withdrawal_id=$2::uuid AND request_key=$3::uuid",
      [principal.id, withdrawal, key],
    );
    if (!row) throw new ApiError("ADMIN_OPERATION_NOT_FOUND", 404);
    return this.operationView(row);
  }
  async request(
    principal: Principal,
    id: string,
    input: { request_key: string; reason: string },
  ) {
    id = financialUuid(id);
    const key = financialUuid(input.request_key),
      reason = financialReason(input.reason),
      hash = financialHash({ id, action: "RECONCILE", reason });
    const client = await this.admin.pool.connect();
    try {
      await client.query("BEGIN");
      await this.authorize(principal, client);
      // Serialize keys before target locks, including a reused key for a different withdrawal.
      await client.query(
        "SELECT pg_advisory_xact_lock(hashtextextended($1,0))",
        [`payout-operation:${principal.id}:${key}`],
      );
      const {
        rows: [prior],
      } = await client.query<OperationRow>(
        "SELECT * FROM payout_reconcile_operations WHERE actor_id=$1::uuid AND request_key=$2::uuid",
        [principal.id, key],
      );
      if (prior) {
        if (prior.request_hash !== hash)
          throw new ApiError("ADMIN_OPERATION_KEY_CONFLICT", 409);
        await client.query("COMMIT");
        return this.operationView(prior);
      }
      // Serialize operator requests without granting the admin login withdrawal UPDATE privileges.
      // The worker still rechecks current payout state through the ordinary settlement owner.
      await client.query(
        "SELECT pg_advisory_xact_lock(hashtextextended($1,0))",
        [`payout-target:${id}`],
      );
      const {
        rows: [target],
      } = await client.query<FinancialRow>(
        `${financialSelect} WHERE w.id=$1::uuid AND w.realm='TEST'`,
        [id],
      );
      if (!target) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
      if (target.active_operation_id)
        throw new ApiError("ADMIN_RECONCILE_BUSY", 409);
      if (!this.view(target).allowed_actions.includes("RECONCILE"))
        throw new ApiError("ADMIN_RECONCILE_UNAVAILABLE", 409);
      const {
        rows: [operation],
      } = await client.query<OperationRow>(
        `INSERT INTO payout_reconcile_operations(withdrawal_id,actor_id,session_id,auth_version,request_key,request_hash,reason)
    SELECT $1::uuid,a.id,s.id,a.auth_version,$4::uuid,$5,$6 FROM admins a JOIN admin_sessions s ON s.admin_id=a.id WHERE a.id=$2::uuid AND s.id=$3::uuid RETURNING *`,
        [id, principal.id, principal.session_id, key, hash, reason],
      );
      await client.query(
        `INSERT INTO payout_audit_events(account_id,entity_id,actor,action,reason) VALUES($1::uuid,$2::uuid,$3,'PAYOUT_RECONCILE_REQUESTED',$4)`,
        [target.account_id, id, principal.id, reason],
      );
      await client.query("COMMIT");
      return this.operationView(operation);
    } catch (error) {
      await client.query("ROLLBACK").catch(() => {});
      throw error;
    } finally {
      client.release();
    }
  }
  async runOperations() {
    if (!this.withdrawals.env.values.ADMIN_DATABASE_URL?.trim()) return;
    // Ordinary settlement is run first by PayoutWorker. Never pre-claim a long batch of operator work.
    for (let index = 0; index < 2; index++) {
      const lease = randomUUID();
      const {
        rows: [operation],
      } = await this.admin.pool.query<
        OperationRow & { prior_attempts: number }
      >(
        `WITH due AS(SELECT id,attempts FROM payout_reconcile_operations WHERE state IN('QUEUED','RUNNING') AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp()) ORDER BY next_attempt_at,id FOR UPDATE SKIP LOCKED LIMIT 1)
    UPDATE payout_reconcile_operations o SET state='RUNNING',attempts=LEAST(o.attempts+1,4),lease_id=$1::uuid,lease_until=clock_timestamp()+interval '30 seconds',updated_at=clock_timestamp() FROM due WHERE o.id=due.id RETURNING o.*,due.attempts prior_attempts`,
        [lease],
      );
      if (!operation) return;
      try {
        // Reserve a provider-attempt slot before execution: a crash must not reset the read budget.
        if (operation.prior_attempts >= 4) {
          await this.finishOperation(
            operation,
            lease,
            "FAILED",
            "READ_FAILED",
            4,
          );
          continue;
        }
        const {
          rows: [live],
        } = await this.admin.pool.query(
          `SELECT 1 FROM admins a JOIN admin_sessions s ON s.admin_id=a.id WHERE a.id=$1::uuid AND s.id=$2::uuid AND a.auth_version=$3 AND s.auth_version=$3 AND a.active AND a.payout_review AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()`,
          [operation.actor_id, operation.session_id, operation.auth_version],
        );
        if (!live) {
          await this.finishOperation(
            operation,
            lease,
            "CANCELLED",
            "AUTHORIZATION_REVOKED",
            operation.prior_attempts,
          );
          continue;
        }
        const {
          rows: [clock],
        } = await this.admin.pool.query("SELECT clock_timestamp() now");
        if (operation.deadline_at <= clock.now) {
          await this.finishOperation(
            operation,
            lease,
            "FAILED",
            "EXPIRED",
            operation.prior_attempts,
          );
          continue;
        }
        const result = await this.withdrawals.reconcile(
          operation.withdrawal_id,
        );
        const attempts =
          operation.prior_attempts + (result.provider_checked ? 1 : 0);
        if (result.outcome === "BUSY") {
          await this.reschedule(operation, lease, "BUSY", attempts, 10);
          continue;
        }
        if (result.outcome === "READ_FAILED" && attempts < 4) {
          await this.reschedule(
            operation,
            lease,
            "READ_FAILED",
            attempts,
            [30, 60, 120][Math.max(0, attempts - 1)] ?? 120,
          );
          continue;
        }
        await this.finishOperation(
          operation,
          lease,
          result.outcome === "READ_FAILED" ? "FAILED" : "SUCCEEDED",
          result.outcome,
          attempts,
        );
      } catch {
        // No provider-create retry is issued here. A later attempt re-reads the original payout evidence first.
        await this.finishOperation(
          operation,
          lease,
          "FAILED",
          "READ_FAILED",
        ).catch(() => {});
      }
    }
  }
  private async reschedule(
    operation: OperationRow,
    lease: string,
    outcome: string,
    attempts: number,
    seconds: number,
  ) {
    await this.admin.pool.query(
      `UPDATE payout_reconcile_operations SET state='QUEUED',outcome=$3,attempts=$4,lease_id=NULL,lease_until=NULL,next_attempt_at=LEAST(deadline_at,clock_timestamp()+$5*interval '1 second'),updated_at=clock_timestamp() WHERE id=$1::uuid AND lease_id=$2::uuid AND lease_until>clock_timestamp() AND state='RUNNING'`,
      [operation.id, lease, outcome, attempts, seconds],
    );
  }
  private async finishOperation(
    operation: OperationRow,
    lease: string,
    state: string,
    outcome: string,
    attempts = operation.attempts,
  ) {
    const client = await this.admin.pool.connect();
    try {
      await client.query("BEGIN");
      const {
        rows: [saved],
      } = await client.query(
        `UPDATE payout_reconcile_operations SET state=$3,outcome=$4,attempts=$5,completed_at=clock_timestamp(),updated_at=clock_timestamp(),lease_id=NULL,lease_until=NULL WHERE id=$1::uuid AND lease_id=$2::uuid AND lease_until>clock_timestamp() AND state='RUNNING' RETURNING withdrawal_id`,
        [operation.id, lease, state, outcome, attempts],
      );
      if (saved)
        await client.query(
          `INSERT INTO payout_audit_events(account_id,entity_id,actor,action,reason) SELECT account_id,id,$2,'PAYOUT_RECONCILE_FINISHED',$3 FROM host_withdrawals WHERE id=$1::uuid`,
          [
            operation.withdrawal_id,
            operation.actor_id,
            `Operation ${operation.id}: ${outcome}`,
          ],
        );
      await client.query("COMMIT");
    } catch (error) {
      await client.query("ROLLBACK").catch(() => {});
      throw error;
    } finally {
      client.release();
    }
  }
}
