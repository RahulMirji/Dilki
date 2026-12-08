import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { randomInt, randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

type Tx = Prisma.TransactionClient;
type Reader = Database | Tx;
interface Campaign {
  id: string;
  campaign_key: string;
  kind: string;
  percent: number;
  segments: number[];
  min_paise: bigint;
  max_discount_paise: bigint;
  daily_budget_paise: bigint;
  ttl_hours: number;
  bundle_codes: string[];
  paused: boolean;
  ends_at: Date | null;
}
interface Grant {
  id: string;
  campaign_id: string;
  percent: number;
  expires_at: Date;
  bound_order_id: string | null;
  redeemed_at: Date | null;
  reserved_paise: bigint;
  source_key: string;
  resume_quote_id?: string | null;
}
interface Bundle {
  id: string;
  pricing_version_id: string;
  code: string;
  name: string;
  amount_paise: bigint;
  credited_subunits: bigint;
  subunits_per_diamond: bigint;
  voice_subunits_per_minute: bigint;
  video_subunits_per_minute: bigint;
  message_subunits: bigint;
  messages_per_block: number;
}
export interface RechargeQuote {
  id: string;
  user_id: string;
  bundle_id: string;
  pricing_version_id: string;
  campaign_id: string | null;
  grant_id: string | null;
  list_paise: bigint;
  discount_paise: bigint;
  payable_paise: bigint;
  credited_subunits: bigint;
  expires_at: Date;
  bundle_name?: string;
}
interface Benefit {
  campaign: Campaign;
  grant: Grant | null;
  discount: bigint;
  percent: number;
}
const number = (n: bigint | number) => {
  const v = Number(n);
  if (!Number.isSafeInteger(v)) throw new ApiError("MONEY_OUT_OF_RANGE", 422);
  return v;
};
@Injectable()
export class PromotionService {
  constructor(
    @Inject(Database) readonly db: Database,
    @Inject(Environment) readonly env: Environment,
  ) {
    if (env.values.WALLET_PROMOTIONS_ENABLED === 'true' && !['local', 'test'].includes(env.appEnv))
      throw new Error('Development promotions require APP_ENV local/test');
  }
  get enabled() {
    return (
      this.env.values.WALLET_PROMOTIONS_ENABLED === "true" &&
      ["local", "test"].includes(this.env.appEnv)
    );
  }
  private assertEnabled() {
    if (!this.enabled || this.env.values.WALLET_PURCHASES_PAUSED === "true")
      throw new ApiError("PROMOTIONS_UNAVAILABLE", 503);
  }
  private async clock(tx: Reader = this.db) {
    return (
      await tx.$queryRaw<
        { now: Date; day: string; reset: Date }[]
      >`SELECT statement_timestamp() AS now,(statement_timestamp() AT TIME ZONE 'Asia/Kolkata')::date::text AS day,(((statement_timestamp() AT TIME ZONE 'Asia/Kolkata')::date+1)::timestamp AT TIME ZONE 'Asia/Kolkata') AS reset`
    )[0]!;
  }
  async accountLock(tx: Tx, user: string) {
    await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${user + ":purchase"},0))`;
  }
  private async active(kind: string, tx: Reader = this.db) {
    if (tx !== this.db)
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('wallet:promotion-publication',0))`;
    return (
      (
        await tx.$queryRaw<
          Campaign[]
        >`SELECT * FROM wallet_promotion_campaigns WHERE realm='TEST' AND kind=${kind} AND active AND NOT paused AND starts_at<=clock_timestamp() AND (ends_at IS NULL OR ends_at>clock_timestamp())`
      )[0] ?? null
    );
  }
  private async budget(tx: Reader, c: Campaign, lock = false, issuedDay?: string) {
    const day = issuedDay ?? (await this.clock(tx)).day;
    if (lock)
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${"promo:" + c.campaign_key + ":" + day},0))`;
    const [r] = await tx.$queryRaw<
      { used: bigint }[]
    >`SELECT COALESCE(sum(CASE WHEN g.redeemed_at IS NOT NULL THEN g.used_discount_paise ELSE g.reserved_paise END),0)::bigint AS used FROM wallet_promotion_grants g JOIN wallet_promotion_campaigns c ON c.id=g.campaign_id WHERE c.campaign_key=${c.campaign_key} AND g.realm='TEST' AND g.issued_on=${day}::date AND (g.redeemed_at IS NOT NULL OR g.bound_order_id IS NOT NULL OR g.expires_at>clock_timestamp())`;
    return r!.used + c.max_discount_paise <= c.daily_budget_paise;
  }
  private async grant(
    tx: Tx,
    user: string,
    c: Campaign,
    percent: number,
    source: string,
    issuedDay?: string,
  ) {
    const day = issuedDay ?? (await this.clock(tx)).day;
    if (!(await this.budget(tx, c, true, day)))
      throw new ApiError("PROMOTION_BUDGET_EXHAUSTED", 409);
    return (
      await tx.$queryRaw<
        Grant[]
      >`INSERT INTO wallet_promotion_grants(user_id,campaign_id,source_key,percent,reserved_paise,issued_on,expires_at) VALUES(${user}::uuid,${c.id}::uuid,${source},${percent},${c.max_discount_paise},${day}::date,clock_timestamp()+${c.ttl_hours}*interval '1 hour') RETURNING *`
    )[0]!;
  }
  private prize(g: Grant, c: Campaign, left: number) {
    return {
      id: g.id,
      discount_percent: g.percent,
      segment_id: String(g.percent),
      expires_at: g.expires_at.toISOString(),
      spins_left: left,
      max_discount_paise: number(c.max_discount_paise),
      min_recharge_paise: number(c.min_paise),
      resume_quote_id: g.resume_quote_id ?? null,
    };
  }
  async wheel(user: string) {
    this.assertEnabled();
    const c = await this.active("SPIN");
    if (!c) throw new ApiError("SPIN_UNAVAILABLE", 409);
    const time = await this.clock();
    const used = await this.db.$queryRaw<
      { id: string }[]
    >`SELECT id FROM wallet_spin_attempts WHERE user_id=${user}::uuid AND realm='TEST' AND india_date=${time.day}::date`;
    const available = await this.budget(this.db, c, false, time.day);
    return {
      wheel: {
        version: c.id,
        segments: c.segments,
        segment_ids: c.segments.map(String),
        probabilities: c.segments.map(() => 1 / c.segments.length),
        spins_left: used.length || !available ? 0 : 1,
        reset_at: time.reset.toISOString(),
        server_time: time.now.toISOString(),
        max_discount_paise: number(c.max_discount_paise),
        min_recharge_paise: number(c.min_paise),
        reward_hours: c.ttl_hours,
      },
    };
  }
  async spin(user: string, version: string, key: string) {
    this.assertEnabled();
    return this.db.$transaction(async (tx) => {
      await this.accountLock(tx, user);
      const [prior] = await tx.$queryRaw<
        { campaign_id: string; grant_id: string }[]
      >`SELECT campaign_id,grant_id FROM wallet_spin_attempts WHERE user_id=${user}::uuid AND realm='TEST' AND idempotency_key=${key}::uuid`;
      if (prior) {
        if (prior.campaign_id !== version)
          throw new ApiError("IDEMPOTENCY_KEY_REUSED", 409);
        const [c] = await tx.$queryRaw<
          Campaign[]
        >`SELECT * FROM wallet_promotion_campaigns WHERE id=${prior.campaign_id}::uuid`;
        const [g] = await tx.$queryRaw<
          Grant[]
        >`SELECT * FROM wallet_promotion_grants WHERE id=${prior.grant_id}::uuid`;
        return { prize: this.prize(g!, c!, 0) };
      }
      const time = await this.clock(tx);
      if (
        (
          (await tx.$queryRaw`SELECT id FROM wallet_spin_attempts WHERE user_id=${user}::uuid AND realm='TEST' AND india_date=${time.day}::date`) as unknown[]
        ).length
      )
        throw new ApiError("SPIN_USED", 409);
      const c = await this.active("SPIN", tx);
      if (!c || c.id !== version)
        throw new ApiError("SPIN_CAMPAIGN_CHANGED", 409);
      const id = randomUUID(),
        percent = c.segments[randomInt(c.segments.length)]!;
      const g = await this.grant(tx, user, c, percent, "SPIN:" + id, time.day);
      await tx.$executeRaw`INSERT INTO wallet_spin_attempts(id,user_id,campaign_id,india_date,idempotency_key,segment_id,grant_id) VALUES(${id}::uuid,${user}::uuid,${c.id}::uuid,${time.day}::date,${key}::uuid,${String(percent)},${g.id}::uuid)`;
      return { prize: this.prize(g, c, 0) };
    });
  }
  async rewards(user: string) {
    this.assertEnabled();
    const rows = await this.db.$queryRaw<
      (Grant & Campaign)[]
    >`SELECT g.*,c.kind,c.max_discount_paise,c.min_paise,o.quote_id AS resume_quote_id FROM wallet_promotion_grants g JOIN wallet_promotion_campaigns c ON c.id=g.campaign_id LEFT JOIN wallet_purchase_orders o ON o.id=g.bound_order_id WHERE g.user_id=${user}::uuid AND g.realm='TEST' AND g.redeemed_at IS NULL AND (g.expires_at>clock_timestamp() OR g.bound_order_id IS NOT NULL) ORDER BY g.created_at DESC LIMIT 30`;
    return {
      items: rows.map((g) => ({ ...this.prize(g, g, 0), kind: g.kind })),
      server_time: (await this.clock()).now.toISOString(),
    };
  }
  private async bundle(id: string | undefined, tx: Reader = this.db) {
    const rows = id
      ? await tx.$queryRaw<
          Bundle[]
        >`SELECT b.*,p.subunits_per_diamond,p.voice_subunits_per_minute,p.video_subunits_per_minute,p.message_subunits,p.messages_per_block FROM wallet_bundles b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE b.id=${id}::uuid AND b.active AND p.active`
      : await tx.$queryRaw<
          Bundle[]
        >`SELECT b.*,p.subunits_per_diamond,p.voice_subunits_per_minute,p.video_subunits_per_minute,p.message_subunits,p.messages_per_block FROM wallet_bundles b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE b.active AND p.active ORDER BY CASE WHEN b.code='mini' THEN 0 ELSE 1 END,b.sort_order LIMIT 1`;
    if (!rows[0]) throw new ApiError("WALLET_BUNDLE_CHANGED", 409);
    return rows[0];
  }
  private discount(b: Bundle, c: Campaign, percent: number) {
    if (b.amount_paise < c.min_paise || !c.bundle_codes.includes(b.code))
      return 0n;
    const raw = (b.amount_paise * BigInt(percent)) / 100n;
    return [raw, c.max_discount_paise, b.amount_paise - 100n].reduce((a, b) =>
      a < b ? a : b,
    );
  }
  private async benefit(
    user: string,
    b: Bundle,
    reward: string | undefined,
    tx: Reader = this.db,
  ): Promise<Benefit | null> {
    const grants = await tx.$queryRaw<
      Grant[]
    >`SELECT g.* FROM wallet_promotion_grants g JOIN wallet_promotion_campaigns c ON c.id=g.campaign_id WHERE g.user_id=${user}::uuid AND g.realm='TEST' AND g.redeemed_at IS NULL AND NOT c.paused AND g.expires_at>clock_timestamp() AND (${reward ?? null}::uuid IS NULL OR g.id=${reward ?? null}::uuid) ORDER BY g.created_at DESC LIMIT 30`;
    let best: Benefit | null = null;
    for (const g of grants) {
      if (g.bound_order_id) {
        if (reward) throw new ApiError("PROMOTION_BOUND", 409);
        continue;
      }
      const [c] = await tx.$queryRaw<
        Campaign[]
      >`SELECT * FROM wallet_promotion_campaigns WHERE id=${g.campaign_id}::uuid`;
      const d = this.discount(b, c!, g.percent);
      if (d > 0n && (!best || d > best.discount))
        best = { campaign: c!, grant: g, discount: d, percent: g.percent };
    }
    if (reward) {
      if (!best) throw new ApiError("PROMOTION_UNAVAILABLE", 409);
      return best;
    }
    const c = await this.active("WELCOME", tx);
    if (c) {
      const used =
        (await tx.$queryRaw`SELECT id FROM wallet_promotion_grants WHERE user_id=${user}::uuid AND realm='TEST' AND source_key='WELCOME' UNION ALL SELECT id FROM wallet_purchase_orders WHERE user_id=${user}::uuid AND realm='TEST' AND state='SUCCEEDED' LIMIT 1`) as unknown[];
      const d = this.discount(b, c, c.percent);
      if (
        !used.length &&
        d > 0n &&
        (!best || d > best.discount) &&
        (await this.budget(tx, c))
      )
        best = { campaign: c, grant: null, discount: d, percent: c.percent };
    }
    return best;
  }
  async offer(user: string) {
    if (!this.enabled || this.env.values.WALLET_PURCHASES_PAUSED === "true")
      return { offer: null };
    const time = await this.clock();
    const [resume] = await this.db.$queryRaw<
      {
        id: string;
        quote_id: string;
        bundle_id: string;
        credited_subunits: bigint;
        amount_paise: bigint;
        list_amount_paise: bigint;
        percent: number;
        max_discount_paise: bigint;
        min_paise: bigint;
        subunits_per_diamond: bigint;
        kind: string;
      }[]
    >`SELECT o.*,g.percent,c.max_discount_paise,c.min_paise,c.kind,p.subunits_per_diamond FROM wallet_promotion_grants g JOIN wallet_purchase_orders o ON o.id=g.bound_order_id JOIN wallet_promotion_campaigns c ON c.id=g.campaign_id JOIN wallet_pricing_versions p ON p.id=o.pricing_version_id WHERE g.user_id=${user}::uuid AND g.realm='TEST' AND g.redeemed_at IS NULL AND (o.state IN('CREATING','PENDING') OR (o.state='REVIEW' AND o.review_reason='CREATION_UNCERTAIN')) ORDER BY g.created_at DESC LIMIT 1`;
    if (resume)
      return {
        offer: {
          id: resume.id,
          kind: "PROMO",
          bundle_id: resume.bundle_id,
          diamonds: number(resume.credited_subunits),
          bonus_diamonds: 0,
          subunits_per_diamond: number(resume.subunits_per_diamond),
          price: { currency: "INR", amount_minor: number(resume.amount_paise) },
          original_price: {
            currency: "INR",
            amount_minor: number(resume.list_amount_paise),
          },
          discount_percent: resume.percent,
          max_discount_paise: number(resume.max_discount_paise),
          min_recharge_paise: number(resume.min_paise),
          resume_quote_id: resume.quote_id,
          expires_at: null,
          server_time: time.now.toISOString(),
        },
      };
    const b = await this.bundle(undefined),
      benefit = await this.benefit(user, b, undefined);
    const kind = benefit
      ? benefit.campaign.kind === "WELCOME"
        ? "FIRST_RECHARGE"
        : "PROMO"
      : "RECHARGE_REMINDER";
    return {
      offer: {
        id: benefit?.grant?.id ?? benefit?.campaign.id ?? b.id,
        kind,
        bundle_id: b.id,
        diamonds: number(b.credited_subunits),
        bonus_diamonds: 0,
        subunits_per_diamond: number(b.subunits_per_diamond),
        price: {
          currency: "INR",
          amount_minor: number(b.amount_paise - (benefit?.discount ?? 0n)),
        },
        original_price: benefit
          ? { currency: "INR", amount_minor: number(b.amount_paise) }
          : null,
        discount_percent: benefit?.percent ?? 0,
        max_discount_paise: benefit
          ? number(benefit.campaign.max_discount_paise)
          : 0,
        min_recharge_paise: benefit ? number(benefit.campaign.min_paise) : 0,
        reward_id: benefit?.grant?.id ?? null,
        campaign_version: benefit?.campaign.id ?? null,
        pricing_version: b.pricing_version_id,
        expires_at:
          benefit?.grant?.expires_at.toISOString() ??
          benefit?.campaign.ends_at?.toISOString() ??
          null,
        server_time: time.now.toISOString(),
      },
    };
  }
  async quote(
    user: string,
    bundleId: string,
    reward?: string,
    campaignVersion?: string,
    pricingVersion?: string,
  ) {
    this.assertEnabled();
    return this.db.$transaction(async (tx) => {
      await this.accountLock(tx, user);
      const b = await this.bundle(bundleId, tx),
        benefit = await this.benefit(user, b, reward, tx);
      if (pricingVersion && pricingVersion !== b.pricing_version_id)
        throw new ApiError("WALLET_BUNDLE_CHANGED", 409);
      if (campaignVersion && campaignVersion !== benefit?.campaign.id)
        throw new ApiError("PROMOTION_CHANGED", 409);
      const discount = benefit?.discount ?? 0n;
      const [q] = await tx.$queryRaw<
        RechargeQuote[]
      >`INSERT INTO wallet_recharge_quotes(user_id,bundle_id,pricing_version_id,campaign_id,grant_id,list_paise,discount_paise,payable_paise,credited_subunits) VALUES(${user}::uuid,${b.id}::uuid,${b.pricing_version_id}::uuid,${benefit?.campaign.id ?? null}::uuid,${benefit?.grant?.id ?? null}::uuid,${b.amount_paise},${discount},${b.amount_paise - discount},${b.credited_subunits}) RETURNING *`;
      return {
        quote: {
          id: q!.id,
          bundle_id: b.id,
          bundle_name: b.name,
          pricing_version: b.pricing_version_id,
          usage_rates: {
            voice_subunits_per_minute: number(b.voice_subunits_per_minute),
            video_subunits_per_minute: number(b.video_subunits_per_minute),
            chat_subunits_per_block: number(b.message_subunits),
            chat_messages_per_block: number(b.messages_per_block),
          },
          price: { currency: "INR", amount_minor: number(q!.payable_paise) },
          original_price: {
            currency: "INR",
            amount_minor: number(b.amount_paise),
          },
          discount_paise: number(discount),
          discount_percent: benefit?.percent ?? 0,
          diamonds: number(b.credited_subunits),
          subunits_per_diamond: number(b.subunits_per_diamond),
          expires_at: q!.expires_at.toISOString(),
        },
      };
    });
  }
  /** Called under the shared user purchase lock, before any provider network call. */
  async prepare(tx: Tx, user: string, id: string) {
    const [q] = await tx.$queryRaw<
      RechargeQuote[]
    >`SELECT q.*,b.name AS bundle_name FROM wallet_recharge_quotes q JOIN wallet_bundles b ON b.id=q.bundle_id WHERE q.id=${id}::uuid AND q.user_id=${user}::uuid AND q.realm='TEST'`;
    if (!q) throw new ApiError("QUOTE_NOT_FOUND", 404);
    const [existing] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM wallet_purchase_orders WHERE quote_id=${id}::uuid AND user_id=${user}::uuid`;
    if (existing)
      return { quote: q, grantId: q.grant_id, boundId: existing.id };
    this.assertEnabled();
    if (q.expires_at <= (await this.clock(tx)).now)
      throw new ApiError("QUOTE_EXPIRED", 409);
    let grantId = q.grant_id;
    if (q.campaign_id) {
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('wallet:promotion-publication',0))`;
      const [c] = await tx.$queryRaw<
        Campaign[]
      >`SELECT * FROM wallet_promotion_campaigns WHERE id=${q.campaign_id}::uuid`;
      if (!c || c.paused) throw new ApiError("PROMOTION_UNAVAILABLE", 409);
      if (!grantId) {
        const [used] = await tx.$queryRaw<
          { id: string; bound_order_id: string | null }[]
        >`SELECT id,bound_order_id FROM wallet_promotion_grants WHERE user_id=${user}::uuid AND realm='TEST' AND source_key='WELCOME'`;
        if (used) throw new ApiError("PROMOTION_BOUND", 409);
        if (
          (
            (await tx.$queryRaw`SELECT id FROM wallet_purchase_orders WHERE user_id=${user}::uuid AND realm='TEST' AND state='SUCCEEDED' LIMIT 1`) as unknown[]
          ).length
        )
          throw new ApiError("PROMOTION_UNAVAILABLE", 409);
        grantId = (await this.grant(tx, user, c, c.percent, "WELCOME")).id;
      }
      const [g] = await tx.$queryRaw<
        Grant[]
      >`SELECT * FROM wallet_promotion_grants WHERE id=${grantId}::uuid AND user_id=${user}::uuid AND realm='TEST' FOR UPDATE`;
      if (!g || g.redeemed_at) throw new ApiError("PROMOTION_UNAVAILABLE", 409);
      if (g.bound_order_id) {
        const [bound] = await tx.$queryRaw<
          { bundle_id: string }[]
        >`SELECT bundle_id FROM wallet_purchase_orders WHERE id=${g.bound_order_id}::uuid`;
        if (bound?.bundle_id !== q.bundle_id)
          throw new ApiError("PROMOTION_BOUND", 409);
        return { quote: q, grantId, boundId: g.bound_order_id };
      }
      if (g.expires_at <= (await this.clock(tx)).now)
        throw new ApiError("PROMOTION_EXPIRED", 409);
    }
    return { quote: q, grantId, boundId: null };
  }
  async bind(tx: Tx, grant: string | null, order: string) {
    if (grant)
      await tx.$executeRaw`UPDATE wallet_promotion_grants SET bound_order_id=${order}::uuid WHERE id=${grant}::uuid AND bound_order_id IS NULL`;
  }
  async settle(tx: Tx, order: string) {
    await tx.$executeRaw`UPDATE wallet_promotion_grants g SET redeemed_at=clock_timestamp(),used_discount_paise=o.discount_amount_paise FROM wallet_purchase_orders o WHERE o.id=${order}::uuid AND g.id=o.promotion_grant_id AND g.bound_order_id=o.id AND g.redeemed_at IS NULL`;
  }
  async banners(user: string) {
    if (!this.enabled) return [];
    try {
      const { wheel } = await this.wheel(user);
      return wheel.spins_left > 0
        ? [
            {
              id: wheel.version,
              kind: "SPIN",
              title: "Spin & win",
              body: "A free daily spin for a recharge discount",
              cta: "Spin",
              image_url: null,
              target: "30",
              host_id: null,
            },
          ]
        : [];
    } catch {
      return [];
    }
  }
}
