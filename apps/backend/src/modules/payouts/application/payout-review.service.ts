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

export type PayoutReviewPrincipal = AdminRequest["admin"];
export interface KycReviewInput {
  revision: number;
  method_version: number;
  decision: "APPROVED" | "REJECTED";
  reason: string;
  reason_code?: string;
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
  ) {
    await client.query(
      "INSERT INTO payout_audit_events(account_id,entity_id,actor,action,reason) VALUES($1::uuid,$2::uuid,$3,$4,$5)",
      [account, entity, principal.id, action, reason],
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

  async listKyc(principal: PayoutReviewPrincipal) {
    await this.authorize(principal, "kyc_review");
    const { rows } = await this.admin.pool
      .query(`SELECT k.account_id,u.public_id,u.nickname,k.revision,k.status,k.submitted_at
      FROM host_financial_kyc k JOIN users u ON u.id=k.account_id
      WHERE k.status='IN_REVIEW' AND u.status='ACTIVE' ORDER BY k.submitted_at,k.account_id LIMIT 50`);
    return { items: rows, realm: "TEST", review_basis: "MANUAL_TEST" };
  }
  async getKyc(principal: PayoutReviewPrincipal, accountId: string) {
    accountId = this.uuid(accountId);
    return this.transaction(
      principal,
      "kyc_review",
      accountId,
      async (client) => {
        const kyc = await this.submission(client, accountId),
          method = await this.method(client, accountId);
        const documents = await this.documents(client, accountId, kyc.revision);
        let identity: { name: string; pan: string };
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
        await this.audit(
          client,
          principal,
          accountId,
          accountId,
          "KYC_REVIEW_VIEWED",
          `Viewed financial KYC revision ${kyc.revision} for manual TEST review`,
        );
        return {
          account_id: accountId,
          revision: kyc.revision,
          status: kyc.status,
          identity,
          pan_masked: kyc.pan_masked,
          method: method ?? null,
          submitted_at: kyc.submitted_at?.toISOString(),
          reason: kyc.reason,
          documents: documents.map((document) => ({
            id: document.id,
            revision: document.revision,
            content_type: "image/webp",
            read_path: `/admin/v1/payouts/kyc/${accountId}/documents/${document.id}?revision=${document.revision}`,
          })),
          realm: "TEST",
          review_basis: "MANUAL_TEST",
        };
      },
    );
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
        if (!(await this.documents(client, accountId, kyc.revision)).length)
          throw new ApiError("KYC_DOCUMENT_REQUIRED", 409);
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
