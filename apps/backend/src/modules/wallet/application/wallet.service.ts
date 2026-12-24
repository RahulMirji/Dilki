import { Inject, Injectable, Logger } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { createHash, randomUUID } from "node:crypto";
import { isUUID } from "class-validator";
import { Database } from "../../../platform/database/prisma.service.js";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/application/ports.js";
import {
  RazorpayGateway,
  WalletGatewayError,
  type WalletGateway,
  type GatewayPayment,
} from "../infrastructure/razorpay-gateway.js";
import type {
  WalletBalance,
  WalletOrder,
  WalletPricing,
} from "../domain/wallet-types.js";

import { PromotionService } from "./promotion.service.js";

type Tx = Prisma.TransactionClient;
type Reader = Database | Tx;
interface Account {
  id: string; balance: bigint; reserved: bigint; frozen: boolean; revision: bigint;
  legacy_balance: bigint; legacy_reserved: bigint; legacy_pricing_version_id: string | null;
}
export function exact(value: bigint | number): number {
  const n = Number(value);
  if (!Number.isSafeInteger(n)) throw new ApiError("MONEY_OUT_OF_RANGE", 422);
  return n;
}
@Injectable()
export class WalletService {
  private readonly logger = new Logger(WalletService.name);
  readonly accounts: Set<string>;
  constructor(
    @Inject(Database) readonly db: Database,
    @Inject(Environment) readonly env: Environment,
    @Inject(RazorpayGateway) readonly gateway: WalletGateway,
    @Inject(PromotionService)
    readonly promotions: PromotionService = new PromotionService(db, env),
  ) {
    this.accounts = new Set(
      (env.values.WALLET_PAID_ACCOUNTS ?? "")
        .split(",")
        .map((x) => x.trim().toLowerCase())
        .filter(Boolean),
    );
    if ([...this.accounts].some((x) => !isUUID(x)))
      throw new Error("Invalid WALLET_PAID_ACCOUNTS");
    if (
      env.values.WALLET_ENABLED === "true" &&
      !["local", "test"].includes(env.appEnv)
    )
      throw new Error("Development wallet requires APP_ENV local/test");
  }
  get enabled() {
    return (
      this.env.values.WALLET_ENABLED === "true" &&
      ["local", "test"].includes(this.env.appEnv)
    );
  }
  get allTestAccounts() {
    return this.enabled && this.env.publicTestAccess === true;
  }
  admits(id: string) {
    return this.enabled && (this.accounts.has(id.toLowerCase()) || (this.allTestAccounts && isUUID(id)));
  }
  assertUser(user: UserRecord) {
    assertPostOnboardingAccess(user);
    if (
      user.status !== "ACTIVE" ||
      user.role !== "USER" ||
      !this.admits(user.id)
    )
      throw new ApiError("WALLET_UNAVAILABLE", 403);
  }
  async pricing(tx: Reader = this.db): Promise<WalletPricing> {
    const [p] = await tx.$queryRaw<
      WalletPricing[]
    >`SELECT * FROM wallet_pricing_versions WHERE active`;
    if (!p) throw new ApiError("WALLET_PRICING_UNAVAILABLE", 503);
    return p;
  }
  async pricingForService(user: string, mode: "voice" | "video" | "chat", tx: Reader = this.db) {
    const current = await this.pricing(tx);
    const [a] = await tx.$queryRaw<Account[]>`SELECT * FROM ledger_accounts WHERE owner_id=${user}::uuid AND realm='TEST' AND kind='SPENDING'`;
    if (a?.legacy_pricing_version_id && a.legacy_balance>a.legacy_reserved) {
      const [legacy] = await tx.$queryRaw<WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${a.legacy_pricing_version_id}::uuid`;
      const minimum = mode === "chat" ? legacy!.message_subunits :
        (mode === "video" ? legacy!.video_subunits_per_minute : legacy!.voice_subunits_per_minute)/60n;
      if (a.legacy_balance-a.legacy_reserved>=minimum) return legacy!;
    }
    return current;
  }
  available(a: Account, p: WalletPricing) {
    if (a.frozen) return 0n;
    return p.billing_policy === "LEGACY_SECONDS" ? a.legacy_balance-a.legacy_reserved :
      a.balance-a.legacy_balance-(a.reserved-a.legacy_reserved);
  }
  async reserve(tx: Tx, a: Account, p: WalletPricing, delta: bigint) {
    if (delta>this.available(a,p)) throw new ApiError("WALLET_INSUFFICIENT_BALANCE",409);
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved+${delta},
      legacy_reserved=legacy_reserved+${p.billing_policy==="LEGACY_SECONDS"?delta:0n},revision=revision+1 WHERE id=${a.id}::uuid`;
  }
  async account(
    tx: Reader,
    user: string,
    kind: "SPENDING" | "EARNINGS",
    unit: "DIAMOND_SUBUNIT" | "INR_PAISE",
    lock = false,
  ) {
    await tx.$executeRaw`INSERT INTO ledger_accounts(owner_id,realm,kind,unit) VALUES(${user}::uuid,'TEST',${kind},${unit}) ON CONFLICT DO NOTHING`;
    const rows = lock
      ? await tx.$queryRaw<Account[]>`SELECT * FROM ledger_accounts WHERE owner_id=${user}::uuid AND realm='TEST' AND kind=${kind} AND unit=${unit} FOR UPDATE`
      : await tx.$queryRaw<Account[]>`SELECT * FROM ledger_accounts WHERE owner_id=${user}::uuid AND realm='TEST' AND kind=${kind} AND unit=${unit}`;
    return rows[0]!;
  }
  async balance(user: string, tx: Reader = this.db): Promise<WalletBalance> {
    const empty: WalletBalance = {
      balance_subunits: 0, reserved_subunits: 0, spendable_subunits: 0,
      subunits_per_diamond: 1, revision: 0, frozen: false,
    };
    if (!["local", "test"].includes(this.env.appEnv)) return empty;
    // A read never opens a TEST account. Only an admitted financial write does.
    const [stored] = await tx.$queryRaw<Account[]>`SELECT * FROM ledger_accounts WHERE owner_id=${user}::uuid AND realm='TEST' AND kind='SPENDING' AND unit='DIAMOND_SUBUNIT'`;
    // Pausing admission must not hide previously credited funds from owned recovery.
    if (!stored && !this.admits(user)) return empty;
    const a = stored ?? {balance: 0n, reserved: 0n, frozen: false, revision: 0n};
    const p = await this.pricing(tx);
    return {
      balance_subunits: exact(a.balance),
      reserved_subunits: exact(a.reserved),
      spendable_subunits: a.frozen ? 0 : exact(a.balance - a.reserved),
      subunits_per_diamond: exact(p.subunits_per_diamond),
      revision: exact(a.revision),
      frozen: a.frozen,
      legacy_balance_subunits: exact(stored?.legacy_balance??0n),
      new_balance_subunits: exact(a.balance-(stored?.legacy_balance??0n)),
    };
  }
  async earningsBalance(user: string, reader: Reader = this.db) {
    const [a] = await reader.$queryRaw<{
      balance: bigint; pending: bigint; lifetime: bigint;reserved:bigint;frozen:boolean;
    }[]>`SELECT a.balance,a.reserved,a.frozen,
      COALESCE(sum(l.amount) FILTER(WHERE j.source='CALL' AND EXISTS(
        SELECT 1 FROM call_billing_states b WHERE b.call_id::text=j.source_id AND b.settled_at IS NULL
      )),0)::bigint AS pending,
      COALESCE(sum(GREATEST(l.amount,0)) FILTER(WHERE j.source NOT IN('WITHDRAWAL','WITHDRAWAL_REVERSAL')),0)::bigint AS lifetime
      FROM ledger_accounts a LEFT JOIN ledger_lines l ON l.account_id=a.id
      LEFT JOIN ledger_journals j ON j.id=l.journal_id
      WHERE a.owner_id=${user}::uuid AND a.realm='TEST' AND a.kind='EARNINGS' AND a.unit='INR_PAISE'
      GROUP BY a.id,a.balance`;
    const pending = exact(a?.pending ?? 0n);
    const approved = exact((a?.balance ?? 0n) - BigInt(pending));
    return {
      available_paise: a?.frozen?0:Math.max(0,approved-exact(a?.reserved??0n)),
      reserved_withdrawal_paise: exact(a?.reserved??0n),
      approved_paise: approved,
      pending_paise: pending,
      lifetime_earned_paise: exact(a?.lifetime ?? 0n),
      earnings_currency: "INR" as const,
      withdrawals_enabled: false as const,
    };
  }
  /** Caller owns the surrounding transaction. Each unit balances independently. */
  async post(
    tx: Tx,
    user: string,
    kind: "SPENDING" | "EARNINGS",
    unit: "DIAMOND_SUBUNIT" | "INR_PAISE",
    delta: bigint | number,
    operation: string,
    source: string,
    sourceId: string,
    pricingId: string,
  ): Promise<number> {
    const amount = BigInt(delta);
    exact(amount);
    const a = await this.account(tx, user, kind, unit, true);
    const [prior] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM ledger_journals WHERE operation_key=${operation}`;
    if (prior) return exact(a.balance);
    if (amount === 0n) return exact(a.balance);
    const [owner] = await tx.$queryRaw<{ status: string }[]>`SELECT status FROM users WHERE id=${user}::uuid`;
    if (a.frozen || owner?.status === 'DELETED') throw new ApiError("WALLET_FROZEN", 403);
    if (a.balance + amount < a.reserved)
      throw new ApiError("WALLET_INSUFFICIENT_BALANCE", 409);
    let legacyDelta=0n;
    if (kind==="SPENDING") {
      const [p]=await tx.$queryRaw<WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${pricingId}::uuid`;
      if(!p)throw new ApiError("WALLET_PRICING_UNAVAILABLE",503);
      if(amount<0n&&this.available(a,p)<-amount)throw new ApiError("WALLET_INSUFFICIENT_BALANCE",409);
      if(p.billing_policy==="LEGACY_SECONDS")legacyDelta=amount;
      else if(amount%p.subunits_per_diamond!==0n)throw new ApiError("WALLET_WHOLE_DIAMONDS_REQUIRED",422);
    }
    exact(a.balance + amount);
    await tx.$executeRaw`INSERT INTO ledger_accounts(platform_key,realm,kind,unit) VALUES('clearing','TEST','CLEARING',${unit}) ON CONFLICT DO NOTHING`;
    const [platform] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM ledger_accounts WHERE platform_key='clearing' AND realm='TEST' AND unit=${unit}`;
    const id = randomUUID();
    await tx.$executeRaw`INSERT INTO ledger_journals(id,operation_key,realm,unit,source,source_id,pricing_version_id) VALUES(${id}::uuid,${operation},'TEST',${unit},${source},${sourceId},${pricingId}::uuid)`;
    await tx.$executeRaw`INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES(${id}::uuid,${a.id}::uuid,${amount}),(${id}::uuid,${platform!.id}::uuid,${-amount})`;
    await tx.$executeRaw`UPDATE ledger_accounts SET balance=balance+${amount},legacy_balance=legacy_balance+${legacyDelta},
      legacy_pricing_version_id=CASE WHEN ${legacyDelta}>0 AND legacy_pricing_version_id IS NULL THEN ${pricingId}::uuid ELSE legacy_pricing_version_id END,
      revision=revision+1 WHERE id=${a.id}::uuid`;
    await tx.$executeRaw`INSERT INTO outbox_events(operation_key,recipient_id,type,payload) VALUES(${operation},${user}::uuid,'wallet.updated',${JSON.stringify({ account_id: a.id })}::jsonb) ON CONFLICT DO NOTHING`;
    return exact(a.balance + amount);
  }
  async catalog(user: UserRecord) {
    this.assertUser(user);
    const p = await this.pricing();
    const b = await this.balance(user.id);
    const rows = await this.db.$queryRaw<
      {
        id: string;
        name: string;
        amount_paise: bigint;
        credited_subunits: bigint;
        currency: string;
      }[]
    >`SELECT * FROM wallet_bundles WHERE pricing_version_id=${p.id}::uuid AND active ORDER BY sort_order,id`;
    return {
      ...b,
      balance: b.balance_subunits,
      pricing_version: p.id,
      billing_policy:p.billing_policy,
      usage_rates:{
        voice_subunits_per_minute:exact(p.voice_subunits_per_minute),
        video_subunits_per_minute:exact(p.video_subunits_per_minute),
        chat_subunits_per_block:exact(p.message_subunits),
        chat_messages_per_block:p.messages_per_block,
      },
      bundles: rows.map((r) => ({
        id: r.id,
        name: r.name,
        diamonds: exact(r.credited_subunits),
        subunits_per_diamond: exact(p.subunits_per_diamond),
        bonus_percent: 0,
        vip: false,
        price: { amount_minor: exact(r.amount_paise), currency: r.currency },
      })),
    };
  }
  private async order(
    id: string,
    user?: string,
    tx: Reader = this.db,
    lock = false,
  ): Promise<WalletOrder> {
    const rows = lock
      ? await tx.$queryRaw<
          WalletOrder[]
        >`SELECT * FROM wallet_purchase_orders WHERE id=${id}::uuid FOR UPDATE`
      : await tx.$queryRaw<
          WalletOrder[]
        >`SELECT * FROM wallet_purchase_orders WHERE id=${id}::uuid`;
    const row = rows[0];
    if (!row || (user && row.user_id !== user))
      throw new ApiError("PAYMENT_ORDER_NOT_FOUND", 404);
    return row;
  }
  /** UI outcome is separate from the durable order, which still accepts a late capture. */
  private orderStatus() {
    return Prisma.sql`CASE WHEN o.state='SUCCEEDED' THEN 'SUCCEEDED'
      WHEN o.state='FAILED' THEN 'FAILED'
      WHEN o.state='PENDING' AND NOT EXISTS(SELECT 1 FROM wallet_payment_attempts a WHERE a.order_id=o.id AND a.status<>'failed')
        AND (o.checkout_expires_at<=clock_timestamp() OR EXISTS(SELECT 1 FROM wallet_payment_attempts a WHERE a.order_id=o.id AND a.status='failed'))
        THEN 'FAILED' ELSE 'PENDING' END`;
  }
  private async presented(row: WalletOrder) {
    const [outcome] = await this.db.$queryRaw<
      { status: string; declined: boolean; recoverable: boolean }[]
    >`SELECT ${this.orderStatus()} AS status,
      EXISTS(SELECT 1 FROM wallet_payment_attempts a WHERE a.order_id=o.id AND a.status='failed') AS declined,
      o.state='PENDING' AS recoverable
      FROM wallet_purchase_orders o WHERE o.id=${row.id}::uuid`;
    const status = outcome!.status;
    const incomplete =
      status === "FAILED" && outcome!.recoverable && !outcome!.declined;
    const b = await this.balance(row.user_id);
    const [p] = await this.db.$queryRaw<Pick<WalletPricing, "subunits_per_diamond">[]>`
      SELECT subunits_per_diamond FROM wallet_pricing_versions WHERE id=${row.pricing_version_id}::uuid`;
    return {
      id: row.id,
      status,
      checkout_incomplete: incomplete,
      diamonds: exact(row.credited_subunits),
      bonus_diamonds: 0,
      new_balance: status === "SUCCEEDED" ? b.balance_subunits : null,
      failure_reason:
        status !== "FAILED"
          ? null
          : incomplete
            ? "TIMEOUT"
            : outcome!.declined
              ? "DECLINED"
              : "STORE_ERROR",
      subunits_per_diamond: exact(p!.subunits_per_diamond),
      amount_paid: {
        amount_minor: exact(row.amount_paise),
        currency: row.currency,
      },
      created_at: row.created_at.toISOString(),
    };
  }
  async createOrder(
    user: UserRecord,
    bundleId: string,
    key: string,
    quoteId?: string,
  ) {
    this.assertUser(user);
    if (!this.gateway.ready)
      throw new ApiError("PAYMENT_TEST_CONFIGURATION_REQUIRED", 503);
    if (this.env.values.WALLET_PURCHASES_PAUSED === "true")
      throw new ApiError("WALLET_PURCHASES_PAUSED", 503);
    const hash = createHash("sha256")
      .update(quoteId ? `quote:${quoteId}` : bundleId)
      .digest("hex");
    let row = await this.db.$transaction(async (tx) => {
      // All admission decisions for one account share a lock, including different request keys.
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${user.id + ":purchase"},0))`;
      let [prior] = await tx.$queryRaw<
        WalletOrder[]
      >`SELECT * FROM wallet_purchase_orders
        WHERE user_id=${user.id}::uuid AND realm='TEST' AND idempotency_key=${key}::uuid`;
      if (prior && prior.request_hash !== hash)
        throw new ApiError("IDEMPOTENCY_KEY_REUSED", 409);
      if (prior && !this.recoverable(prior)) return prior;
      // An idempotent retry resumes its original amount and pricing snapshot.
      const prepared =
        !prior && quoteId
          ? await this.promotions.prepare(tx, user.id, quoteId)
          : null;
      if (prepared?.boundId) {
        prior = await this.order(prepared.boundId, user.id, tx);
        if (!this.recoverable(prior)) return prior;
      }
      const pricing = prior ? null : await this.pricing(tx);
      const [bundle] = prior ? [prior] : prepared
        ? [
            {
              id: prepared.quote.bundle_id,
              name: prepared.quote.bundle_name ?? "Recharge",
              amount_paise: prepared.quote.payable_paise,
              credited_subunits: prepared.quote.credited_subunits,
              currency: "INR",
            },
          ]
        : await tx.$queryRaw<
              {
                id: string;
                name: string;
                amount_paise: bigint;
                credited_subunits: bigint;
                currency: string;
              }[]
            >`SELECT * FROM wallet_bundles WHERE id=${bundleId}::uuid
        AND pricing_version_id=${pricing!.id}::uuid AND active`;
      if (!bundle) throw new ApiError("WALLET_BUNDLE_CHANGED", 409);
      const [limits] = await tx.$queryRaw<
        { total: bigint; pending: bigint }[]
      >`WITH exposure AS (
        SELECT o.*,EXISTS(SELECT 1 FROM wallet_payment_attempts p WHERE p.order_id=o.id AND p.status<>'failed') AS payment_started
        FROM wallet_purchase_orders o WHERE o.user_id=${user.id}::uuid AND o.realm='TEST'
          AND o.state<>'FAILED'
          AND (o.created_at>now()-interval '24 hours' OR o.fulfilled_at>now()-interval '24 hours'
            OR (o.state IN('CREATING','PENDING') AND (o.checkout_expires_at>now()
              OR EXISTS(SELECT 1 FROM wallet_payment_attempts p WHERE p.order_id=o.id AND p.status<>'failed'))))
          AND o.id<>${prior?.id ?? "00000000-0000-0000-0000-000000000000"}::uuid
      ) SELECT COALESCE(sum(amount_paise) FILTER(WHERE state IN('SUCCEEDED','REVIEW')
          OR checkout_expires_at>now() OR payment_started),0)::bigint AS total,
        count(*) FILTER(WHERE state IN('CREATING','PENDING') AND (checkout_expires_at>now() OR payment_started))::bigint AS pending
        FROM exposure`;
      if (exact(limits!.total) + exact(bundle.amount_paise) > 5000000)
        throw new ApiError("WALLET_RECHARGE_LIMIT", 429, null, 60);
      if (limits!.pending >= 5n)
        throw new ApiError("WALLET_CHECKOUT_LIMIT", 429, null, 60);
      if (prior) {
        const [resumed] = await tx.$queryRaw<
          WalletOrder[]
        >`UPDATE wallet_purchase_orders
          SET checkout_expires_at=clock_timestamp()+interval '30 minutes'
          WHERE id=${prior.id}::uuid RETURNING *`;
        return resumed!;
      }
      const [created] = await tx.$queryRaw<
        WalletOrder[]
      >`INSERT INTO wallet_purchase_orders
        (id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,quote_id,promotion_grant_id,list_amount_paise,discount_amount_paise)
        VALUES(${randomUUID()}::uuid,${user.id}::uuid,${prepared?.quote.pricing_version_id ?? pricing!.id}::uuid,${bundle.id}::uuid,${key}::uuid,${hash},
          ${bundle.amount_paise},${bundle.credited_subunits},${bundle.currency},${"name" in bundle ? bundle.name : bundle.bundle_name},${quoteId ?? null}::uuid,${prepared?.grantId ?? null}::uuid,${prepared?.quote.list_paise ?? bundle.amount_paise},${prepared?.quote.discount_paise ?? 0n}) RETURNING *`;
      if (prepared)
        await this.promotions.bind(tx, prepared.grantId, created!.id);
      return created!;
    });
    row = await this.ensureProviderOrder(row, true);
    return {
      order: await this.presented(row),
      checkout:
        row.provider_order_id && ["PENDING", "CREATING"].includes(row.state)
          ? {
              key: this.gateway.publicKey,
              order_id: row.provider_order_id,
              amount: exact(row.amount_paise),
              currency: row.currency,
              name: "Dilki",
              description: row.bundle_name,
            }
          : null,
    };
  }
  private recoverable(row: WalletOrder) {
    return ["CREATING", "PENDING"].includes(row.state) ||
      (row.state === 'REVIEW' && row.review_reason === 'CREATION_UNCERTAIN');
  }
  /** Releasing a checkout slot never marks the payment failed or cancels late recovery. */
  async closeCheckout(user: UserRecord, id: string) {
    let row = await this.order(id, user.id);
    if (["CREATING", "PENDING"].includes(row.state)) {
      // A provider read must succeed before an early release. Uncertain reads retain the timeout.
      await this.reconcile(row);
      row = await this.db.$transaction(async (tx) => {
        await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${user.id + ":purchase"},0))`;
        await tx.$executeRaw`UPDATE wallet_purchase_orders o SET checkout_expires_at=LEAST(checkout_expires_at,clock_timestamp())
          WHERE o.id=${id}::uuid AND o.user_id=${user.id}::uuid AND o.state='PENDING' AND o.provider_order_id IS NOT NULL
          AND NOT EXISTS(SELECT 1 FROM wallet_payment_attempts p WHERE p.order_id=o.id AND p.status<>'failed')`;
        return this.order(id, user.id, tx);
      });
    }
    return { order: await this.presented(row) };
  }
  private async ensureProviderOrder(row: WalletOrder, mayCreate = false): Promise<WalletOrder> {
    if (row.provider_order_id || (row.state !== "CREATING" && !(row.state === 'REVIEW' && row.review_reason === 'CREATION_UNCERTAIN'))) return row;
    const [claimed] = mayCreate ? await this.db.$queryRaw<
      WalletOrder[]
    >`UPDATE wallet_purchase_orders SET create_started_at=clock_timestamp() WHERE id=${row.id}::uuid AND state='CREATING' AND create_started_at IS NULL RETURNING *` : [];
    // Workers/readers never steal the first provider POST from its requesting client.
    if (!claimed && row.create_started_at === null) return this.order(row.id);
    try {
      // An uncertain first creation is searched, never blindly repeated.
      const provider = claimed
        ? await this.gateway.createOrder(
            exact(row.amount_paise),
            row.currency,
            row.id.replaceAll("-", ""),
          )
        : await this.gateway.findOrder(row.id.replaceAll("-", ""));
      if (!provider) return this.unknownCreation(row);
      if (
        provider.amount !== exact(row.amount_paise) ||
        provider.currency !== row.currency ||
        provider.receipt !== row.id.replaceAll("-", "")
      ) {
        await this.db.$executeRaw`UPDATE wallet_purchase_orders SET state='REVIEW',review_reason='PROVIDER_ORDER_MISMATCH' WHERE id=${row.id}::uuid AND state<>'SUCCEEDED'`;
        throw new ApiError("PAYMENT_ORDER_REVIEW_REQUIRED", 409);
      }
      await this.db
        .$executeRaw`UPDATE wallet_purchase_orders SET provider_order_id=${provider.id},state='PENDING' WHERE id=${row.id}::uuid AND provider_order_id IS NULL`;
      return this.order(row.id);
    } catch (e) {
      if (claimed && e instanceof WalletGatewayError && e.outcome === "REJECTED") {
        await this.db.$transaction(async (tx) => {
          await this.promotions.accountLock(tx, row.user_id);
          await tx.$executeRaw`UPDATE wallet_purchase_orders SET state='FAILED' WHERE id=${row.id}::uuid AND provider_order_id IS NULL`;
          await tx.$executeRaw`UPDATE wallet_promotion_grants SET bound_order_id=NULL WHERE bound_order_id=${row.id}::uuid AND redeemed_at IS NULL`;
        });
      }
      if (e instanceof ApiError && e.code === 'PAYMENT_ORDER_REVIEW_REQUIRED')
        await this.db.$executeRaw`UPDATE wallet_purchase_orders SET state='REVIEW',review_reason='PROVIDER_ORDER_MISMATCH' WHERE id=${row.id}::uuid AND state<>'SUCCEEDED'`;
      if (!(e instanceof WalletGatewayError)) throw e;
      return claimed ? this.order(row.id) : this.unknownCreation(row);
    }
  }
  private async unknownCreation(row: WalletOrder) {
    // Unknown delivery cannot safely be repeated or have its coupon released.
    // Escalate visibly, but keep slow receipt lookup so late evidence can recover.
    if (row.created_at.getTime() < Date.now() - 3_600_000) {
      await this.db.$executeRaw`UPDATE wallet_purchase_orders SET state='REVIEW',review_reason='CREATION_UNCERTAIN' WHERE id=${row.id}::uuid AND state='CREATING' AND provider_order_id IS NULL`;
      this.logger.warn({code: 'PAYMENT_CREATION_REVIEW_REQUIRED', order_id: row.id});
    }
    return this.order(row.id);
  }
  async verifyOrder(
    user: UserRecord,
    id: string,
    paymentId: string,
    signature: string,
  ) {
    // Ownership survives a purchase pause; admission is only required for new orders.
    const row = await this.order(id, user.id);
    if (
      !row.provider_order_id ||
      !this.gateway.verifySignature(row.provider_order_id, paymentId, signature)
    )
      throw new ApiError("PAYMENT_SIGNATURE_INVALID", 422);
    await this.fulfill(row, await this.gateway.getPayment(paymentId));
    return { order: await this.presented(await this.order(id, user.id)) };
  }
  private async fulfill(original: WalletOrder, payment: GatewayPayment) {
    if (
      payment.order_id !== original.provider_order_id ||
      payment.amount !== exact(original.amount_paise) ||
      payment.currency !== original.currency
    )
      throw new ApiError("PAYMENT_EVIDENCE_MISMATCH", 409);
    if (payment.amount_refunded > 0 || payment.refund_status) {
      await this.db
        .$executeRaw`UPDATE wallet_purchase_orders SET state='REVIEW' WHERE id=${original.id}::uuid AND state<>'SUCCEEDED'`;
      this.logger.warn({
        code: "PAYMENT_REFUND_REVIEW_REQUIRED",
        order_id: original.id,
      });
      return;
    }
    await this.db.$transaction(async (tx) => {
      // Match quote admission's account-first lock order before locking order/grant.
      await this.promotions.accountLock(tx, original.user_id);
      // Serialize capture against account erasure before taking the order or ledger lock.
      const [owner] = await tx.$queryRaw<{ status: string; deletion_due: boolean }[]>`SELECT u.status,
        EXISTS(SELECT 1 FROM account_deletion_requests d WHERE d.user_id=u.id AND d.restored_at IS NULL
          AND d.completed_at IS NULL AND d.delete_at<=clock_timestamp()) AS deletion_due
        FROM users u WHERE u.id=${original.user_id}::uuid FOR UPDATE`;
      const row = await this.order(original.id, undefined, tx, true);
      const [claim] = await tx.$queryRaw<
        { order_id: string }[]
      >`SELECT order_id FROM wallet_payment_attempts WHERE id=${payment.id}`;
      if (claim && claim.order_id !== row.id)
        throw new ApiError("PAYMENT_ALREADY_CLAIMED", 409);
      await tx.$executeRaw`INSERT INTO wallet_payment_attempts(id,order_id,amount_paise,currency,status,method) VALUES(${payment.id},${row.id}::uuid,${BigInt(payment.amount)},${payment.currency},${payment.status},${payment.method}) ON CONFLICT(id) DO UPDATE SET status=EXCLUDED.status`;
      if (row.state === "SUCCEEDED") {
        if (row.provider_payment_id !== payment.id && payment.captured)
          this.logger.warn({ code: "PAYMENT_EXTRA_CAPTURE", order_id: row.id });
        return;
      }
      if (
        row.state === "REVIEW" ||
        payment.status !== "captured" ||
        !payment.captured
      )
        return;
      const spending = await this.account(tx, row.user_id, 'SPENDING', 'DIAMOND_SUBUNIT', true);
      if (spending.frozen || owner?.status === 'DELETED' || owner?.deletion_due) {
        await tx.$executeRaw`UPDATE wallet_purchase_orders SET state='REVIEW',review_reason='ACCOUNT_CLOSED',
          provider_payment_id=${payment.id} WHERE id=${row.id}::uuid`;
        this.logger.warn({ code: 'PAYMENT_CLOSED_ACCOUNT_REVIEW', order_id: row.id });
        return;
      }
      await this.post(
        tx,
        row.user_id,
        "SPENDING",
        "DIAMOND_SUBUNIT",
        row.credited_subunits,
        `recharge:${row.id}`,
        "RECHARGE",
        row.id,
        row.pricing_version_id,
      );
      await this.promotions.settle(tx, row.id);
      await tx.$executeRaw`UPDATE wallet_purchase_orders SET state='SUCCEEDED',provider_payment_id=${payment.id},fulfilled_at=clock_timestamp() WHERE id=${row.id}::uuid`;
    });
  }
  async getOrder(user: UserRecord, id: string) {
    let row = await this.order(id, user.id);
    if ((["CREATING", "PENDING"].includes(row.state) || row.review_reason === 'CREATION_UNCERTAIN') && this.gateway.ready) {
      try {
        await this.reconcile(row);
        row = await this.order(id, user.id);
      } catch {}
    }
    return { order: await this.presented(row) };
  }
  private async reconcile(row: WalletOrder) {
    row = await this.ensureProviderOrder(row);
    if (row.provider_order_id)
      for (const p of await this.gateway.getOrderPayments(
        row.provider_order_id,
      ))
        await this.fulfill(row, p);
  }
  /** Commit delivery hints with completion, so worker retries cannot duplicate events. */
  async deliverUpdates() {
    await this.db.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<
        { id: string; recipient_id: string; type: string }[]
      >`SELECT id,recipient_id,type FROM outbox_events WHERE type='wallet.updated' AND completed_at IS NULL AND next_attempt_at<=clock_timestamp() ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED`;
      for (const row of rows) {
        await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended('dilki:chat:event-order',0))`;
        await tx.$executeRaw`INSERT INTO chat_events(recipient_id,chat_id,type,payload) VALUES(${row.recipient_id}::uuid,NULL,${row.type},'{}'::jsonb)`;
        await tx.$executeRaw`UPDATE outbox_events SET completed_at=clock_timestamp() WHERE id=${row.id}::uuid`;
      }
      await tx.$executeRaw`DELETE FROM outbox_events WHERE completed_at<clock_timestamp()-interval '7 days'`;
    });
  }
  // Reserve capacity for both fresh checkouts and the oldest due recovery work.
  async reconcilePending() {
    if (!this.gateway.ready) return;
    const rows = await this.db.$queryRaw<
      WalletOrder[]
    >`WITH fresh AS (
      SELECT id FROM wallet_purchase_orders WHERE (state IN('CREATING','PENDING') OR (state='REVIEW' AND review_reason='CREATION_UNCERTAIN'))
        AND reconcile_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp())
      ORDER BY created_at DESC,id DESC LIMIT 5 FOR UPDATE SKIP LOCKED
    ), backlog AS (
      SELECT id FROM wallet_purchase_orders WHERE (state IN('CREATING','PENDING') OR (state='REVIEW' AND review_reason='CREATION_UNCERTAIN'))
        AND reconcile_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp())
        AND id NOT IN(SELECT id FROM fresh)
      ORDER BY reconcile_at,id LIMIT 5 FOR UPDATE SKIP LOCKED
    ) UPDATE wallet_purchase_orders SET reconcile_at=clock_timestamp()+
      CASE WHEN created_at<clock_timestamp()-interval '1 day' THEN interval '1 hour'
        ELSE LEAST(900,20*power(2,LEAST(reconcile_attempts,6))) * interval '1 second' END,
      reconcile_attempts=reconcile_attempts+1,lease_until=clock_timestamp()+interval '30 seconds'
      WHERE id IN(SELECT id FROM fresh UNION ALL SELECT id FROM backlog) RETURNING *`;
    await Promise.all(
      rows.map(async (r) => {
        try {
          await this.reconcile(r);
        } catch {
          this.logger.warn({ code: "PAYMENT_RECONCILE_RETRY", order_id: r.id });
        }
      }),
    );
  }
  async webhook(body: Buffer, signature: string, eventId: string) {
    if (
      body.length > 100000 ||
      !/^[A-Za-z0-9_-]{1,160}$/.test(eventId) ||
      !this.gateway.verifyWebhook(body, signature)
    )
      throw new ApiError("PAYMENT_SIGNATURE_INVALID", 422);
    let payload: Record<string, unknown>;
    try {
      payload = JSON.parse(body.toString());
      if (!payload || typeof payload !== 'object' || Array.isArray(payload)) throw new Error('Invalid event envelope');
    } catch {
      throw new ApiError("PAYMENT_EVIDENCE_INVALID");
    }
    const hash = createHash("sha256").update(body).digest("hex");
    await this.db
      .$executeRaw`INSERT INTO webhook_events(provider,realm,event_id,payload,payload_hash) VALUES('razorpay','TEST',${eventId},${JSON.stringify(payload)}::jsonb,${hash}) ON CONFLICT DO NOTHING`;
    const [event] = await this.db.$queryRaw<
      { id: string; payload_hash: string; processed_at: Date | null }[]
    >`SELECT * FROM webhook_events WHERE provider='razorpay' AND realm='TEST' AND event_id=${eventId}`;
    if (event!.payload_hash !== hash)
      throw new ApiError("PAYMENT_EVENT_CONFLICT", 409);
    if (event!.processed_at) return;
    const content = payload.payload as {payment?: {entity?: {order_id?: string}}; order?: {entity?: {id?: string;receipt?: string;amount?: number;currency?: string}}} | undefined;
    const entity = content?.payment?.entity;
    const paidOrder = content?.order?.entity;
    const providerId = entity?.order_id ?? paidOrder?.id;
    if (typeof providerId === 'string' && /^order_[A-Za-z0-9]+$/.test(providerId)) {
      // An authenticated order event can repair a lost create response. Amount,
      // currency and our immutable receipt must all agree before linking identity.
      if (paidOrder?.id === providerId && /^[a-f0-9]{32}$/.test(paidOrder.receipt ?? '')) {
        const receipt = paidOrder.receipt!;
        const id = `${receipt.slice(0,8)}-${receipt.slice(8,12)}-${receipt.slice(12,16)}-${receipt.slice(16,20)}-${receipt.slice(20)}`;
        if (Number.isSafeInteger(paidOrder.amount) && paidOrder.currency === 'INR')
          await this.db.$executeRaw`UPDATE wallet_purchase_orders SET provider_order_id=${providerId},state='PENDING' WHERE id=${id}::uuid AND provider_order_id IS NULL AND amount_paise=${BigInt(paidOrder.amount!)} AND currency=${paidOrder.currency} AND (state='CREATING' OR (state='REVIEW' AND review_reason='CREATION_UNCERTAIN'))`;
      }
      const [row] = await this.db.$queryRaw<
        WalletOrder[]
      >`SELECT * FROM wallet_purchase_orders WHERE provider_order_id=${providerId}`;
      if (row) await this.reconcile(row);
    }
    await this.db
      .$executeRaw`UPDATE webhook_events SET processed_at=clock_timestamp() WHERE id=${event!.id}::uuid`;
  }
  async listOrders(user: UserRecord) {
    const rows = await this.db.$queryRaw<
      WalletOrder[]
    >`SELECT * FROM wallet_purchase_orders WHERE user_id=${user.id}::uuid ORDER BY created_at DESC LIMIT 100`;
    return {
      items: await Promise.all(rows.map((r) => this.presented(r))),
      next_cursor: null,
    };
  }
  private history(user: string) {
    return Prisma.sql`SELECT o.id,'RECHARGE'::text AS kind,o.id::text AS source_id,o.created_at,o.credited_subunits AS amount,
      ${this.orderStatus()} AS status,p.subunits_per_diamond
      FROM wallet_purchase_orders o JOIN wallet_pricing_versions p ON p.id=o.pricing_version_id
      WHERE o.user_id=${user}::uuid AND o.realm='TEST'
      UNION ALL SELECT min(j.id::text)::uuid,j.source,j.source_id,min(j.created_at),sum(l.amount)::bigint,'SUCCEEDED'::text,p.subunits_per_diamond
      FROM ledger_lines l JOIN ledger_journals j ON j.id=l.journal_id JOIN ledger_accounts a ON a.id=l.account_id
      JOIN wallet_pricing_versions p ON p.id=j.pricing_version_id
      WHERE a.owner_id=${user}::uuid AND a.realm='TEST' AND a.kind='SPENDING' AND j.source IN('CALL','CHAT')
      GROUP BY j.source,j.source_id,p.subunits_per_diamond`;
  }
  private async historyItem(r: {
    id: string;
    kind: string;
    source_id: string;
    created_at: Date;
    amount: bigint;
    status: string;
    subunits_per_diamond: bigint;
  }) {
    let name = "",
      mode = "VOICE",
      duration = 0,
      rate = 1;
    if (r.kind === "CALL") {
      const [c] = await this.db.$queryRaw<
        { nickname: string; mode: string; seconds: bigint; rate: bigint }[]
      >`SELECT u.nickname,c.mode,
        COALESCE((SELECT sum(seconds)::bigint FROM call_usage_charges WHERE call_id=c.id),0) AS seconds,
        CASE WHEN c.mode='video' THEN p.video_subunits_per_minute/p.subunits_per_diamond ELSE p.voice_subunits_per_minute/p.subunits_per_diamond END AS rate
        FROM call_sessions c JOIN users u ON u.id=c.host_id JOIN call_billing_states b ON b.call_id=c.id JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE c.id=${r.source_id}::uuid`;
      name = c?.nickname ?? "";
      mode = c?.mode.toUpperCase() ?? mode;
      duration = exact(c?.seconds ?? 0n);
      rate = exact(c?.rate ?? 1n);
    } else if (r.kind === "CHAT") {
      const [c] = await this.db.$queryRaw<
        { nickname: string }[]
      >`SELECT u.nickname FROM chat_messages m JOIN chat_threads t ON t.id=m.chat_id JOIN users u ON u.id=t.host_id WHERE m.id=${r.source_id}::uuid`;
      name = c?.nickname ?? "";
    }
    return {
      id: r.id,
      kind: r.kind,
      created_at: r.created_at.toISOString(),
      diamonds: exact(r.amount),
      subunits_per_diamond: exact(r.subunits_per_diamond),
      status: r.status,
      receipt_id:
        r.kind === "RECHARGE" && r.status === "SUCCEEDED" ? r.source_id : null,
      counterpart_name: name,
      call_mode: mode,
      duration_seconds: duration,
      message_count: r.kind === "CHAT" ? exact((await this.db.$queryRaw<{n:bigint}[]>`
        SELECT COALESCE((SELECT p.messages_per_block::bigint FROM chat_paid_block_messages bm
        JOIN chat_paid_blocks b ON b.id=bm.block_id JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id
        WHERE bm.message_id=${r.source_id}::uuid),1)::bigint n`)[0]!.n) : 0,
      rate_per_minute: rate,
    };
  }
  async listTransactions(
    user: UserRecord,
    query: {
      tab?: string;
      type?: string;
      status?: string;
      cursor?: string;
    } = {},
  ) {
    let where = Prisma.sql`true`;
    if (query.tab === "purchases")
      where = Prisma.sql`${where} AND kind='RECHARGE'`;
    if (query.type) {
      const kind = query.type.toUpperCase();
      if (!["RECHARGE", "CALL", "CHAT"].includes(kind))
        throw new ApiError("VALIDATION_FAILED");
      where = Prisma.sql`${where} AND kind=${kind}`;
    }
    if (query.status) {
      if (!["PENDING", "FAILED", "SUCCEEDED"].includes(query.status))
        throw new ApiError("VALIDATION_FAILED");
      where = Prisma.sql`${where} AND status=${query.status}`;
    }
    if (query.cursor) {
      try {
        const [time, id] = JSON.parse(
          Buffer.from(query.cursor, "base64url").toString(),
        ) as string[];
        if (!isUUID(id) || !Number.isFinite(Date.parse(time)))
          throw new Error();
        where = Prisma.sql`${where} AND (created_at,id)<(${new Date(time)},${id}::uuid)`;
      } catch {
        throw new ApiError("VALIDATION_FAILED");
      }
    }
    const rows = await this.db.$queryRaw<
      {
        id: string;
        kind: string;
        source_id: string;
        created_at: Date;
        amount: bigint;
        status: string;
    subunits_per_diamond: bigint;
      }[]
    >(
      Prisma.sql`SELECT * FROM(${this.history(user.id)}) h WHERE ${where} ORDER BY created_at DESC,id DESC LIMIT 51`,
    );
    const page = rows.slice(0, 50),
      last = page.at(-1);
    return {
      items: await Promise.all(page.map((r) => this.historyItem(r))),
      next_cursor:
        rows.length > 50 && last
          ? Buffer.from(
              JSON.stringify([last.created_at.toISOString(), last.id]),
            ).toString("base64url")
          : null,
      subunits_per_diamond: exact(page[0]?.subunits_per_diamond ?? 1n),
    };
  }
  async transactionDetail(user: UserRecord, id: string) {
    const [r] = await this.db.$queryRaw<
      {
        id: string;
        kind: string;
        source_id: string;
        created_at: Date;
        amount: bigint;
        status: string;
    subunits_per_diamond: bigint;
      }[]
    >(
      Prisma.sql`SELECT * FROM(${this.history(user.id)}) h WHERE id=${id}::uuid`,
    );
    if (!r) throw new ApiError("TRANSACTION_NOT_FOUND", 404);
    const item = await this.historyItem(r);
    if (item.kind !== "RECHARGE") return { transaction: item };
    const row = await this.order(r.source_id, user.id);
    return {
      transaction: {
        ...item,
        bundle_diamonds: exact(row.credited_subunits),
        bonus_diamonds: 0,
        amount_paid: {
          amount_minor: exact(row.amount_paise),
          currency: row.currency,
        },
        payment_method: "Razorpay",
        order_id: row.id,
        invoice_id: null,
      },
    };
  }
}
