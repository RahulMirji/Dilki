import { Inject, Injectable } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UserRecord } from "../../auth/application/ports.js";
import { exact } from "../../wallet/application/wallet.service.js";
import { FinancialKycService } from "./financial-kyc.service.js";
import {
  PayoutAccess,
  type PayoutPrincipal,
  type PayoutTx,
} from "./payout-access.js";
import { PayoutStepUpService } from "./payout-step-up.service.js";
import { PayoutCrypto, payoutHash } from "../infrastructure/payout-crypto.js";
import {
  PayoutGatewayFailure,
  type PayoutEntity,
  type CreatePayoutInput,
} from "../infrastructure/razorpayx-gateway.js";

type Quote = {
  id: string;
  account_id: string;
  session_id: string;
  method_id: string;
  method_version: number;
  kyc_revision: number;
  policy_id: number;
  payout_mode: CreatePayoutInput["mode"];
  amount_paise: bigint;
  net_paise: bigint;
  fee_paise: bigint;
  withholding_paise: bigint;
  expires_at: Date;
  consumed_at: Date | null;
};
export type WithdrawalRow = {
  id: string;
  account_id: string;
  client_key: string;
  request_hash: string;
  quote_id: string;
  method_id: string;
  policy_id: number;
  amount_paise: bigint;
  net_paise: bigint;
  destination: {
    method_type: string;
    masked_account: string;
    method_id: string;
    version: number;
  };
  provider_request: CreatePayoutInput;
  provider_key: string;
  provider_id: string | null;
  provider_status: string | null;
  status: string;
  funds_status: string;
  utr: string | null;
  failure_code: string | null;
  attempts: number;
  uncertain: boolean;
  accepted_at: Date;
  next_withdrawal_at: Date;
};
type Policy = {
  id: number;
  minimum_paise: bigint;
  maximum_paise: bigint;
  daily_maximum_paise: bigint;
  interval_seconds: number;
};
export type PayoutReconcileOutcome =
  | "RECONCILED"
  | "NO_CHANGE"
  | "BLOCKED"
  | "REVIEW_REQUIRED"
  | "READ_FAILED"
  | "BUSY";
export interface PayoutReconcileResult {
  outcome: PayoutReconcileOutcome;
  provider_checked: boolean;
}
class PayoutEvidenceMismatch extends Error {}
@Injectable()
export class WithdrawalsService {
  constructor(
    @Inject(PayoutAccess) readonly access: PayoutAccess,
    @Inject(FinancialKycService) readonly kyc: FinancialKycService,
    @Inject(PayoutStepUpService) readonly proof: PayoutStepUpService,
    @Inject(PayoutCrypto) readonly crypto: PayoutCrypto,
    @Inject(Environment) readonly env: Environment,
  ) {}
  async amounts(tx: PayoutTx | PayoutAccess["db"], account: string) {
    const [a] = await tx.$queryRaw<
      { balance: bigint; reserved: bigint; frozen: boolean; pending: bigint }[]
    >`SELECT a.balance,a.reserved,a.frozen,COALESCE((SELECT sum(l.amount) FROM ledger_lines l JOIN ledger_journals j ON j.id=l.journal_id WHERE l.account_id=a.id AND j.source='CALL' AND EXISTS(SELECT 1 FROM call_billing_states b WHERE b.call_id::text=j.source_id AND b.settled_at IS NULL)),0)::bigint pending FROM ledger_accounts a WHERE a.owner_id=${account}::uuid AND a.realm='TEST' AND a.kind='EARNINGS' AND a.unit='INR_PAISE'`;
    return {
      balance: a?.balance ?? 0n,
      reserved: a?.reserved ?? 0n,
      pending: a?.pending ?? 0n,
      frozen: a?.frozen ?? false,
      available: a?.frozen
        ? 0n
        : (a?.balance ?? 0n) - (a?.reserved ?? 0n) - (a?.pending ?? 0n),
    };
  }
  async options(
    user: UserRecord,
    tx: PayoutTx | PayoutAccess["db"] = this.access.db,
  ) {
    this.access.read(user);
    const b = await this.amounts(tx, user.id),
      m = await this.kyc.current(tx, user.id);
    const [k] = await tx.$queryRaw<
      { status: string; revision: number }[]
    >`SELECT status,revision FROM host_financial_kyc WHERE account_id=${user.id}::uuid`;
    const [last] = await tx.$queryRaw<
      { next_withdrawal_at: Date }[]
    >`SELECT next_withdrawal_at FROM host_withdrawals WHERE account_id=${user.id}::uuid AND realm='TEST' ORDER BY accepted_at DESC,id DESC LIMIT 1`;
    const [clock] = await tx.$queryRaw<
      { now: Date }[]
    >`SELECT clock_timestamp() now`;
    const reasons: string[] = [];
    if (
      !this.access.gateway.admits(user.id) ||
      this.env.values.PAYOUTS_DISPATCH_ENABLED === "false"
    )
      reasons.push("PAYOUTS_UNAVAILABLE");
    if (user.status !== "ACTIVE" || b.frozen)
      reasons.push("ACCOUNT_RESTRICTED");
    if (k?.status !== "VERIFIED") reasons.push("KYC_NOT_VERIFIED");
    if (
      !m ||
      m.state !== "READY" ||
      !this.access.gateway.fundAccountUsable(m.fund_account_id) ||
      m.verification !== "MANUAL_TEST" ||
      m.kyc_revision !== k?.revision
    )
      reasons.push("PAYOUT_METHOD_UNVERIFIED");
    if (m && m.withdraw_after > clock.now) reasons.push("PAYOUT_EDIT_COOLDOWN");
    if (last && last.next_withdrawal_at > clock.now)
      reasons.push("WITHDRAWAL_COOLDOWN");
    return {
      realm: "TEST",
      currency: "INR",
      available_paise: exact(b.available > 0n ? b.available : 0n),
      earnings_balance_paise: exact(b.balance),
      pending_earnings_paise: exact(b.pending),
      reserved_withdrawal_paise: exact(b.reserved),
      minimum_paise: 10000,
      maximum_paise: 1000000,
      withdrawal_interval_seconds: 86400,
      next_withdrawal_at: last?.next_withdrawal_at.toISOString() ?? null,
      server_time: clock.now.toISOString(),
      blocked_reasons: reasons,
      withdrawals_enabled: reasons.length === 0,
      supported_types: this.access.gateway.supportedTypes,
      payout_modes:
        m?.type === "UPI"
          ? this.access.gateway.supportedTypes.includes("UPI")
            ? ["UPI"]
            : []
          : this.access.gateway.bankModes.filter((mode) => mode !== "RTGS"),
      unavailable_modes: [
        {
          mode: "RTGS",
          reason: this.access.gateway.bankModes.includes("RTGS")
            ? "TEST_POLICY_BELOW_BANK_MINIMUM"
            : "MERCHANT_CAPABILITY_DISABLED",
        },
      ],
      destination: m
        ? {
            method_type: m.type,
            masked_account: m.masked_account,
            method_id: m.id,
            version: m.version,
          }
        : null,
    };
  }
  private async eligible(tx: PayoutTx, p: PayoutPrincipal, amount?: number) {
    const o = await this.options(p.user, tx);
    if (o.blocked_reasons.length) {
      const code = o.blocked_reasons[0]!;
      const retry = o.next_withdrawal_at
        ? Math.max(
            1,
            Math.ceil(
              (new Date(o.next_withdrawal_at).getTime() -
                new Date(o.server_time).getTime()) /
                1000,
            ),
          )
        : null;
      throw new ApiError(
        code,
        code === "PAYOUTS_UNAVAILABLE" ? 503 : 409,
        { next_withdrawal_at: o.next_withdrawal_at },
        retry,
      );
    }
    if (amount !== undefined) {
      if (!Number.isSafeInteger(amount) || amount < 10000)
        throw new ApiError("WITHDRAWAL_BELOW_MINIMUM", 422);
      const [policy] = await tx.$queryRaw<
        Policy[]
      >`SELECT * FROM payout_policy_versions WHERE id=1 AND realm='TEST'`;
      if (!policy || BigInt(amount) > policy.maximum_paise)
        throw new ApiError("WITHDRAWAL_LIMIT_EXCEEDED", 422);
      if (amount > o.available_paise)
        throw new ApiError("INSUFFICIENT_BALANCE", 409);
      const [used] = await tx.$queryRaw<
        { n: bigint }[]
      >`SELECT COALESCE(sum(amount_paise),0)::bigint n FROM host_withdrawals WHERE account_id=${p.user.id}::uuid AND (accepted_at AT TIME ZONE 'Asia/Kolkata')::date=(clock_timestamp() AT TIME ZONE 'Asia/Kolkata')::date`;
      if (used.n + BigInt(amount) > policy.daily_maximum_paise)
        throw new ApiError("WITHDRAWAL_LIMIT_EXCEEDED", 409);
    }
    return o;
  }
  private quoteView(q: Quote) {
    return {
      id: q.id,
      realm: "TEST",
      currency: "INR",
      amount_paise: exact(q.amount_paise),
      fee_paise: exact(q.fee_paise),
      withholding_paise: exact(q.withholding_paise),
      net_paise: exact(q.net_paise),
      payout_method_id: q.method_id,
      payout_method_version: q.method_version,
      kyc_revision: q.kyc_revision,
      policy_version: q.policy_id,
      payout_mode: q.payout_mode,
      expires_at: q.expires_at.toISOString(),
    };
  }
  async quote(
    p: PayoutPrincipal,
    amount: number,
    methodId: string,
    version: number,
    payoutMode?: CreatePayoutInput["mode"],
  ) {
    return this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const o = await this.eligible(tx, p, amount);
      if (
        o.destination!.method_id !== methodId ||
        o.destination!.version !== version
      )
        throw new ApiError("PAYOUT_METHOD_CHANGED", 409);
      const mode =
        payoutMode ??
        (o.destination!.method_type === "UPI"
          ? "UPI"
          : this.access.gateway.bankModes[0]!);
      if (!o.payout_modes.includes(mode))
        throw new ApiError("PAYOUT_MODE_UNAVAILABLE", 409);
      const [kyc] = await tx.$queryRaw<
        { revision: number }[]
      >`SELECT revision FROM host_financial_kyc WHERE account_id=${p.user.id}::uuid`;
      const [q] = await tx.$queryRaw<
        Quote[]
      >`INSERT INTO withdrawal_quotes(id,account_id,session_id,method_id,method_version,kyc_revision,policy_id,amount_paise,net_paise,payout_mode) VALUES(${randomUUID()}::uuid,${p.user.id}::uuid,${p.session.id}::uuid,${methodId}::uuid,${version},${kyc.revision},1,${BigInt(amount)},${BigInt(amount)},${mode}) RETURNING *`;
      return { quote: this.quoteView(q) };
    });
  }
  private async quoted(tx: PayoutTx, p: PayoutPrincipal, id: string) {
    const [q] = await tx.$queryRaw<
      Quote[]
    >`SELECT * FROM withdrawal_quotes WHERE id=${id}::uuid AND account_id=${p.user.id}::uuid AND session_id=${p.session.id}::uuid AND expires_at>clock_timestamp() AND consumed_at IS NULL FOR UPDATE`;
    if (!q) throw new ApiError("WITHDRAWAL_QUOTE_EXPIRED", 410);
    const o = await this.eligible(tx, p, exact(q.amount_paise));
    if (!o.payout_modes.includes(q.payout_mode))
      throw new ApiError("PAYOUT_MODE_UNAVAILABLE", 409);
    const [k] = await tx.$queryRaw<
      { revision: number }[]
    >`SELECT revision FROM host_financial_kyc WHERE account_id=${p.user.id}::uuid`;
    if (
      o.destination!.method_id !== q.method_id ||
      o.destination!.version !== q.method_version ||
      k.revision !== q.kyc_revision
    )
      throw new ApiError("PAYOUT_METHOD_CHANGED", 409);
    return q;
  }
  async intent(p: PayoutPrincipal, quoteId: string, key: string) {
    return this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [prior] = await tx.$queryRaw<
        { id: string; fingerprint: string }[]
      >`SELECT id,fingerprint FROM payout_action_intents WHERE account_id=${p.user.id}::uuid AND purpose='WITHDRAWAL' AND payload->>'request_key'=${key}`;
      if (prior) {
        const expected = payoutHash({ quote_id: quoteId, request_key: key });
        if (prior.fingerprint !== expected)
          throw new ApiError("WITHDRAWAL_CONFLICT", 409);
        return { intent_id: prior.id };
      }
      const q = await this.quoted(tx, p, quoteId),
        id = randomUUID(),
        payload = { quote_id: q.id, request_key: key };
      await tx.$executeRaw`INSERT INTO payout_action_intents(id,account_id,session_id,device_id,purpose,fingerprint,payload,expires_at) VALUES(${id}::uuid,${p.user.id}::uuid,${p.session.id}::uuid,${p.session.device_id}::uuid,'WITHDRAWAL',${payoutHash(payload)},${JSON.stringify(payload)}::jsonb,${q.expires_at})`;
      return { intent_id: id };
    });
  }
  view(w: WithdrawalRow) {
    return {
      id: w.id,
      reference: w.id,
      realm: "TEST",
      currency: "INR",
      amount_paise: exact(w.amount_paise),
      status: w.status,
      funds_status: w.funds_status,
      provider_status: w.provider_status,
      net: { currency: "INR", amount_minor: exact(w.net_paise) },
      payout: { currency: "INR", amount_minor: exact(w.net_paise) },
      destination: w.destination,
      created_at: w.accepted_at.toISOString(),
      next_withdrawal_at: w.next_withdrawal_at.toISOString(),
      utr: w.utr,
      failure_reason: w.failure_code,
      receipt_url: null,
    };
  }
  async create(
    p: PayoutPrincipal,
    quoteId: string,
    key: string,
    token: string,
  ) {
    return this.access.db.$transaction(async (tx) => {
      await this.access.lock(tx, p);
      const [prior] = await tx.$queryRaw<
        WithdrawalRow[]
      >`SELECT * FROM host_withdrawals WHERE account_id=${p.user.id}::uuid AND realm='TEST' AND client_key=${key}::uuid`;
      const hash = payoutHash({ quote_id: quoteId });
      if (prior) {
        if (prior.request_hash !== hash)
          throw new ApiError("WITHDRAWAL_CONFLICT", 409);
        return { withdrawal: this.view(prior) };
      }
      const q = await this.quoted(tx, p, quoteId);
      const m = await this.kyc.current(tx, p.user.id);
      const [intent] = await tx.$queryRaw<
        { id: string; fingerprint: string }[]
      >`SELECT id,fingerprint FROM payout_action_intents WHERE account_id=${p.user.id}::uuid AND purpose='WITHDRAWAL' AND payload->>'request_key'=${key} AND payload->>'quote_id'=${quoteId} FOR UPDATE`;
      if (
        !intent ||
        intent.fingerprint !==
          payoutHash({ quote_id: quoteId, request_key: key })
      )
        throw new ApiError("PAYOUT_INTENT_INVALID", 409);
      const [a] = await tx.$queryRaw<
        { id: string; balance: bigint; reserved: bigint }[]
      >`SELECT * FROM ledger_accounts WHERE owner_id=${p.user.id}::uuid AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE' FOR UPDATE`;
      const b = await this.amounts(tx, p.user.id);
      if (!a || b.available < q.amount_paise)
        throw new ApiError("INSUFFICIENT_BALANCE", 409);
      await this.proof.consume(
        tx,
        p.user.id,
        p.session.id,
        p.session.device_id,
        "WITHDRAWAL",
        intent.id,
        token,
      );
      const id = randomUUID(),
        request: CreatePayoutInput = {
          key: id,
          reference: id,
          fundAccountId: m!.fund_account_id!,
          amountPaise: exact(q.net_paise),
          mode: q.payout_mode,
          sourceAccount: this.access.gateway.sourceAccount,
        };
      const [clock] = await tx.$queryRaw<
        { now: Date }[]
      >`SELECT clock_timestamp() now`;
      const [w] = await tx.$queryRaw<
        WithdrawalRow[]
      >`INSERT INTO host_withdrawals(id,account_id,client_key,request_hash,quote_id,method_id,policy_id,amount_paise,net_paise,destination,provider_request,provider_key,accepted_at,next_withdrawal_at)
       VALUES(${id}::uuid,${p.user.id}::uuid,${key}::uuid,${hash},${q.id}::uuid,${m!.id}::uuid,${q.policy_id},${q.amount_paise},${q.net_paise},${JSON.stringify({ method_type: m!.type, masked_account: m!.masked_account, method_id: m!.id, version: m!.version })}::jsonb,${JSON.stringify(request)}::jsonb,${id}::uuid,${clock.now},${new Date(clock.now.getTime() + 86400000)}) RETURNING *`;
      await tx.$executeRaw`INSERT INTO host_withdrawal_holds(withdrawal_id,account_id,amount_paise) VALUES(${id}::uuid,${p.user.id}::uuid,${q.amount_paise})`;
      await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved+${q.amount_paise},revision=revision+1 WHERE id=${a.id}::uuid`;
      await tx.$executeRaw`UPDATE withdrawal_quotes SET consumed_at=clock_timestamp() WHERE id=${q.id}::uuid`;
      return { withdrawal: this.view(w) };
    });
  }
  async byKey(user: UserRecord, key: string) {
    this.access.read(user);
    return this.access.db
      .$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
        const [w] = await tx.$queryRaw<
          WithdrawalRow[]
        >`SELECT * FROM host_withdrawals WHERE account_id=${user.id}::uuid AND client_key=${key}::uuid`;
        if (w) return { withdrawal: this.view(w) };
        const [intent] = await tx.$queryRaw<
          { id: string; expired: boolean }[]
        >`SELECT id,expires_at<=clock_timestamp() expired FROM payout_action_intents WHERE account_id=${user.id}::uuid AND purpose='WITHDRAWAL' AND payload->>'request_key'=${key} FOR UPDATE`;
        if (intent?.expired) {
          await tx.$executeRaw`UPDATE payout_action_intents SET consumed_at=COALESCE(consumed_at,clock_timestamp()) WHERE id=${intent.id}::uuid`;
          return { withdrawal: null, definitive_absent: true };
        }
        return { withdrawal: null, definitive_absent: false };
      })
      .then((result) => {
        if (result.definitive_absent)
          throw new ApiError("WITHDRAWAL_NOT_CREATED", 409, {
            definitive_absent: true,
          });
        return result;
      });
  }
  async get(user: UserRecord, id: string) {
    this.access.read(user);
    const [w] = await this.access.db.$queryRaw<
      WithdrawalRow[]
    >`SELECT * FROM host_withdrawals WHERE id=${id}::uuid AND account_id=${user.id}::uuid`;
    if (!w) throw new ApiError("WITHDRAWAL_NOT_FOUND", 404);
    return { withdrawal: this.view(w) };
  }
  async list(user: UserRecord, cursor?: string) {
    this.access.read(user);
    let at = new Date("9999-01-01"),
      id = "ffffffff-ffff-ffff-ffff-ffffffffffff";
    if (cursor) {
      try {
        if (cursor.length > 300) throw new Error();
        const c = JSON.parse(Buffer.from(cursor, "base64url").toString());
        if (
          c.account !== user.id ||
          !/^\d{4}-/.test(c.at) ||
          !/^[a-f0-9-]{36}$/.test(c.id)
        )
          throw new Error();
        at = new Date(c.at);
        if (!Number.isFinite(at.getTime())) throw new Error();
        id = c.id;
      } catch {
        throw new ApiError("VALIDATION_FAILED", 422);
      }
    }
    const rows = await this.access.db.$queryRaw<
      WithdrawalRow[]
    >`SELECT * FROM host_withdrawals WHERE account_id=${user.id}::uuid AND (accepted_at,id)<(${at},${id}::uuid) ORDER BY accepted_at DESC,id DESC LIMIT 31`;
    const page = rows.slice(0, 30),
      last = page.at(-1);
    return {
      items: page.map((w) => this.view(w)),
      next_cursor:
        rows.length > 30 && last
          ? Buffer.from(
              JSON.stringify({
                account: user.id,
                at: last.accepted_at.toISOString(),
                id: last.id,
              }),
            ).toString("base64url")
          : null,
    };
  }
  private async journal(
    tx: PayoutTx,
    w: WithdrawalRow,
    delta: bigint,
    action: string,
  ) {
    const key = `payout:TEST:${w.id}:${action}`;
    const [prior] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM ledger_journals WHERE operation_key=${key}`;
    if (prior) return;
    const [a] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM ledger_accounts WHERE owner_id=${w.account_id}::uuid AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE' FOR UPDATE`;
    if (!a) throw new Error("Payout account missing");
    await tx.$executeRaw`INSERT INTO ledger_accounts(platform_key,realm,kind,unit) VALUES('payout-clearing','TEST','CLEARING','INR_PAISE') ON CONFLICT DO NOTHING`;
    const [clearing] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM ledger_accounts WHERE platform_key='payout-clearing' AND realm='TEST' AND unit='INR_PAISE'`;
    const id = randomUUID();
    await tx.$executeRaw`INSERT INTO ledger_journals(id,operation_key,realm,unit,source,source_id) VALUES(${id}::uuid,${key},'TEST','INR_PAISE',${action === "debit" ? "WITHDRAWAL" : "WITHDRAWAL_REVERSAL"},${w.id})`;
    await tx.$executeRaw`INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES(${id}::uuid,${a.id}::uuid,${delta}),(${id}::uuid,${clearing.id}::uuid,${-delta})`;
    // Only an existing owned TEST payout reaches this settlement path. Frozen/deleted owners stay sealed.
    await tx.$executeRaw`UPDATE ledger_accounts SET balance=balance+${delta},revision=revision+1 WHERE id=${a.id}::uuid`;
  }
  async transition(tx: PayoutTx, w: WithdrawalRow, entity: PayoutEntity) {
    if (
      entity.reference !== w.id ||
      entity.amountPaise !== exact(w.net_paise) ||
      entity.currency !== "INR" ||
      entity.fundAccountId !== w.provider_request.fundAccountId ||
      (w.provider_id && w.provider_id !== entity.id)
    )
      throw new PayoutEvidenceMismatch("Payout evidence mismatch");
    let status = w.status,
      funds = w.funds_status,
      code: string | null = null;
    const release = async () => {
      if (funds !== "RESERVED") return;
      await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved-${w.amount_paise},revision=revision+1 WHERE owner_id=${w.account_id}::uuid AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE'`;
      await tx.$executeRaw`UPDATE host_withdrawal_holds SET state='RELEASED' WHERE withdrawal_id=${w.id}::uuid AND state='ACTIVE'`;
      funds = "RELEASED";
    };
    if (
      entity.status === "processed" &&
      !["REVERSED", "CANCELLED", "FAILED"].includes(w.status)
    ) {
      if (funds === "RESERVED") {
        await release();
        await this.journal(tx, w, -w.amount_paise, "debit");
        await tx.$executeRaw`UPDATE host_withdrawal_holds SET state='CONSUMED' WHERE withdrawal_id=${w.id}::uuid`;
        funds = "DEBITED";
      }
      status = "COMPLETED";
    } else if (entity.status === "reversed") {
      if (funds === "DEBITED") {
        await this.journal(tx, w, w.amount_paise, "restore");
        funds = "RESTORED";
      } else await release();
      status = "REVERSED";
    } else if (
      ["rejected", "cancelled"].includes(entity.status) &&
      !["COMPLETED", "REVERSED"].includes(w.status)
    ) {
      await release();
      status = entity.status === "cancelled" ? "CANCELLED" : "FAILED";
      code = "PROVIDER_" + entity.status.toUpperCase();
    } else if (
      entity.status === "failed" &&
      !["COMPLETED", "REVERSED"].includes(w.status)
    ) {
      status = "REVIEW";
      code = "AWAITING_PROVIDER_REVERSAL";
    } else if (
      !["COMPLETED", "REVERSED", "CANCELLED", "FAILED"].includes(w.status)
    )
      status =
        (
          {
            pending: "PENDING_APPROVAL",
            queued: "QUEUED",
            processing: "PROCESSING",
          } as Record<string, string>
        )[entity.status] ?? "REVIEW";
    const changed = status !== w.status || funds !== w.funds_status;
    await tx.$executeRaw`UPDATE host_withdrawals SET status=${status},funds_status=${funds},provider_id=${entity.id},provider_status=${entity.status},utr=${entity.utr},provider_fees_paise=${BigInt(entity.feesPaise)},provider_tax_paise=${BigInt(entity.taxPaise)},uncertain=false,failure_code=${code},lease_id=NULL,lease_until=NULL,next_attempt_at=clock_timestamp()+${status === "COMPLETED" ? 3600 : 60}*interval '1 second',completed_at=CASE WHEN ${status} IN('COMPLETED','REVERSED','CANCELLED','FAILED') THEN COALESCE(completed_at,clock_timestamp()) ELSE NULL END,updated_at=clock_timestamp() WHERE id=${w.id}::uuid`;
    if (changed)
      await tx.$executeRaw`INSERT INTO system_notices(account_id,event_key,kind,template) SELECT ${w.account_id}::uuid,${`payout:${w.id}:${status}`},'ANNOUNCEMENT','PAYOUT_UPDATED' WHERE EXISTS(SELECT 1 FROM users WHERE id=${w.account_id}::uuid AND status NOT IN('DELETED','DELETING')) ON CONFLICT DO NOTHING`;
  }
  async reconcile(id: string): Promise<PayoutReconcileResult> {
    const [row] = await this.access.db.$queryRaw<
      WithdrawalRow[]
    >`SELECT * FROM host_withdrawals WHERE id=${id}::uuid`;
    if (!row) return { outcome: "BLOCKED", provider_checked: false };
    const lease = randomUUID();
    const claim = await this.access.db.$transaction(async (tx) => {
      const [u] = await tx.$queryRaw<
        { status: string }[]
      >`SELECT status FROM users WHERE id=${row.account_id}::uuid FOR UPDATE SKIP LOCKED`;
      if (!u) return { outcome: "BUSY" } as const;
      const [w] = await tx.$queryRaw<
        WithdrawalRow[]
      >`SELECT * FROM host_withdrawals WHERE id=${id}::uuid AND (lease_until IS NULL OR lease_until<clock_timestamp()) FOR UPDATE`;
      if (!w) return { outcome: "BUSY" } as const;
      if (["REVERSED", "FAILED", "CANCELLED"].includes(w.status))
        return { outcome: "NO_CHANGE" } as const;
      if (!w.provider_id) {
        if (w.attempts > 0) return { outcome: "REVIEW_REQUIRED" } as const; // An unknown create cannot be replaced or retried outside a verified provider deduplication contract.
        if (
          this.env.values.PAYOUTS_DISPATCH_ENABLED === "false" ||
          !this.access.gateway.admits(w.account_id)
        )
          return { outcome: "BLOCKED" } as const;
        if (u.status !== "ACTIVE") {
          await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved-${w.amount_paise},revision=revision+1 WHERE owner_id=${w.account_id}::uuid AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE'`;
          await tx.$executeRaw`UPDATE host_withdrawal_holds SET state='RELEASED' WHERE withdrawal_id=${w.id}::uuid`;
          await tx.$executeRaw`UPDATE host_withdrawals SET status='CANCELLED',funds_status='RELEASED',failure_code='ACCOUNT_RESTRICTED',completed_at=clock_timestamp() WHERE id=${id}::uuid`;
          return { outcome: "RECONCILED" } as const;
        }
        const [approved] = await tx.$queryRaw<
          { valid: boolean }[]
        >`SELECT EXISTS(SELECT 1 FROM host_payout_methods m JOIN withdrawal_quotes q ON q.method_id=m.id WHERE q.id=${w.quote_id}::uuid AND m.id=${w.method_id}::uuid AND m.account_id=${w.account_id}::uuid AND m.kyc_revision=q.kyc_revision AND m.version=q.method_version AND m.verification='MANUAL_TEST' AND m.state='READY' AND m.fund_account_id=${w.provider_request.fundAccountId}) valid`;
        const [warning] = await tx.$queryRaw<
          { pending: boolean }[]
        >`SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id=${w.account_id}::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`;
        if (
          !approved.valid ||
          !this.access.gateway.fundAccountUsable(
            w.provider_request.fundAccountId,
          ) ||
          warning.pending
        ) {
          await tx.$executeRaw`UPDATE host_withdrawals SET status='REVIEW',failure_code=${warning.pending ? "STRIKE_ACK_REQUIRED" : "PAYOUT_METHOD_REVIEW"},next_attempt_at=clock_timestamp()+interval '5 minutes' WHERE id=${id}::uuid`;
          return { outcome: "REVIEW_REQUIRED" } as const;
        }
      }
      await tx.$executeRaw`UPDATE host_withdrawals SET status=CASE WHEN provider_id IS NULL THEN 'SUBMITTING' ELSE status END,uncertain=CASE WHEN provider_id IS NULL THEN true ELSE uncertain END,attempts=attempts+1,lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '30 seconds' WHERE id=${id}::uuid`;
      return w;
    });
    if ("outcome" in claim)
      return { outcome: claim.outcome, provider_checked: false };
    try {
      return await this.access.db.$transaction(
        async (tx) => {
          const [u] = await tx.$queryRaw<
            { status: string }[]
          >`SELECT status FROM users WHERE id=${claim.account_id}::uuid FOR UPDATE`;
          const [w] = await tx.$queryRaw<
            WithdrawalRow[]
          >`SELECT * FROM host_withdrawals WHERE id=${id}::uuid AND lease_id=${lease}::uuid AND lease_until>clock_timestamp() FOR UPDATE`;
          if (!w) return { outcome: "BUSY", provider_checked: false } as const;
          if (!w.provider_id) {
            const [approved] = await tx.$queryRaw<
              { valid: boolean }[]
            >`SELECT EXISTS(SELECT 1 FROM host_payout_methods m JOIN withdrawal_quotes q ON q.method_id=m.id WHERE q.id=${w.quote_id}::uuid AND m.id=${w.method_id}::uuid AND m.account_id=${w.account_id}::uuid AND m.kyc_revision=q.kyc_revision AND m.version=q.method_version AND m.verification='MANUAL_TEST' AND m.state='READY' AND m.fund_account_id=${w.provider_request.fundAccountId}) valid`;
            const [warning] = await tx.$queryRaw<
              { pending: boolean }[]
            >`SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id=${w.account_id}::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`;
            if (
              u?.status !== "ACTIVE" ||
              this.env.values.PAYOUTS_DISPATCH_ENABLED === "false" ||
              !this.access.gateway.admits(w.account_id) ||
              !approved.valid ||
              !this.access.gateway.fundAccountUsable(
                w.provider_request.fundAccountId,
              ) ||
              warning.pending
            ) {
              // This process has not called the provider. Retain the same reservation and request, safely retryable after recovery.
              await tx.$executeRaw`UPDATE host_withdrawals SET status='REQUESTED',attempts=0,uncertain=false,failure_code=${warning.pending ? "STRIKE_ACK_REQUIRED" : "DISPATCH_PAUSED"},lease_id=NULL,lease_until=NULL,next_attempt_at=clock_timestamp()+interval '5 minutes' WHERE id=${id}::uuid`;
              return { outcome: "BLOCKED", provider_checked: false } as const;
            }
          }
          const entity = w.provider_id
            ? await this.access.gateway.fetchPayout(w.provider_id)
            : await this.access.gateway.createPayout(w.provider_request);
          await this.transition(tx, w, entity);
          const [after] = await tx.$queryRaw<
            { status: string; funds_status: string }[]
          >`SELECT status,funds_status FROM host_withdrawals WHERE id=${id}::uuid`;
          return {
            outcome:
              after.status === w.status && after.funds_status === w.funds_status
                ? "NO_CHANGE"
                : "RECONCILED",
            provider_checked: true,
          } as PayoutReconcileResult;
        },
        { timeout: 12000 },
      );
    } catch (error) {
      const rejected =
        error instanceof PayoutGatewayFailure &&
        error.outcome === "REJECTED" &&
        !claim.provider_id &&
        claim.attempts === 0;
      const result = await this.access.db.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT id FROM users WHERE id=${claim.account_id}::uuid FOR UPDATE`;
        const [w] = await tx.$queryRaw<
          WithdrawalRow[]
        >`SELECT * FROM host_withdrawals WHERE id=${id}::uuid AND lease_id=${lease}::uuid FOR UPDATE`;
        if (!w) return { outcome: "BUSY", provider_checked: false } as const;
        const mismatchedEvidence = error instanceof PayoutEvidenceMismatch;
        if (
          claim.provider_id &&
          (!mismatchedEvidence || w.status === "COMPLETED")
        ) {
          // A failed status read is not evidence that the provider changed a known payout.
          // Keep completed settlement and processing state; retry with the same provider ID.
          await tx.$executeRaw`UPDATE host_withdrawals SET failure_code=CASE WHEN ${mismatchedEvidence} THEN 'PAYOUT_EVIDENCE_MISMATCH' ELSE failure_code END,lease_id=NULL,lease_until=NULL,next_attempt_at=clock_timestamp()+${w.status === "COMPLETED" ? 3600 : 300}*interval '1 second' WHERE id=${id}::uuid`;
          return {
            outcome: mismatchedEvidence ? "REVIEW_REQUIRED" : "READ_FAILED",
            provider_checked: true,
          } as PayoutReconcileResult;
        }
        if (rejected) {
          await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved-${w.amount_paise},revision=revision+1 WHERE owner_id=${w.account_id}::uuid AND realm='TEST' AND kind='EARNINGS' AND unit='INR_PAISE'`;
          await tx.$executeRaw`UPDATE host_withdrawal_holds SET state='RELEASED' WHERE withdrawal_id=${id}::uuid`;
        }
        await tx.$executeRaw`UPDATE host_withdrawals SET status=${rejected ? "FAILED" : "REVIEW"},funds_status=${rejected ? "RELEASED" : w.funds_status},failure_code=${rejected ? "PROVIDER_REJECTED" : mismatchedEvidence ? "PAYOUT_EVIDENCE_MISMATCH" : "PROVIDER_OUTCOME_UNKNOWN"},lease_id=NULL,lease_until=NULL,next_attempt_at=clock_timestamp()+interval '5 minutes' WHERE id=${id}::uuid`;
        return {
          outcome: rejected ? "RECONCILED" : "REVIEW_REQUIRED",
          provider_checked: true,
        } as PayoutReconcileResult;
      });
      return result;
    }
  }
  async webhook(raw: Buffer, signature: string, eventId: string) {
    if (
      !this.access.gateway.verifyWebhook(raw, signature) ||
      !/^[A-Za-z0-9_-]{1,100}$/.test(eventId)
    )
      throw new ApiError("PAYOUT_SIGNATURE_INVALID", 400);
    let event: any;
    try {
      event = JSON.parse(raw.toString());
    } catch {
      throw new ApiError("VALIDATION_FAILED", 422);
    }
    const entity = event?.payload?.payout?.entity;
    if (
      !entity ||
      typeof entity.id !== "string" ||
      !/^pout_[A-Za-z0-9]+$/.test(entity.id) ||
      event.account_id !== this.access.gateway.merchantId
    )
      throw new ApiError("PAYOUT_SIGNATURE_INVALID", 400);
    const hash = payoutHash(event);
    await this.access.db
      .$executeRaw`INSERT INTO payout_webhook_events(realm,event_id,payload_hash,body_encrypted,provider_id) VALUES('TEST',${eventId},${hash},${this.crypto.seal(event)},${entity.id}) ON CONFLICT(event_id) DO NOTHING`;
    const [saved] = await this.access.db.$queryRaw<
      { payload_hash: string }[]
    >`SELECT payload_hash FROM payout_webhook_events WHERE event_id=${eventId}`;
    if (saved.payload_hash !== hash)
      throw new ApiError("PAYOUT_EVENT_CONFLICT", 409);
  }
  async run() {
    const events = await this.access.db.$queryRaw<
      { id: string; body_encrypted: string; provider_id: string }[]
    >`SELECT id,body_encrypted,provider_id FROM payout_webhook_events WHERE state='RECEIVED' AND attempts<5 AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp()) ORDER BY created_at LIMIT 30`;
    for (const event of events) {
      const lease = randomUUID();
      const claimed = await this.access.db
        .$executeRaw`UPDATE payout_webhook_events SET lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '30 seconds',attempts=attempts+1 WHERE id=${event.id}::uuid AND state='RECEIVED' AND attempts<5 AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp())`;
      if (!claimed) continue;
      try {
        const body = this.crypto.open<any>(event.body_encrypted),
          ref = body.payload.payout.entity.reference_id;
        const [w] = await this.access.db.$queryRaw<
          WithdrawalRow[]
        >`SELECT * FROM host_withdrawals WHERE provider_id=${event.provider_id} OR id::text=${String(ref ?? "")}`;
        if (!w) throw new Error("Unknown payout");
        const entity = await this.access.gateway.fetchPayout(event.provider_id);
        await this.access.db.$transaction(async (tx) => {
          await tx.$queryRaw`SELECT id FROM users WHERE id=${w.account_id}::uuid FOR UPDATE`;
          const [current] = await tx.$queryRaw<
            WithdrawalRow[]
          >`SELECT * FROM host_withdrawals WHERE id=${w.id}::uuid FOR UPDATE`;
          const [owned] = await tx.$queryRaw<
            { id: string }[]
          >`SELECT id FROM payout_webhook_events WHERE id=${event.id}::uuid AND lease_id=${lease}::uuid AND lease_until>clock_timestamp() AND state='RECEIVED' FOR UPDATE`;
          if (!owned) return;
          await this.transition(tx, current, entity);
          await tx.$executeRaw`UPDATE payout_webhook_events SET state='DONE',completed_at=clock_timestamp(),lease_id=NULL,lease_until=NULL,failure_code=NULL WHERE id=${event.id}::uuid`;
        });
      } catch (error) {
        const retry =
          error instanceof PayoutGatewayFailure &&
          error.outcome === "UNCERTAIN";
        await this.access.db
          .$executeRaw`UPDATE payout_webhook_events SET state=CASE WHEN ${retry} AND attempts<5 THEN 'RECEIVED' ELSE 'REVIEW' END,failure_code='PAYOUT_EVENT_REVIEW',next_attempt_at=clock_timestamp()+interval '1 minute',lease_id=NULL,lease_until=NULL WHERE id=${event.id}::uuid AND lease_id=${lease}::uuid`;
      }
    }
    const due = await this.access.db.$queryRaw<
      { id: string }[]
    >`SELECT id FROM host_withdrawals WHERE status NOT IN('FAILED','CANCELLED','REVERSED','REVIEW') AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp()) AND (provider_id IS NOT NULL OR attempts=0) ORDER BY next_attempt_at LIMIT 20`;
    for (const row of due) await this.reconcile(row.id);
    // A process may die after sending but before recording its result. Retain the reservation for investigation.
    await this.access.db
      .$executeRaw`UPDATE host_withdrawals SET status='REVIEW',failure_code='PROVIDER_OUTCOME_UNKNOWN',lease_id=NULL,lease_until=NULL WHERE provider_id IS NULL AND attempts>0 AND status='SUBMITTING' AND lease_until<clock_timestamp()`;
    await this.access.db
      .$executeRaw`UPDATE payout_webhook_events SET state='REVIEW',failure_code='PAYOUT_EVENT_REVIEW',lease_id=NULL,lease_until=NULL WHERE state='RECEIVED' AND attempts>=5 AND (lease_until IS NULL OR lease_until<clock_timestamp())`;
  }
}
