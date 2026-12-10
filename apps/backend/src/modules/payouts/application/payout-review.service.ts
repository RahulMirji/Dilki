import { Inject, Injectable } from "@nestjs/common";
import { createHash } from "node:crypto";
import type { PoolClient } from "pg";
import { isUUID } from "class-validator";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { AdminDatabase, type AdminRequest } from "../../admin-access/index.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import { PayoutCrypto } from "../infrastructure/payout-crypto.js";
import { RazorpayXGateway } from "../infrastructure/razorpayx-gateway.js";
import { WithdrawalsService } from "./withdrawals.service.js";
import {
  financialCursor,
  financialDate,
  financialInvalid,
  financialLike,
  financialLimit,
  financialSearch,
  nextFinancialCursor,
} from "./admin-financial-query.js";
import {
  kycManifest,
  KYC_DOCUMENT_BYTES,
  KYC_DOCUMENT_LIMIT,
} from "./financial-kyc-manifest.js";
import type {
  FinancialKycQuery,
  FinancialPageQuery,
} from "../api/dto/admin-financial.dto.js";

export type PayoutReviewPrincipal = AdminRequest["admin"];
export interface KycReviewInput {
  revision: number;
  method_version: number;
  decision: "APPROVED" | "REJECTED";
  reason: string;
  reason_code?: string;
  manifest_token?: string;
  reviewed_document_ids?: string[];
}
type Capability = "kyc_review" | "payout_review";
type Account = { id: string; status: string; role: string };
type Kyc = {
  account_id: string;
  revision: number;
  status: string;
  identity_encrypted: string | null;
  pan_masked: string | null;
  reason: string | null;
  submitted_at: Date | null;
  reviewed_at: Date | null;
};
type Method = {
  id: string;
  version: number;
  kyc_revision: number;
  type: string;
  masked_account: string;
  state: string;
  verification: string;
};
type Document = {
  id: string;
  upload_id: string;
  revision: number;
  object_key: string;
  byte_size: number;
  sha256: string;
};
type Withdrawal = {
  id: string;
  account_id: string;
  realm: string;
  amount_paise: string;
  status: string;
  funds_status: string;
  provider_id: string | null;
  provider_status: string | null;
  failure_code: string | null;
  accepted_at: Date;
};
const simulationStatuses = new Set([
  "queued",
  "pending",
  "rejected",
  "processing",
  "processed",
  "cancelled",
  "reversed",
  "failed",
]);

@Injectable()
export class PayoutReviewService {
  constructor(
    @Inject(AdminDatabase) private readonly admin: AdminDatabase,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(PayoutCrypto) private readonly crypto: PayoutCrypto,
    @Inject(RazorpayXGateway) private readonly gateway: RazorpayXGateway,
    @Inject(WithdrawalsService)
    private readonly withdrawals: WithdrawalsService,
  ) {}

  private uuid(value: string) {
    if (typeof value !== "string" || !isUUID(value))
      throw new ApiError("VALIDATION_FAILED", 422);
    return value.toLowerCase();
  }
  private reason(value: string) {
    if (typeof value !== "string" || !value.trim() || value.trim().length > 350)
      throw new ApiError("VALIDATION_FAILED", 422);
    return value.trim();
  }
  private async authorize(
    principal: PayoutReviewPrincipal,
    capability: Capability,
    client?: PoolClient,
  ) {
    if (principal[capability] !== true)
      throw new ApiError("ADMIN_PAYOUT_REVIEW_FORBIDDEN", 403);
    // The capability name is a fixed server enum; all request-derived values remain parameters.
    const {
      rows: [live],
    } = await (client ?? this.admin.pool).query<{ id: string }>(
      `SELECT a.id FROM admins a JOIN admin_sessions s ON s.admin_id=a.id
       WHERE a.id=$1::uuid AND s.id=$2::uuid AND s.token_hash=$3 AND a.active
         AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp() AND s.auth_version=a.auth_version
         AND a.${capability}=true${client ? " FOR SHARE OF s" : ""}`,
      [principal.id, principal.session_id, principal.token_hash],
    );
    if (!live) throw new ApiError("ADMIN_PAYOUT_REVIEW_FORBIDDEN", 403);
  }
  private async transaction<T>(
    principal: PayoutReviewPrincipal,
    capability: Capability,
    accountId: string,
    run: (client: PoolClient, account: Account) => Promise<T>,
    requireActive = true,
  ) {
    if (principal[capability] !== true)
      throw new ApiError("ADMIN_PAYOUT_REVIEW_FORBIDDEN", 403);
    const client = await this.admin.pool.connect();
    try {
      await client.query("BEGIN");
      // A narrow definer function supplies this lock without granting reviewers general account UPDATE rights.
      const {
        rows: [account],
      } = await client.query<Account>(
        "SELECT * FROM lock_payout_review_account($1::uuid)",
        [accountId],
      );
      await this.authorize(principal, capability, client);
      if (!account) throw new ApiError("ACCOUNT_NOT_FOUND", 404);
      if (
        requireActive &&
        (account.status !== "ACTIVE" || account.role !== "HOST")
      )
        throw new ApiError("ADMIN_ACCOUNT_RESTRICTED", 409);
      const result = await run(client, account);
      await client.query("COMMIT");
      return result;
    } catch (error) {
      await client.query("ROLLBACK").catch(() => {});
      throw error;
    } finally {
      client.release();
    }
  }
  private async audit(
    client: PoolClient,
    principal: PayoutReviewPrincipal,
    account: string,
    entity: string,
    action: string,
    reason: string,
    context: {
      revision?: number;
      method_version?: number;
      public_reason_code?: string;
    } = {},
  ) {
    await client.query(
      "INSERT INTO payout_audit_events(account_id,entity_id,actor,action,reason,kyc_revision,method_version,public_reason_code) VALUES($1::uuid,$2::uuid,$3,$4,$5,$6,$7,$8)",
      [
        account,
        entity,
        principal.id,
        action,
        reason,
        context.revision ?? null,
        context.method_version ?? null,
        context.public_reason_code ?? null,
      ],
    );
  }
  private async submission(client: PoolClient, account: string) {
    const {
      rows: [kyc],
    } = await client.query<Kyc>(
      "SELECT * FROM host_financial_kyc WHERE account_id=$1::uuid FOR UPDATE",
      [account],
    );
    if (!kyc || !kyc.submitted_at || kyc.status === "DRAFT")
      throw new ApiError("KYC_NOT_IN_REVIEW", 409);
    return kyc;
  }
  private async method(client: PoolClient, account: string) {
    return (
      await client.query<Method>(
        `SELECT id,version,kyc_revision,type,masked_account,state,verification
      FROM host_payout_methods WHERE account_id=$1::uuid AND realm='TEST' AND active FOR UPDATE`,
        [account],
      )
    ).rows[0];
  }
  private async documents(
    client: PoolClient,
    account: string,
    revision: number,
  ) {
    return (
      await client.query<Document>(
        `SELECT d.id,d.upload_id,d.revision,a.object_key,a.byte_size,a.sha256
      FROM host_kyc_documents d JOIN media_assets a ON a.id=d.upload_id AND a.user_id=d.account_id
      WHERE d.account_id=$1::uuid AND d.revision=$2 AND a.purpose='KYC_DOCUMENT' AND a.status='APPROVED'
        AND a.purged_at IS NULL AND a.url IS NULL AND a.object_key=('kyc/'||a.id::text||'.webp')
        AND a.byte_size BETWEEN 1 AND 5000000 AND a.sha256 IS NOT NULL ORDER BY d.created_at,d.id`,
        [account, revision],
      )
    ).rows;
  }

  async listKyc(
    principal: PayoutReviewPrincipal,
    query: FinancialKycQuery = {},
  ) {
    await this.authorize(principal, "kyc_review");
    const filter = {
      status: query.status ?? "IN_REVIEW",
      q: financialSearch(query.q),
      account_status: query.account_status ?? null,
      from: financialDate(query.from),
      to: financialDate(query.to),
      limit: financialLimit(query.limit),
    };
    if (
      !["IN_REVIEW", "VERIFIED", "REJECTED"].includes(filter.status) ||
      (filter.from && filter.to && filter.from > filter.to)
    )
      throw financialInvalid();
    const cursor = financialCursor(query.cursor, filter),
      values: unknown[] = [filter.status],
      where = ["k.status=$1"];
    const param = (value: unknown) => {
      values.push(value);
      return "$" + values.length;
    };
    if (filter.q) {
      const p = param(financialLike(filter.q));
      where.push(
        `(u.public_id ILIKE ${p} ESCAPE '\\' OR u.nickname ILIKE ${p} ESCAPE '\\')`,
      );
    }
    if (filter.account_status)
      where.push(`u.status::text=${param(filter.account_status)}`);
    if (filter.from)
      where.push(`k.submitted_at>=${param(filter.from)}::timestamptz`);
    if (filter.to)
      where.push(`k.submitted_at<=${param(filter.to)}::timestamptz`);
    const at =
        filter.status === "IN_REVIEW"
          ? "COALESCE(k.submitted_at,k.created_at)"
          : "COALESCE(k.reviewed_at,k.submitted_at,k.created_at)",
      direction = filter.status === "IN_REVIEW" ? "ASC" : "DESC",
      compare = filter.status === "IN_REVIEW" ? ">" : "<";
    if (cursor)
      where.push(
        `(${at},k.account_id)${compare}(${param(cursor.at)}::timestamptz,${param(cursor.id)}::uuid)`,
      );
    const { rows } = await this.admin.pool.query(
      `SELECT k.account_id,u.public_id,u.nickname,u.role,u.status account_status,k.revision,k.status,k.submitted_at,k.reviewed_at,${at} sort_at,
      CASE WHEN m.id IS NULL THEN NULL ELSE jsonb_build_object('id',m.id,'version',m.version,'kyc_revision',m.kyc_revision,'type',m.type,'masked_account',m.masked_account,'state',m.state,'verification',m.verification) END method,
      (SELECT a.name FROM payout_audit_events e LEFT JOIN admins a ON a.id::text=e.actor WHERE e.account_id=k.account_id AND e.kyc_revision=k.revision AND e.action IN('KYC_APPROVED','KYC_REJECTED') ORDER BY e.created_at DESC,e.id DESC LIMIT 1) reviewer_name
      FROM host_financial_kyc k JOIN users u ON u.id=k.account_id LEFT JOIN host_payout_methods m ON m.account_id=k.account_id AND m.realm='TEST' AND m.active
      WHERE ${where.join(" AND ")} ORDER BY ${at} ${direction},k.account_id ${direction} LIMIT ${param(filter.limit + 1)}`,
      values,
    );
    const page = rows.slice(0, filter.limit),
      last = page.at(-1);
    return {
      items: page.map(({ sort_at, role, ...row }) => ({
        ...row,
        applicant: {
          id: row.account_id,
          public_id: row.public_id,
          nickname: row.nickname,
          role,
          account_status: row.account_status,
        },
        submitted_at: row.submitted_at?.toISOString() ?? null,
        reviewed_at: row.reviewed_at?.toISOString() ?? null,
      })),
      next_cursor:
        rows.length > filter.limit && last
          ? nextFinancialCursor(filter, last.sort_at, last.account_id)
          : null,
      realm: "TEST",
      review_basis: "MANUAL_TEST",
    };
  }
  async getKyc(principal: PayoutReviewPrincipal, accountId: string) {
    accountId = this.uuid(accountId);
    return this.transaction(
      principal,
      "kyc_review",
      accountId,
      async (client, account) => {
        const kyc = await this.submission(client, accountId),
          method = await this.method(client, accountId),
          manifest = await kycManifest(client, accountId, kyc.revision);
        const {
          rows: [applicant],
        } = await client.query(
          "SELECT id,public_id,nickname,role,status account_status FROM users WHERE id=$1::uuid",
          [accountId],
        );
        const canInspect =
          account.status === "ACTIVE" && account.role === "HOST";
        let identity: { name: string; pan: string } | null = null;
        if (canInspect) {
          try {
            if (!kyc.identity_encrypted) throw new Error();
            identity = this.crypto.open(kyc.identity_encrypted);
            if (
              typeof identity?.name !== "string" ||
              typeof identity.pan !== "string"
            )
              throw new Error();
          } catch {
            throw new ApiError("ADMIN_KYC_DATA_UNAVAILABLE", 503);
          }
        }
        const {
          rows: [warning],
        } = await client.query(
          `SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id=$1::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`,
          [accountId],
        );
        const block_reasons: string[] = [];
        if (!canInspect) block_reasons.push("ADMIN_ACCOUNT_RESTRICTED");
        if (kyc.status !== "IN_REVIEW")
          block_reasons.push("KYC_ALREADY_REVIEWED");
        const matches = method && method.kyc_revision === kyc.revision;
        if (!matches || method.state !== "READY")
          block_reasons.push("PAYOUT_METHOD_UNVERIFIED");
        if (!manifest.available)
          block_reasons.push(
            manifest.total > KYC_DOCUMENT_LIMIT
              ? "KYC_DOCUMENT_LIMIT"
              : "KYC_DOCUMENT_REQUIRED",
          );
        if (warning.pending) block_reasons.push("STRIKE_ACK_REQUIRED");
        const allowed_actions: string[] = [];
        if (!block_reasons.length) allowed_actions.push("APPROVE");
        if (
          canInspect &&
          kyc.status === "IN_REVIEW" &&
          matches &&
          manifest.total > 0
        )
          allowed_actions.push("REJECT");
        await this.audit(
          client,
          principal,
          accountId,
          accountId,
          "KYC_REVIEW_VIEWED",
          `Viewed financial KYC revision ${kyc.revision} for manual TEST review`,
          { revision: kyc.revision, method_version: method?.version },
        );
        const {
          rows: [reviewer],
        } = await client.query(
          `SELECT a.name FROM payout_audit_events e LEFT JOIN admins a ON a.id::text=e.actor WHERE e.account_id=$1::uuid AND e.kyc_revision=$2 AND e.action IN('KYC_APPROVED','KYC_REJECTED') ORDER BY e.created_at DESC,e.id DESC LIMIT 1`,
          [accountId, kyc.revision],
        );
        return {
          account_id: accountId,
          public_id: applicant.public_id,
          nickname: applicant.nickname,
          applicant,
          account_status: account.status,
          revision: kyc.revision,
          status: kyc.status,
          identity,
          pan_masked: canInspect ? kyc.pan_masked : null,
          method: method ?? null,
          submitted_at: kyc.submitted_at?.toISOString() ?? null,
          reviewed_at: kyc.reviewed_at?.toISOString() ?? null,
          reviewer_name: reviewer?.name ?? null,
          reason: kyc.reason,
          documents: manifest.rows.map((document) => ({
            id: document.id,
            revision: document.revision,
            content_type: "image/webp",
            state:
              canInspect && manifest.documentAvailable(document)
                ? "AVAILABLE"
                : "UNAVAILABLE",
            read_path:
              canInspect && manifest.documentAvailable(document)
                ? `/admin/v1/payouts/kyc/${accountId}/documents/${document.id}?revision=${document.revision}`
                : null,
          })),
          document_manifest: {
            token: manifest.token,
            total: manifest.total,
            limit: manifest.limit,
            available: canInspect && manifest.available,
          },
          allowed_actions,
          block_reasons,
          realm: "TEST",
          review_basis: "MANUAL_TEST",
        };
      },
      false,
    );
  }
  async history(
    principal: PayoutReviewPrincipal,
    accountId: string,
    query: FinancialPageQuery = {},
  ) {
    accountId = this.uuid(accountId);
    await this.authorize(principal, "kyc_review");
    const filter = { account: accountId, limit: financialLimit(query.limit) },
      cursor = financialCursor(query.cursor, filter);
    const { rows } = await this.admin.pool.query(
      `SELECT e.id,e.actor,a.name actor_name,e.action,e.reason,e.created_at,e.kyc_revision,e.method_version,e.public_reason_code FROM payout_audit_events e LEFT JOIN admins a ON a.id::text=e.actor WHERE e.account_id=$1::uuid AND (e.action LIKE 'KYC_%' OR e.action='PAYOUT_METHOD_SAVED') AND ($2::timestamptz IS NULL OR (e.created_at,e.id)<($2::timestamptz,$3::uuid)) ORDER BY e.created_at DESC,e.id DESC LIMIT $4`,
      [accountId, cursor?.at ?? null, cursor?.id ?? null, filter.limit + 1],
    );
    const page = rows.slice(0, filter.limit),
      last = page.at(-1);
    return {
      items: page.map((row) => ({
        ...row,
        created_at: row.created_at.toISOString(),
      })),
      next_cursor:
        rows.length > filter.limit && last
          ? nextFinancialCursor(filter, last.created_at, last.id)
          : null,
    };
  }
  async document(
    principal: PayoutReviewPrincipal,
    accountId: string,
    documentId: string,
    revision: number,
  ) {
    accountId = this.uuid(accountId);
    documentId = this.uuid(documentId);
    if (!Number.isInteger(revision) || revision < 1)
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.transaction(
      principal,
      "kyc_review",
      accountId,
      async (client) => {
        const kyc = await this.submission(client, accountId);
        if (kyc.revision !== revision)
          throw new ApiError("KYC_REVISION_CONFLICT", 409);
        const document = (
          await this.documents(client, accountId, revision)
        ).find((row) => row.id === documentId);
        if (!document)
          throw new ApiError("ADMIN_KYC_DOCUMENT_UNAVAILABLE", 404);
        let bytes: Buffer;
        try {
          bytes = await this.storage.read(
            document.object_key,
            false,
            5_000_000,
            AbortSignal.timeout(5000),
          );
          if (
            bytes.length !== document.byte_size ||
            createHash("sha256").update(bytes).digest("hex") !== document.sha256
          )
            throw new Error();
        } catch {
          throw new ApiError("ADMIN_KYC_DOCUMENT_UNAVAILABLE", 404);
        }
        await this.audit(
          client,
          principal,
          accountId,
          document.id,
          "KYC_DOCUMENT_VIEWED",
          `Read owned private document from financial KYC revision ${revision}`,
          { revision },
        );
        return { bytes, contentType: "image/webp" };
      },
    );
  }
  async decideKyc(
    principal: PayoutReviewPrincipal,
    accountId: string,
    input: KycReviewInput,
  ) {
    accountId = this.uuid(accountId);
    const reason = this.reason(input.reason);
    const publicReason = input.reason_code ?? "MANUAL_REVIEW_REJECTED";
    if (
      ![
        "NAME_MISMATCH",
        "INVALID_PAN",
        "PENNY_DROP_FAILED",
        "DOCUMENT_UNCLEAR",
        "UNDER_18",
        "MANUAL_REVIEW_REJECTED",
      ].includes(publicReason)
    )
      throw new ApiError("VALIDATION_FAILED", 422);
    if (
      !Number.isInteger(input.revision) ||
      input.revision < 1 ||
      !Number.isInteger(input.method_version) ||
      input.method_version < 1 ||
      !["APPROVED", "REJECTED"].includes(input.decision)
    )
      throw new ApiError("VALIDATION_FAILED", 422);
    let checkedManifest: string | null = null;
    if (input.decision === "APPROVED") {
      await this.authorize(principal, "kyc_review");
      const manifest = await kycManifest(
        this.admin.pool,
        accountId,
        input.revision,
      );
      if (manifest.total > KYC_DOCUMENT_LIMIT)
        throw new ApiError("KYC_DOCUMENT_LIMIT", 409);
      if (!manifest.available) throw new ApiError("KYC_DOCUMENT_REQUIRED", 409);
      if (
        input.manifest_token !== undefined &&
        input.manifest_token !== manifest.token
      )
        throw new ApiError("KYC_REVISION_CONFLICT", 409);
      const reviewed =
        input.reviewed_document_ids ??
        manifest.rows.map((document) => document.id);
      if (
        !Array.isArray(reviewed) ||
        reviewed.length !== manifest.rows.length ||
        new Set(reviewed).size !== reviewed.length ||
        manifest.rows.some((document) => !reviewed.includes(document.id))
      )
        throw new ApiError("KYC_DOCUMENT_REQUIRED", 409);
      const signal = AbortSignal.timeout(5000);
      await Promise.all(
        manifest.rows.map(async (document) => {
          try {
            const bytes = await this.storage.read(
              document.object_key!,
              false,
              KYC_DOCUMENT_BYTES,
              signal,
            );
            if (
              bytes.length !== document.byte_size ||
              createHash("sha256").update(bytes).digest("hex") !==
                document.sha256
            )
              throw new Error();
          } catch {
            throw new ApiError("ADMIN_KYC_DOCUMENT_UNAVAILABLE", 409);
          }
        }),
      );
      checkedManifest = manifest.token;
    }
    return this.transaction(
      principal,
      "kyc_review",
      accountId,
      async (client) => {
        const kyc = await this.submission(client, accountId),
          method = await this.method(client, accountId);
        if (kyc.status !== "IN_REVIEW" || kyc.revision !== input.revision)
          throw new ApiError("KYC_REVISION_CONFLICT", 409);
        if (
          !method ||
          method.version !== input.method_version ||
          method.kyc_revision !== kyc.revision ||
          (input.decision === "APPROVED" && method.state !== "READY")
        )
          throw new ApiError("PAYOUT_METHOD_UNVERIFIED", 409);
        const manifest = await kycManifest(client, accountId, kyc.revision);
        if (!manifest.total) throw new ApiError("KYC_DOCUMENT_REQUIRED", 409);
        if (
          input.decision === "APPROVED" &&
          (!manifest.available || manifest.token !== checkedManifest)
        )
          throw new ApiError("KYC_REVISION_CONFLICT", 409);
        if (input.decision === "APPROVED") {
          const {
            rows: [warning],
          } = await client.query<{ pending: boolean }>(
            `SELECT EXISTS(SELECT 1 FROM account_strikes
          WHERE account_id=$1::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`,
            [accountId],
          );
          if (warning.pending) throw new ApiError("STRIKE_ACK_REQUIRED", 403);
        }
        const status = input.decision === "APPROVED" ? "VERIFIED" : "REJECTED";
        await client.query(
          `UPDATE host_financial_kyc SET status=$2,reason=$3,reviewed_at=clock_timestamp(),updated_at=clock_timestamp()
        WHERE account_id=$1::uuid AND revision=$4`,
          [
            accountId,
            status,
            status === "REJECTED" ? publicReason : null,
            kyc.revision,
          ],
        );
        await client.query(
          "UPDATE host_payout_methods SET verification=$2 WHERE id=$1::uuid",
          [method.id, status === "VERIFIED" ? "MANUAL_TEST" : "UNVERIFIED"],
        );
        await this.audit(
          client,
          principal,
          accountId,
          method.id,
          `KYC_${input.decision}`,
          `KYC revision ${kyc.revision}; beneficiary version ${method.version}; ${reason}`,
          {
            revision: kyc.revision,
            method_version: method.version,
            public_reason_code:
              status === "REJECTED" ? publicReason : undefined,
          },
        );
        await client.query(
          "SELECT emit_payout_kyc_review_notice($1::uuid,$2::integer)",
          [accountId, kyc.revision],
        );
        return {
          account_id: accountId,
          revision: kyc.revision,
          status,
          verification: status === "VERIFIED" ? "MANUAL_TEST" : "UNVERIFIED",
          realm: "TEST",
          review_basis: "MANUAL_TEST",
        };
      },
    );
  }

  async listWithdrawals(principal: PayoutReviewPrincipal) {
    await this.authorize(principal, "payout_review");
    const { rows } = await this.admin.pool
      .query<Withdrawal>(`SELECT id,account_id,realm,amount_paise::text,status,funds_status,
      provider_id,provider_status,failure_code,accepted_at FROM host_withdrawals WHERE realm='TEST' ORDER BY accepted_at DESC,id DESC LIMIT 50`);
    return { items: rows, mode: this.gateway.mode, realm: "TEST" };
  }
  private async operation(
    principal: PayoutReviewPrincipal,
    id: string,
    reason: string,
    action: string,
    context?: string,
  ) {
    id = this.uuid(id);
    reason = this.reason(reason);
    await this.authorize(principal, "payout_review");
    const {
      rows: [target],
    } = await this.admin.pool.query<{ account_id: string }>(
      "SELECT account_id FROM host_withdrawals WHERE id=$1::uuid AND realm='TEST'",
      [id],
    );
    if (!target) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
    return this.transaction(
      principal,
      "payout_review",
      target.account_id,
      async (client) => {
        const {
          rows: [row],
        } = await client.query<Withdrawal>(
          `SELECT id,account_id,realm,amount_paise::text,status,funds_status,
        provider_id,provider_status,failure_code,accepted_at FROM host_withdrawals WHERE id=$1::uuid AND account_id=$2::uuid AND realm='TEST'`,
          [id, target.account_id],
        );
        if (!row) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
        await this.audit(
          client,
          principal,
          row.account_id,
          row.id,
          action,
          context ? `${context}; ${reason}` : reason,
        );
        return row;
      },
      false,
    );
  }
  private async result(principal: PayoutReviewPrincipal, id: string) {
    await this.authorize(principal, "payout_review");
    const {
      rows: [row],
    } = await this.admin.pool.query<Withdrawal>(
      `SELECT id,account_id,realm,amount_paise::text,status,funds_status,
      provider_id,provider_status,failure_code,accepted_at FROM host_withdrawals WHERE id=$1::uuid AND realm='TEST'`,
      [id],
    );
    if (!row) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
    return { withdrawal: row, mode: this.gateway.mode, realm: "TEST" };
  }
  async reconcile(
    principal: PayoutReviewPrincipal,
    id: string,
    reason: string,
  ) {
    const row = await this.operation(
      principal,
      id,
      reason,
      "PAYOUT_RECONCILE_REQUESTED",
    );
    await this.withdrawals.reconcile(row.id);
    return this.result(principal, row.id);
  }
  async simulate(
    principal: PayoutReviewPrincipal,
    id: string,
    status: string,
    reason: string,
  ) {
    if (this.gateway.mode !== "simulation")
      throw new ApiError("ADMIN_PAYOUT_SIMULATION_FORBIDDEN", 403);
    if (!simulationStatuses.has(status))
      throw new ApiError("VALIDATION_FAILED", 422);
    const row = await this.operation(
      principal,
      id,
      this.reason(reason),
      "PAYOUT_SIMULATION_REQUESTED",
      `Requested simulated provider status ${status}`,
    );
    if (!row.provider_id) throw new ApiError("PAYOUT_PROVIDER_NOT_READY", 409);
    await this.gateway.simulate(row.provider_id, status);
    await this.withdrawals.reconcile(row.id);
    return this.result(principal, row.id);
  }
}
