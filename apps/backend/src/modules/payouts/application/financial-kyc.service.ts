import { Inject, Injectable } from "@nestjs/common";
import { KYC_DOCUMENT_LIMIT } from "./financial-kyc-manifest.js";
import { randomUUID } from "node:crypto";
import { bindMediaOwner } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UserRecord } from "../../auth/application/ports.js";
import {
  PayoutAccess,
  type PayoutPrincipal,
  type PayoutTx,
} from "./payout-access.js";
import { PayoutCrypto } from "../infrastructure/payout-crypto.js";
import { PayoutStepUpService } from "./payout-step-up.service.js";
import {
  PayoutGatewayFailure,
  payoutHolderNameValid,
} from "../infrastructure/razorpayx-gateway.js";

export type MethodDraft = {
  type: "BANK" | "UPI";
  holder_name: string;
  pan: string;
  account_number?: string;
  ifsc?: string;
  upi_id?: string;
  expected_version: number;
  request_key: string;
};
export type MethodRow = {
  id: string;
  account_id: string;
  version: number;
  kyc_revision: number;
  type: "BANK" | "UPI";
  details_encrypted: string | null;
  fingerprint: string;
  request_hash: string;
  masked_account: string;
  state: string;
  verification: string;
  contact_id: string | null;
  fund_account_id: string | null;
  withdraw_after: Date;
  changed_at: Date;
  attempts: number;
};
type KycRow = {
  account_id: string;
  revision: number;
  status: string;
  identity_encrypted: string | null;
  pan_masked: string | null;
  reason: string | null;
  submitted_at: Date | null;
  reviewed_at: Date | null;
};
const methodView = (m: MethodRow | null | undefined) =>
  m
    ? {
        id: m.id,
        version: m.version,
        type: m.type,
        last4: m.masked_account,
        state: m.state,
        verification: m.verification,
        realm: "TEST",
      }
    : null;

@Injectable()
export class FinancialKycService {
  constructor(
    @Inject(PayoutAccess) readonly access: PayoutAccess,
    @Inject(PayoutCrypto) readonly crypto: PayoutCrypto,
    @Inject(PayoutStepUpService) readonly proof: PayoutStepUpService,
  ) {}
  async current(tx: PayoutTx | PayoutAccess["db"], account: string) {
    return (
      await tx.$queryRaw<
        MethodRow[]
      >`SELECT * FROM host_payout_methods WHERE account_id=${account}::uuid AND realm='TEST' AND active`
    )[0];
  }
  async info(user: UserRecord, reader?: PayoutTx) {
    this.access.read(user);
    const project = async (tx: PayoutTx) => {
      await bindMediaOwner(tx, user.id);
      const [k] = await tx.$queryRaw<
        KycRow[]
      >`SELECT * FROM host_financial_kyc WHERE account_id=${user.id}::uuid`;
      const m = await this.current(tx, user.id);
      const [docs] = await tx.$queryRaw<
        { n: bigint }[]
      >`SELECT count(*) n FROM host_kyc_documents d JOIN media_assets a ON a.id=d.upload_id WHERE d.account_id=${user.id}::uuid AND d.revision=${k?.revision ?? 0} AND a.user_id=d.account_id AND a.purpose='KYC_DOCUMENT' AND a.status='APPROVED' AND a.purged_at IS NULL AND a.object_key IS NOT NULL`;
      const verified = k?.status === "VERIFIED";
      return {
        status: k?.status ?? "NOT_STARTED",
        reason: k?.reason ?? null,
        revision: k?.revision ?? 0,
        realm: "TEST",
        review_basis: "MANUAL_TEST",
        next_action: verified
          ? "WITHDRAW"
          : k?.status === "IN_REVIEW"
            ? "WAIT"
            : !m || m.kyc_revision !== k?.revision
              ? "PAYOUT_METHOD"
              : Number(docs.n)
                ? "SUBMIT"
                : "DOCUMENT",
        steps: {
          identity: verified
            ? "DONE"
            : k?.identity_encrypted
              ? "CURRENT"
              : "TODO",
          payout:
            m?.verification === "MANUAL_TEST" ? "DONE" : m ? "CURRENT" : "TODO",
          review: verified
            ? "DONE"
            : k?.status === "IN_REVIEW"
              ? "CURRENT"
              : k?.status === "REJECTED"
                ? "FAILED"
                : "TODO",
        },
        details: {
          pan_masked: k?.pan_masked ?? null,
          name: null,
          payout_method: methodView(m),
        },
        timeline: [
          ...(k?.submitted_at
            ? [
                {
                  kind: "SUBMITTED",
                  state: "DONE",
                  at: k.submitted_at.toISOString(),
                },
              ]
            : []),
          ...(verified
            ? [
                {
                  kind: "APPROVED",
                  state: "DONE",
                  at: k.reviewed_at!.toISOString(),
                },
              ]
            : []),
        ],
      };
    };
    return reader
      ? project(reader)
      : this.access.db.$transaction(project, {
          isolationLevel: "RepeatableRead",
        });
  }
  async act(p: PayoutPrincipal, action: string, revision?: number) {
    await this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [k] = await tx.$queryRaw<
        KycRow[]
      >`SELECT * FROM host_financial_kyc WHERE account_id=${p.user.id}::uuid FOR UPDATE`;
      if (revision !== undefined && revision !== k?.revision)
        throw new ApiError("KYC_REVISION_CONFLICT", 409);
      if (action === "START") {
        if (!k)
          await tx.$executeRaw`INSERT INTO host_financial_kyc(account_id) VALUES(${p.user.id}::uuid)`;
        else if (k.status !== "DRAFT")
          throw new ApiError("KYC_ALREADY_STARTED", 409);
      } else if (action === "RESUBMIT") {
        if (!k || k.status !== "REJECTED")
          throw new ApiError("KYC_NOT_REJECTED", 409);
        await tx.$executeRaw`UPDATE host_financial_kyc SET status='DRAFT',revision=revision+1,reason=NULL,submitted_at=NULL,reviewed_at=NULL,updated_at=clock_timestamp() WHERE account_id=${p.user.id}::uuid`;
        await tx.$executeRaw`UPDATE host_payout_methods SET kyc_revision=CASE WHEN ${k.reason === "DOCUMENT_UNCLEAR"} THEN ${k.revision + 1} ELSE kyc_revision END,verification='UNVERIFIED' WHERE account_id=${p.user.id}::uuid AND active`;
      } else if (action === "SUBMIT") {
        if (!k || !k.identity_encrypted)
          throw new ApiError("KYC_DETAILS_REQUIRED", 409);
        if (k.status === "IN_REVIEW") return;
        if (k.status !== "DRAFT")
          throw new ApiError("KYC_REVISION_CONFLICT", 409);
        const m = await this.current(tx, p.user.id);
        if (!m || m.kyc_revision !== k.revision)
          throw new ApiError("KYC_DETAILS_REQUIRED", 409);
        await tx.$executeRaw`SELECT set_config('dilki.media_owner',${p.user.id},true),set_config('dilki.media_worker','off',true),set_config('dilki.media_viewer','',true)`;
        const [doc] = await tx.$queryRaw<
          { id: string }[]
        >`SELECT d.id FROM host_kyc_documents d JOIN media_assets a ON a.id=d.upload_id WHERE d.account_id=${p.user.id}::uuid AND d.revision=${k.revision} AND a.status='APPROVED' AND a.purpose='KYC_DOCUMENT' LIMIT 1`;
        if (!m || !doc) throw new ApiError("KYC_DOCUMENT_REQUIRED", 409);
        await tx.$executeRaw`UPDATE host_financial_kyc SET status='IN_REVIEW',submitted_at=clock_timestamp(),updated_at=clock_timestamp() WHERE account_id=${p.user.id}::uuid`;
        await tx.$executeRaw`INSERT INTO payout_audit_events(account_id,actor,action,reason) VALUES(${p.user.id}::uuid,${p.user.id},'KYC_SUBMITTED','Host consented to manual test identity review; payout terms TEST v1')`;
      } else throw new ApiError("VALIDATION_FAILED", 422);
    });
    const info = await this.info(p.user);
    return { next: info.next_action, ...info };
  }
  async attach(p: PayoutPrincipal, upload: string, revision?: number) {
    await this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [k] = await tx.$queryRaw<
        KycRow[]
      >`SELECT * FROM host_financial_kyc WHERE account_id=${p.user.id}::uuid FOR UPDATE`;
      if (
        !k ||
        k.status !== "DRAFT" ||
        (revision !== undefined && revision !== k.revision)
      )
        throw new ApiError("KYC_REVISION_CONFLICT", 409);
      await tx.$executeRaw`SELECT set_config('dilki.media_owner',${p.user.id},true),set_config('dilki.media_worker','off',true)`;
      const [asset] = await tx.$queryRaw<
        { id: string }[]
      >`SELECT id FROM media_assets WHERE id=${upload}::uuid AND user_id=${p.user.id}::uuid AND purpose='KYC_DOCUMENT' AND status='APPROVED' AND object_key IS NOT NULL AND created_at>=(SELECT updated_at FROM host_financial_kyc WHERE account_id=${p.user.id}::uuid) FOR UPDATE`;
      if (!asset) throw new ApiError("KYC_DOCUMENT_INVALID", 422);
      const [old] = await tx.$queryRaw<
        { revision: number; account_id: string }[]
      >`SELECT revision,account_id FROM host_kyc_documents WHERE upload_id=${upload}::uuid`;
      if (old && (old.account_id !== p.user.id || old.revision !== k.revision))
        throw new ApiError("KYC_DOCUMENT_INVALID", 422);
      if (!old) {
        const [count] = await tx.$queryRaw<
          { n: bigint }[]
        >`SELECT count(*) n FROM host_kyc_documents WHERE account_id=${p.user.id}::uuid AND revision=${k.revision}`;
        if (count.n >= BigInt(KYC_DOCUMENT_LIMIT))
          throw new ApiError("KYC_DOCUMENT_LIMIT", 409);
      }
      await tx.$executeRaw`INSERT INTO host_kyc_documents(account_id,revision,upload_id) VALUES(${p.user.id}::uuid,${k.revision},${upload}::uuid) ON CONFLICT(upload_id) DO NOTHING`;
    });
  }
  normalize(d: MethodDraft): MethodDraft {
    const v = {
      type: d.type,
      expected_version: d.expected_version,
      request_key: d.request_key,
      holder_name: d.holder_name.trim(),
      pan: d.pan.trim().toUpperCase(),
      account_number: d.account_number?.trim(),
      ifsc: d.ifsc?.trim().toUpperCase(),
      upi_id: d.upi_id?.trim().toLowerCase(),
    };
    if (!payoutHolderNameValid(v.holder_name))
      throw new ApiError("PAYOUT_NAME_INVALID", 422);
    if (!/^[A-Z]{5}[0-9]{4}[A-Z]$/.test(v.pan))
      throw new ApiError("PAYOUT_PAN_INVALID", 422);
    if (!this.access.gateway.supportedTypes.includes(v.type))
      throw new ApiError("PAYOUT_METHOD_UNAVAILABLE", 409);
    if (
      v.type === "BANK" &&
      (!/^[0-9]{9,18}$/.test(v.account_number ?? "") ||
        !/^[A-Z]{4}0[A-Z0-9]{6}$/.test(v.ifsc ?? ""))
    )
      throw new ApiError("PAYOUT_ACCOUNT_INVALID", 422);
    if (
      v.type === "UPI" &&
      !/^[a-z0-9._-]{2,256}@[a-z]{2,64}$/.test(v.upi_id ?? "")
    )
      throw new ApiError("PAYOUT_UPI_INVALID", 422);
    return v;
  }
  private async editingCooldownApplies(
    tx: PayoutTx | PayoutAccess["db"],
    method: MethodRow,
  ) {
    if (
      method.state === "FAILED" ||
      (method.fund_account_id &&
        !this.access.gateway.fundAccountUsable(method.fund_account_id))
    )
      return false;
    const [kyc] = await tx.$queryRaw<
      KycRow[]
    >`SELECT * FROM host_financial_kyc WHERE account_id=${method.account_id}::uuid`;
    // An explicit rejected-details correction cannot be stranded behind an old beneficiary's edit timer.
    // Replacement still starts the normal withdrawal cooldown and requires new OTP/KYC approval.
    return !(kyc?.status === "DRAFT" && method.kyc_revision !== kyc.revision);
  }
  async methodIntent(p: PayoutPrincipal, raw: MethodDraft) {
    const draft = this.normalize(raw),
      hash = this.crypto.fingerprint(draft);
    return this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [prior] = await tx.$queryRaw<
        { id: string; fingerprint: string; consumed_at: Date | null }[]
      >`SELECT id,fingerprint,consumed_at FROM payout_action_intents WHERE account_id=${p.user.id}::uuid AND purpose='PAYOUT_METHOD_CHANGE' AND payload->>'request_key'=${draft.request_key}`;
      if (prior) {
        if (prior.fingerprint !== hash || prior.consumed_at)
          throw new ApiError("PAYOUT_METHOD_CONFLICT", 409);
        return { intent_id: prior.id };
      }
      const m = await this.current(tx, p.user.id);
      const [clock] = await tx.$queryRaw<
        { now: Date }[]
      >`SELECT clock_timestamp() now`;
      if (
        m &&
        m.withdraw_after > clock.now &&
        (await this.editingCooldownApplies(tx, m))
      )
        throw new ApiError("PAYOUT_EDIT_COOLDOWN", 409, {
          withdraw_after: m.withdraw_after.toISOString(),
        });
      if ((m?.version ?? 0) !== draft.expected_version)
        throw new ApiError("PAYOUT_METHOD_CHANGED", 409);
      const id = randomUUID();
      await tx.$executeRaw`INSERT INTO payout_action_intents(id,account_id,session_id,device_id,purpose,fingerprint,payload,expires_at) VALUES(${id}::uuid,${p.user.id}::uuid,${p.session.id}::uuid,${p.session.device_id}::uuid,'PAYOUT_METHOD_CHANGE',${hash},${JSON.stringify({ draft: this.crypto.seal(draft), request_key: draft.request_key })}::jsonb,clock_timestamp()+interval '5 minutes')`;
      return { intent_id: id };
    });
  }
  async methodInfo(user: UserRecord) {
    this.access.read(user);
    const m = await this.current(this.access.db, user.id);
    return {
      method: methodView(m),
      cooldown:
        m &&
        m.withdraw_after > new Date() &&
        (await this.editingCooldownApplies(this.access.db, m))
          ? {
              changed_at: m.changed_at.toISOString(),
              withdraw_after: m.withdraw_after.toISOString(),
            }
          : null,
      supported_types: this.access.gateway.supportedTypes,
      realm: "TEST",
    };
  }
  async methodByKey(user: UserRecord, key: string) {
    this.access.read(user);
    const result = await this.access.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
      const [m] = await tx.$queryRaw<
        MethodRow[]
      >`SELECT * FROM host_payout_methods WHERE account_id=${user.id}::uuid AND idempotency_key=${key}::uuid AND realm='TEST'`;
      if (m) return { method: methodView(m), definitive_absent: false };
      const [intent] = await tx.$queryRaw<
        { id: string; expired: boolean }[]
      >`SELECT id,expires_at<=clock_timestamp() expired FROM payout_action_intents WHERE account_id=${user.id}::uuid AND purpose='PAYOUT_METHOD_CHANGE' AND payload->>'request_key'=${key} FOR UPDATE`;
      if (intent?.expired) {
        await tx.$executeRaw`UPDATE payout_action_intents SET consumed_at=COALESCE(consumed_at,clock_timestamp()) WHERE id=${intent.id}::uuid`;
        return { method: null, definitive_absent: true };
      }
      return { method: null, definitive_absent: false };
    });
    if (result.definitive_absent)
      throw new ApiError("PAYOUT_METHOD_NOT_SAVED", 409, {
        definitive_absent: true,
      });
    return result;
  }
  async saveMethod(
    p: PayoutPrincipal,
    intentId: string,
    key: string,
    token: string,
  ) {
    const m = await this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [intent] = await tx.$queryRaw<
        {
          payload: { draft: string; request_key: string };
          fingerprint: string;
        }[]
      >`SELECT payload,fingerprint FROM payout_action_intents WHERE id=${intentId}::uuid AND account_id=${p.user.id}::uuid AND purpose='PAYOUT_METHOD_CHANGE'`;
      if (!intent || intent.payload.request_key !== key)
        throw new ApiError("PAYOUT_INTENT_INVALID", 409);
      const [prior] = await tx.$queryRaw<
        MethodRow[]
      >`SELECT * FROM host_payout_methods WHERE account_id=${p.user.id}::uuid AND idempotency_key=${key}::uuid`;
      if (prior) {
        if (prior.request_hash !== intent.fingerprint)
          throw new ApiError("PAYOUT_METHOD_CONFLICT", 409);
        return prior;
      }
      const draft = this.normalize(
        this.crypto.open<MethodDraft>(intent.payload.draft),
      );
      if (this.crypto.fingerprint(draft) !== intent.fingerprint)
        throw new ApiError("PAYOUT_INTENT_INVALID", 409);
      const old = await this.current(tx, p.user.id);
      if ((old?.version ?? 0) !== draft.expected_version)
        throw new ApiError("PAYOUT_METHOD_CHANGED", 409);
      const [clock] = await tx.$queryRaw<
        { now: Date }[]
      >`SELECT clock_timestamp() now`;
      if (
        old &&
        old.withdraw_after > clock.now &&
        (await this.editingCooldownApplies(tx, old))
      )
        throw new ApiError("PAYOUT_EDIT_COOLDOWN", 409);
      await this.proof.consume(
        tx,
        p.user.id,
        p.session.id,
        p.session.device_id,
        "PAYOUT_METHOD_CHANGE",
        intentId,
        token,
      );
      const [k] = await tx.$queryRaw<
        KycRow[]
      >`INSERT INTO host_financial_kyc(account_id) VALUES(${p.user.id}::uuid) ON CONFLICT(account_id) DO UPDATE SET revision=host_financial_kyc.revision RETURNING *`;
      const revision = old ? k.revision + 1 : k.revision;
      await tx.$executeRaw`UPDATE host_financial_kyc SET revision=${revision},status='DRAFT',identity_encrypted=${this.crypto.seal({ name: draft.holder_name, pan: draft.pan })},pan_masked=${"*****" + draft.pan.slice(-5)},reason=NULL,submitted_at=NULL,reviewed_at=NULL,updated_at=clock_timestamp() WHERE account_id=${p.user.id}::uuid`;
      if (old)
        await tx.$executeRaw`UPDATE host_payout_methods SET active=false WHERE id=${old.id}::uuid`;
      const destinationDetails = {
        type: draft.type,
        holder_name: draft.holder_name,
        account_number:
          draft.type === "BANK" ? draft.account_number : undefined,
        ifsc: draft.type === "BANK" ? draft.ifsc : undefined,
        upi_id: draft.type === "UPI" ? draft.upi_id : undefined,
      };
      const id = randomUUID();
      const [saved] = await tx.$queryRaw<
        MethodRow[]
      >`INSERT INTO host_payout_methods(id,account_id,version,kyc_revision,type,details_encrypted,fingerprint,masked_account,idempotency_key,request_hash,withdraw_after)
       VALUES(${id}::uuid,${p.user.id}::uuid,${(old?.version ?? 0) + 1},${revision},${draft.type},${this.crypto.seal(destinationDetails)},${intent.fingerprint},${draft.type === "BANK" ? "•••• " + draft.account_number!.slice(-4) : draft.upi_id!.slice(0, 1) + "***@" + draft.upi_id!.split("@")[1]},${key}::uuid,${intent.fingerprint},clock_timestamp()+${old ? 604800 : 0}*interval '1 second') RETURNING *`;
      await tx.$executeRaw`INSERT INTO payout_audit_events(account_id,entity_id,actor,action,reason) VALUES(${p.user.id}::uuid,${id}::uuid,${p.user.id},'PAYOUT_METHOD_SAVED','OTP confirmed immutable test beneficiary version')`;
      return saved;
    });
    return { method: methodView(m) };
  }
  async provision() {
    const rows = await this.access.db.$queryRaw<
      MethodRow[]
    >`SELECT * FROM host_payout_methods WHERE active AND state='PENDING' AND next_attempt_at<=clock_timestamp() AND attempts<5 AND (lease_until IS NULL OR lease_until<clock_timestamp()) ORDER BY changed_at LIMIT 20`;
    for (const row of rows) {
      const lease = randomUUID();
      if (
        !this.access.gateway.admits(row.account_id) ||
        this.access.env.values.PAYOUTS_DISPATCH_ENABLED === "false"
      )
        continue;
      // Persist uncertainty before external I/O. Unknown contact/fund creation requires review, never a fresh automatic create.
      const claimed = await this.access.db
        .$executeRaw`UPDATE host_payout_methods SET lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '30 seconds',attempts=attempts+1,state='REVIEW' WHERE id=${row.id}::uuid AND (lease_until IS NULL OR lease_until<clock_timestamp()) AND state='PENDING'`;
      if (!claimed) continue;
      try {
        await this.access.db.$transaction(
          async (tx) => {
            const [u] = await tx.$queryRaw<
              { status: string }[]
            >`SELECT status FROM users WHERE id=${row.account_id}::uuid FOR UPDATE`;
            const [m] = await tx.$queryRaw<
              MethodRow[]
            >`SELECT * FROM host_payout_methods WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND active FOR UPDATE`;
            if (!m) return;
            if (
              this.access.env.values.PAYOUTS_DISPATCH_ENABLED === "false" ||
              !this.access.gateway.admits(row.account_id)
            ) {
              await tx.$executeRaw`UPDATE host_payout_methods SET state='PENDING',attempts=attempts-1,lease_id=NULL,lease_until=NULL WHERE id=${m.id}::uuid`;
              return;
            }
            if (u?.status !== "ACTIVE" || !m.details_encrypted) {
              await tx.$executeRaw`UPDATE host_payout_methods SET state='FAILED',failure_code='ACCOUNT_RESTRICTED',lease_until=NULL WHERE id=${m.id}::uuid`;
              return;
            }
            const d = this.crypto.open<MethodDraft>(m.details_encrypted);
            const mapped = await tx.$queryRaw<
              { contact_id: string }[]
            >`SELECT contact_id FROM host_payout_methods WHERE account_id=${m.account_id}::uuid AND realm='TEST' AND contact_id IS NOT NULL ORDER BY version`;
            const contact =
              (this.access.gateway.contactUsable(m.contact_id)
                ? m.contact_id
                : null) ??
              mapped.find((row) =>
                this.access.gateway.contactUsable(row.contact_id),
              )?.contact_id ??
              (await this.access.gateway.createContact({
                reference: row.account_id,
                name: d.holder_name,
              }));
            const fund =
              (this.access.gateway.fundAccountUsable(m.fund_account_id)
                ? m.fund_account_id
                : null) ??
              (await this.access.gateway.createFundAccount({
                reference: m.id,
                contactId: contact,
                type: d.type,
                holderName: d.holder_name,
                accountNumber: d.account_number,
                ifsc: d.ifsc,
                upiId: d.upi_id,
              }));
            await tx.$executeRaw`UPDATE host_payout_methods SET state='READY',contact_id=${contact},fund_account_id=${fund},lease_until=NULL,lease_id=NULL,failure_code=NULL WHERE id=${m.id}::uuid`;
          },
          { timeout: 15000 },
        );
      } catch (error) {
        await this.access.db
          .$executeRaw`UPDATE host_payout_methods SET state=${error instanceof PayoutGatewayFailure && error.outcome === "REJECTED" ? "FAILED" : "REVIEW"},failure_code='BENEFICIARY_PROVISION_REVIEW',next_attempt_at=clock_timestamp()+interval '5 minutes',lease_until=NULL WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid`;
      }
    }
  }
}
