import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { WalletService, exact } from "./wallet.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { CallRecord } from "../../calls/domain/call-session.js";
import type { WalletPricing } from "../domain/wallet-types.js";
import { accrueHostPaise } from "../domain/host-accrual.js";
import { roundedCallCharge, fundedSeconds } from "../domain/call-funding.js";
import { randomUUID } from "node:crypto";
type Tx = Prisma.TransactionClient;
interface Billing {
  call_id: string;
  pricing_version_id: string;
  reserved_subunits: bigint;
  charged_subunits: bigint;
  host_earned_paise: bigint;
  host_accrual_numerator: bigint;
  customer_accrual_numerator: bigint;
  billable_ms: bigint;
  charged_seconds: bigint;
  sequence: number;
  mode: "voice" | "video";
  last_observed_at: Date | null;
  caller_seen_at: Date | null;
  host_seen_at: Date | null;
  caller_ready: boolean;
  host_ready: boolean;
  caller_video: boolean;
  host_video: boolean;
  funded_until: Date | null;
  control_until: Date | null;
  settled_at: Date | null;
}
@Injectable()
export class UsageBilling {
  constructor(@Inject(WalletService) readonly wallet: WalletService) {}
  async admitCall(tx: Tx, call: CallRecord, acceptedPricing?: string) {
    if (this.wallet.admits(call.caller_id) !== this.wallet.admits(call.host_id))
      throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    if (!this.wallet.admits(call.caller_id)) return;
    if (this.wallet.env.values.WALLET_CALLS_PAUSED === "true")
      throw new ApiError("PAID_CALLS_PAUSED", 503);
    await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended('wallet:paid-call-capacity',0))`;
    const [capacity] = await tx.$queryRaw<
      { n: bigint }[]
    >`SELECT count(*)::bigint n FROM call_sessions WHERE billing_mode='PAID_TEST' AND state<>'ENDED'`;
    if (
      capacity!.n >=
      BigInt(this.wallet.env.number("WALLET_MAX_PAID_CALLS", 5, 1, 5))
    )
      throw new ApiError("PAID_CALL_CAPACITY", 503, null, 2);
    if (!this.wallet.admits(call.host_id))
      throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    const a=await this.wallet.account(tx,call.caller_id,"SPENDING","DIAMOND_SUBUNIT",true);
    const p = await this.wallet.pricingForService(call.caller_id,call.mode,tx);
    if (acceptedPricing !== p.id)
      throw new ApiError("WALLET_PRICING_CONFIRMATION_REQUIRED", 409, {
        pricing_version: p.id,
      });
    const minuteRate = (call.mode === "video"
        ? p.video_subunits_per_minute
        : p.voice_subunits_per_minute);
    const whole=p.billing_policy==="WHOLE_DIAMOND_SECONDS";
    const rate=whole?p.subunits_per_diamond:minuteRate/60n;
    if (rate <= 0n) throw new ApiError("WALLET_PRICING_UNAVAILABLE", 503);
    const available = this.wallet.available(a,p);
    if (a.frozen || available < rate)
      throw new ApiError("CALL_INSUFFICIENT_BALANCE", 409);
    const desired=whole?roundedCallCharge(minuteRate*5n,p.subunits_per_diamond):rate*5n;
    const spendable=whole?available/p.subunits_per_diamond*p.subunits_per_diamond:available;
    const reserved = spendable < desired ? spendable : desired;
    await this.wallet.reserve(tx,a,p,reserved);
    await tx.$executeRaw`INSERT INTO call_billing_states(call_id,pricing_version_id,reserved_subunits,mode) VALUES(${call.id}::uuid,${p.id}::uuid,${reserved},${call.mode})`;
    await tx.$executeRaw`UPDATE call_sessions SET billing_mode='PAID_TEST' WHERE id=${call.id}::uuid`;
    call.billing_mode = "PAID_TEST";
  }
  private async state(tx: Tx, call: string) {
    return (
      await tx.$queryRaw<
        Billing[]
      >`SELECT * FROM call_billing_states WHERE call_id=${call}::uuid FOR UPDATE`
    )[0];
  }
  async acknowledge(
    tx: Tx,
    call: CallRecord,
    user: string,
    ready: boolean,
    video: boolean,
  ) {
    if (call.billing_mode !== "PAID_TEST" || call.state === "ENDED") return;
    if (user === call.caller_id)
      await tx.$executeRaw`UPDATE call_billing_states SET caller_seen_at=clock_timestamp(),caller_ready=${ready},caller_video=${video} WHERE call_id=${call.id}::uuid`;
    else
      await tx.$executeRaw`UPDATE call_billing_states SET host_seen_at=clock_timestamp(),host_ready=${ready},host_video=${video} WHERE call_id=${call.id}::uuid`;
  }
  /** Reconciliation owns call/identity locks. Provider I/O has completed before entry. */
  async settleCall(
    tx: Tx,
    call: CallRecord,
    providerReady: boolean | undefined,
    now: Date,
    finish = false,
  ): Promise<boolean> {
    if (call.billing_mode !== "PAID_TEST") return true;
    const b = await this.state(tx, call.id);
    if (!b || b.settled_at) return false;
    const [p] = await tx.$queryRaw<
      WalletPricing[]
    >`SELECT * FROM wallet_pricing_versions WHERE id=${b.pricing_version_id}::uuid`;
    const a = await this.wallet.account(
      tx,
      call.caller_id,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      true,
    );
    // Only server-observed published tracks establish billable media. Client
    // acknowledgements are diagnostic and cannot opt an active call out of billing.
    const ready =
      !finish &&
      !a.frozen &&
      providerReady === true &&
      (call.mode !== "video" || call.video_grants_ready);
    const sameMode = b.mode === call.mode;
    const [interval] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM call_media_intervals WHERE call_id=${call.id}::uuid AND ended_at IS NULL`;
    const gap = b.last_observed_at
      ? Math.max(0, now.getTime() - b.last_observed_at.getTime())
      : 0;
    // Unknown intervals are never reconstructed from an elapsed wall clock after a crash.
    const addedMs = ready && sameMode && interval && gap <= 3000 ? gap : 0;
    const totalMs = b.billable_ms + BigInt(addedMs);
    const minuteRate =
      (b.mode === "video"
        ? p!.video_subunits_per_minute
        : p!.voice_subunits_per_minute);
    const whole=p!.billing_policy==="WHOLE_DIAMOND_SECONDS";
    const rate=minuteRate/60n;
    const hostRate =
      (b.mode === "video"
        ? p!.video_host_paise_per_minute
        : p!.voice_host_paise_per_minute);
    let seconds = totalMs / 1000n - b.charged_seconds;
    if (seconds < 0n) seconds = 0n;
    const funded=whole?fundedSeconds(b.customer_accrual_numerator,b.charged_subunits,b.reserved_subunits,minuteRate):b.reserved_subunits/rate;
    if(seconds>funded)seconds=funded;
    const nextNumerator=b.customer_accrual_numerator+seconds*minuteRate;
    const debit = whole?roundedCallCharge(nextNumerator,p!.subunits_per_diamond)-b.charged_subunits:seconds*rate;
    const accrual = accrueHostPaise(b.host_accrual_numerator, b.host_earned_paise, seconds, hostRate);
    const earned = accrual.earned;
    // Remove this hold before posting; other reservations remain protected.
    await this.wallet.reserve(tx,a,p!,-b.reserved_subunits);
    if (seconds > 0n && !a.frozen) {
      const sequence = b.sequence + 1;
      await this.wallet.post(
        tx,
        call.caller_id,
        "SPENDING",
        "DIAMOND_SUBUNIT",
        -debit,
        `call:${call.id}:${sequence}:spend`,
        "CALL",
        call.id,
        p!.id,
      );
      await this.wallet.post(
        tx,
        call.host_id,
        "EARNINGS",
        "INR_PAISE",
        earned,
        `call:${call.id}:${sequence}:earn`,
        "CALL",
        call.id,
        p!.id,
      );
      await tx.$executeRaw`INSERT INTO call_usage_charges(call_id,sequence,mode,seconds,charged_subunits,host_earned_paise) VALUES(${call.id}::uuid,${sequence},${b.mode},${exact(seconds)},${debit},${earned})`;
      b.sequence = sequence;
      b.charged_subunits += debit;
      b.host_earned_paise += earned;
      b.host_accrual_numerator = accrual.numerator;
      b.customer_accrual_numerator=nextNumerator;
      b.charged_seconds += seconds;
    }
    if (interval && (!ready || !sameMode || finish))
      await tx.$executeRaw`UPDATE call_media_intervals SET ended_at=${b.last_observed_at ?? now}::timestamptz WHERE id=${interval.id}::uuid`;
    const current = await this.wallet.account(
      tx,
      call.caller_id,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      true,
    );
    const nextMinuteRate =
      (call.mode === "video"
        ? p!.video_subunits_per_minute
        : p!.voice_subunits_per_minute);
    const nextRate=nextMinuteRate/60n;
    const available = this.wallet.available(current,p!);
    const desired=whole?roundedCallCharge(b.customer_accrual_numerator+nextMinuteRate*5n,p!.subunits_per_diamond)-b.charged_subunits:nextRate*5n;
    const spendable=whole?available/p!.subunits_per_diamond*p!.subunits_per_diamond:available;
    const reserved = finish
      ? 0n
      : spendable < desired ? spendable : desired;
    await this.wallet.reserve(tx,current,p!,reserved);
    if (ready && sameMode && !interval)
      await tx.$executeRaw`INSERT INTO call_media_intervals(call_id,mode,started_at) VALUES(${call.id}::uuid,${call.mode},${now})`;
    const remaining=whole?fundedSeconds(b.customer_accrual_numerator,b.charged_subunits,reserved,nextMinuteRate):reserved/nextRate;
    const deadline = ready
      ? new Date(now.getTime() + exact(remaining) * 1000)
      : null;
    await tx.$executeRaw`UPDATE call_billing_states SET reserved_subunits=${reserved},charged_subunits=${b.charged_subunits},host_earned_paise=${b.host_earned_paise},
    host_accrual_numerator=${b.host_accrual_numerator},
    customer_accrual_numerator=${b.customer_accrual_numerator},
    billable_ms=${sameMode ? totalMs : 0n},charged_seconds=${sameMode ? b.charged_seconds : 0n},sequence=${b.sequence},mode=${call.mode},last_observed_at=${now},
    funded_until=${deadline},control_until=${new Date(now.getTime() + 5000)},settled_at=${finish ? now : null} WHERE call_id=${call.id}::uuid`;
    return !current.frozen && (finish || remaining>=1n);
  }
  async summary(call: CallRecord) {
    if (call.billing_mode !== "PAID_TEST") return null;
    const [r] = await this.wallet.db.$queryRaw<
      (Billing & WalletPricing)[]
    >`SELECT b.*,p.subunits_per_diamond,p.voice_subunits_per_minute,p.video_subunits_per_minute,p.billing_policy FROM call_billing_states b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE b.call_id=${call.id}::uuid`;
    if (!r) return null;
    const a = await this.wallet.balance(call.caller_id);
    const account=await this.wallet.account(this.wallet.db,call.caller_id,"SPENDING","DIAMOND_SUBUNIT");
    const spendable=this.wallet.available(account,r);
    const rate =
      call.mode === "video"
        ? r.video_subunits_per_minute
        : r.voice_subunits_per_minute;
    return {
      ...a,
      spendable_subunits:exact(spendable),
      pricing_version: r.pricing_version_id,
      charged_subunits: exact(r.charged_subunits),
      host_earned_paise: exact(r.host_earned_paise),
      billable_seconds: exact(
        (
          await this.wallet.db.$queryRaw<
            { n: bigint }[]
          >`SELECT COALESCE(sum(seconds),0)::bigint n FROM call_usage_charges WHERE call_id=${call.id}::uuid`
        )[0]!.n,
      ),
      funded_until: r.funded_until?.toISOString() ?? null,
      control_until: r.control_until?.toISOString() ?? null,
      seconds_left: exact(
        r.billing_policy==="WHOLE_DIAMOND_SECONDS"?
          fundedSeconds(r.customer_accrual_numerator,r.charged_subunits,spendable+r.reserved_subunits,rate):
          ((spendable+r.reserved_subunits)*60n)/rate,
      ),
      rate_per_minute: exact(rate / r.subunits_per_diamond),
      video_rate_per_minute: exact(
        r.video_subunits_per_minute / r.subunits_per_diamond,
      ),
      video_minimum_subunits: exact(r.billing_policy==="WHOLE_DIAMOND_SECONDS"?
        roundedCallCharge(r.customer_accrual_numerator+r.video_subunits_per_minute,r.subunits_per_diamond)-r.charged_subunits:
        r.video_subunits_per_minute/60n),
    };
  }
  async chatMeta(tx: Tx | WalletService["db"], user: string, chat?: string) {
    if (!this.wallet.admits(user)) return null;
    const block=chat?await this.openBlock(tx,chat):undefined;
    const [pending] = chat ? await tx.$queryRaw<{
      blocks: number; delivered: number; messages: number; last_sent: number | null; last_delivered: number | null;
    }[]>`SELECT count(*)::int blocks,COALESCE(sum(b.delivered),0)::int delivered,
      COALESCE(sum(p.messages_per_block),0)::int messages,
      (array_agg(b.sent ORDER BY b.created_at DESC,b.id DESC))[1] last_sent,
      (array_agg(b.delivered ORDER BY b.created_at DESC,b.id DESC))[1] last_delivered
      FROM chat_paid_blocks b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id
      WHERE b.chat_id=${chat}::uuid AND b.user_id=${user}::uuid AND b.settled_at IS NULL` : [];
    const p=block? (await tx.$queryRaw<WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${block.pricing_version_id}::uuid`)[0]!:
      await this.wallet.pricingForService(user,"chat",tx);
    const [account]=await tx.$queryRaw<Parameters<WalletService["available"]>[0][]>`SELECT * FROM ledger_accounts WHERE owner_id=${user}::uuid AND realm='TEST' AND kind='SPENDING'`;
    const available=account?this.wallet.available(account,p):0n;
    const [counter] = await tx.$queryRaw<
      { free_used: number }[]
    >`SELECT free_used FROM chat_daily_usage WHERE realm='TEST' AND user_id=${user}::uuid AND ist_date=(clock_timestamp() AT TIME ZONE 'Asia/Kolkata')::date`;
    const [clock] = await tx.$queryRaw<
      { reset_at: Date }[]
    >`SELECT ((date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata')+interval '1 day') AT TIME ZONE 'Asia/Kolkata') AS reset_at`;
    return {
      billing_mode: "PAID_TEST",
      pricing_version: p.id,
      subunits_per_diamond: exact(p.subunits_per_diamond),
      balance: exact(available),
      quota: {
        free_limit: p.free_messages,
        free_used: counter?.free_used ?? 0,
        price_per_message: exact(p.message_subunits),
        ...(p.billing_policy==="LEGACY_SECONDS"?{price_paise:exact(p.message_subunits)}:{}),
        messages_per_block:p.messages_per_block,
        price_per_block_diamonds:p.billing_policy==="WHOLE_DIAMOND_SECONDS"?exact(p.message_subunits/p.subunits_per_diamond):0,
        block_sent:block?.sent??pending?.last_sent??0,
        block_delivered:block?.delivered??pending?.last_delivered??0,
        pending_blocks: pending?.blocks ?? 0,
        pending_delivered: pending?.delivered ?? 0,
        pending_messages: pending?.messages ?? 0,
        next_send_required_subunits: block&&block.sent<p.messages_per_block?0:exact(p.message_subunits),
        reset_at: clock!.reset_at.toISOString(),
      },
    };
  }
  async chargeMessage(
    tx: Tx,
    user: string,
    host: string,
    message: string,
    pending: boolean,
    acceptedPricing?: string,
  ) {
    if (this.wallet.admits(user) !== this.wallet.admits(host)) throw new ApiError('CHAT_UNAVAILABLE', 403);
    if (!this.wallet.admits(user)) return;
    if (this.wallet.env.values.WALLET_CHAT_PAUSED === "true")
      throw new ApiError("PAID_CHAT_PAUSED", 503);
    const [messageRow]=await tx.$queryRaw<{chat_id:string}[]>`SELECT m.chat_id FROM chat_messages m JOIN chat_threads t ON t.id=m.chat_id
      WHERE m.id=${message}::uuid FOR UPDATE OF t`;
    const block=await this.openBlock(tx,messageRow!.chat_id);
    const p=block?(await tx.$queryRaw<WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${block.pricing_version_id}::uuid`)[0]!:
      await this.wallet.pricingForService(user,"chat",tx);
    if (acceptedPricing !== p.id)
      throw new ApiError("WALLET_PRICING_CONFIRMATION_REQUIRED", 409, {
        pricing_version: p.id,
      });
    const [clock] = await tx.$queryRaw<{ day: string }[]>`SELECT (statement_timestamp() AT TIME ZONE 'Asia/Kolkata')::date::text AS day`;
    const day = clock!.day;
    await tx.$executeRaw`INSERT INTO chat_daily_usage(realm,user_id,ist_date) VALUES('TEST',${user}::uuid,${day}::date) ON CONFLICT DO NOTHING`;
    const [c] = await tx.$queryRaw<
      { free_used: number; introductions_used: number }[]
    >`SELECT * FROM chat_daily_usage WHERE realm='TEST' AND user_id=${user}::uuid AND ist_date=${day}::date FOR UPDATE`;
    if (pending && c!.introductions_used >= p.introductions)
      throw new ApiError("CHAT_REQUEST_LIMIT", 429, null, 60);
    const paid = !pending && c!.free_used >= p.free_messages;
    if (paid && p.billing_policy==="WHOLE_DIAMOND_SECONDS") {
      const account=await this.wallet.account(tx,user,"SPENDING","DIAMOND_SUBUNIT",true);
      let selected=block;
      if(!selected) {
        await this.wallet.reserve(tx,account,p,p.message_subunits);
        selected={id:randomUUID(),pricing_version_id:p.id,sent:0,delivered:0};
        await tx.$executeRaw`INSERT INTO chat_paid_blocks(id,chat_id,user_id,host_id,pricing_version_id,reserved_subunits)
          VALUES(${selected.id}::uuid,${messageRow!.chat_id}::uuid,${user}::uuid,${host}::uuid,${p.id}::uuid,${p.message_subunits})`;
      }
      await tx.$executeRaw`INSERT INTO chat_paid_block_messages(message_id,block_id) VALUES(${message}::uuid,${selected.id}::uuid)`;
      await tx.$executeRaw`UPDATE chat_paid_blocks SET sent=sent+1 WHERE id=${selected.id}::uuid`;
    } else if (paid) {
      await this.wallet.post(
        tx,
        user,
        "SPENDING",
        "DIAMOND_SUBUNIT",
        -p.message_subunits,
        `message:${message}:spend`,
        "CHAT",
        message,
        p.id,
      );
      await tx.$executeRaw`INSERT INTO chat_delivery_earnings(message_id,host_id,pricing_version_id,amount_paise)
        VALUES(${message}::uuid,${host}::uuid,${p.id}::uuid,${p.message_host_paise})`;
    }
    await tx.$executeRaw`UPDATE chat_daily_usage SET free_used=free_used+${!pending && !paid ? 1 : 0},introductions_used=introductions_used+${pending ? 1 : 0} WHERE realm='TEST' AND user_id=${user}::uuid AND ist_date=${day}::date`;
    await tx.$executeRaw`INSERT INTO chat_message_billing(message_id,pricing_version_id,reason,charged_subunits,host_earned_paise) VALUES(${message}::uuid,${p.id}::uuid,${pending ? "INTRODUCTION" : paid ? "PAID" : "FREE_ALLOWANCE"},${paid&&p.billing_policy==="LEGACY_SECONDS" ? p.message_subunits : 0n},${0n})`;
  }
  private async openBlock(tx: Tx | WalletService["db"], chat: string) {
    return (await tx.$queryRaw<{id:string;pricing_version_id:string;sent:number;delivered:number}[]>`
      SELECT b.* FROM chat_paid_blocks b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id
      WHERE b.chat_id=${chat}::uuid AND b.settled_at IS NULL AND b.sent<p.messages_per_block ORDER BY b.created_at,b.id LIMIT 1`)[0];
  }
  async delivered(tx: Tx, chat: string, recipient: string, through: bigint) {
    const legacy=await tx.$queryRaw<{message_id:string;host_id:string;pricing_version_id:string;amount_paise:bigint}[]>`
      SELECT e.* FROM chat_delivery_earnings e JOIN chat_messages m ON m.id=e.message_id
      WHERE m.chat_id=${chat}::uuid AND e.host_id=${recipient}::uuid AND m.seq<=${through} AND e.posted_at IS NULL
      ORDER BY m.seq FOR UPDATE OF e`;
    for(const e of legacy) {
      await this.wallet.post(tx,e.host_id,"EARNINGS","INR_PAISE",e.amount_paise,`message:${e.message_id}:earn`,"CHAT",e.message_id,e.pricing_version_id);
      await tx.$executeRaw`UPDATE chat_delivery_earnings SET posted_at=clock_timestamp() WHERE message_id=${e.message_id}::uuid`;
    }
    const blocks=await tx.$queryRaw<{id:string;user_id:string;host_id:string;pricing_version_id:string;reserved_subunits:bigint}[]>`
      SELECT b.* FROM chat_paid_blocks b WHERE b.chat_id=${chat}::uuid AND b.host_id=${recipient}::uuid AND b.settled_at IS NULL
      AND EXISTS(SELECT 1 FROM chat_paid_block_messages bm JOIN chat_messages m ON m.id=bm.message_id
        WHERE bm.block_id=b.id AND m.seq<=${through}) ORDER BY b.created_at,b.id FOR UPDATE OF b`;
    for(const block of blocks) {
      await tx.$executeRaw`UPDATE chat_paid_block_messages bm SET delivered_at=clock_timestamp() FROM chat_messages m
        WHERE bm.message_id=m.id AND bm.block_id=${block.id}::uuid AND m.seq<=${through} AND bm.delivered_at IS NULL`;
      const [count]=await tx.$queryRaw<{n:number;message:string}[]>`SELECT count(*)::integer n,min(message_id::text) message
        FROM chat_paid_block_messages WHERE block_id=${block.id}::uuid AND delivered_at IS NOT NULL`;
      await tx.$executeRaw`UPDATE chat_paid_blocks SET delivered=${count!.n} WHERE id=${block.id}::uuid`;
      const [p]=await tx.$queryRaw<WalletPricing[]>`SELECT * FROM wallet_pricing_versions WHERE id=${block.pricing_version_id}::uuid`;
      if(count!.n!==p!.messages_per_block)continue;
      const account=await this.wallet.account(tx,block.user_id,"SPENDING","DIAMOND_SUBUNIT",true);
      await this.wallet.reserve(tx,account,p!,-block.reserved_subunits);
      await this.wallet.post(tx,block.user_id,"SPENDING","DIAMOND_SUBUNIT",-block.reserved_subunits,`chat-block:${block.id}:spend`,"CHAT",count!.message,p!.id);
      await this.wallet.post(tx,block.host_id,"EARNINGS","INR_PAISE",p!.message_host_paise,`chat-block:${block.id}:earn`,"CHAT",count!.message,p!.id);
      await tx.$executeRaw`UPDATE chat_paid_blocks SET settled_at=clock_timestamp() WHERE id=${block.id}::uuid`;
    }
  }

}
