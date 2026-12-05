import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { WalletService, exact } from "./wallet.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { CallRecord } from "../../calls/domain/call-session.js";
import type { WalletPricing } from "../domain/wallet-types.js";
type Tx = Prisma.TransactionClient;
interface Billing {
  call_id: string;
  pricing_version_id: string;
  reserved_subunits: bigint;
  charged_subunits: bigint;
  host_earned_paise: bigint;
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
    const p = await this.wallet.pricing(tx);
    if (acceptedPricing !== p.id)
      throw new ApiError("WALLET_PRICING_CONFIRMATION_REQUIRED", 409, {
        pricing_version: p.id,
      });
    const rate =
      (call.mode === "video"
        ? p.video_subunits_per_minute
        : p.voice_subunits_per_minute) / 60n;
    if (rate <= 0n) throw new ApiError("WALLET_PRICING_UNAVAILABLE", 503);
    const a = await this.wallet.account(
      tx,
      call.caller_id,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      true,
    );
    const available = a.balance - a.reserved;
    if (a.frozen || available < rate)
      throw new ApiError("CALL_INSUFFICIENT_BALANCE", 409);
    const reserved = available < rate * 5n ? available : rate * 5n;
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved+${reserved},revision=revision+1 WHERE id=${a.id}::uuid`;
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
    const rate =
      (b.mode === "video"
        ? p!.video_subunits_per_minute
        : p!.voice_subunits_per_minute) / 60n;
    const hostRate =
      (b.mode === "video"
        ? p!.video_host_paise_per_minute
        : p!.voice_host_paise_per_minute) / 60n;
    let seconds = totalMs / 1000n - b.charged_seconds;
    if (seconds < 0n) seconds = 0n;
    if (seconds * rate > b.reserved_subunits)
      seconds = b.reserved_subunits / rate;
    const debit = seconds * rate,
      earned = seconds * hostRate;
    // Remove this hold before posting; other reservations remain protected.
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved-${b.reserved_subunits},revision=revision+1 WHERE id=${a.id}::uuid`;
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
    const nextRate =
      (call.mode === "video"
        ? p!.video_subunits_per_minute
        : p!.voice_subunits_per_minute) / 60n;
    const available = current.frozen ? 0n : current.balance - current.reserved;
    const reserved = finish
      ? 0n
      : available < nextRate * 5n
        ? available
        : nextRate * 5n;
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=reserved+${reserved} WHERE id=${a.id}::uuid`;
    if (ready && sameMode && !interval)
      await tx.$executeRaw`INSERT INTO call_media_intervals(call_id,mode,started_at) VALUES(${call.id}::uuid,${call.mode},${now})`;
    const deadline = ready
      ? new Date(now.getTime() + exact(reserved / nextRate) * 1000)
      : null;
    await tx.$executeRaw`UPDATE call_billing_states SET reserved_subunits=${reserved},charged_subunits=${b.charged_subunits},host_earned_paise=${b.host_earned_paise},
    billable_ms=${sameMode ? totalMs : 0n},charged_seconds=${sameMode ? b.charged_seconds : 0n},sequence=${b.sequence},mode=${call.mode},last_observed_at=${now},
    funded_until=${deadline},control_until=${new Date(now.getTime() + 5000)},settled_at=${finish ? now : null} WHERE call_id=${call.id}::uuid`;
    return !current.frozen && (finish || reserved >= nextRate);
  }
  async summary(call: CallRecord) {
    if (call.billing_mode !== "PAID_TEST") return null;
    const [r] = await this.wallet.db.$queryRaw<
      (Billing & WalletPricing)[]
    >`SELECT b.*,p.subunits_per_diamond,p.voice_subunits_per_minute,p.video_subunits_per_minute FROM call_billing_states b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE b.call_id=${call.id}::uuid`;
    if (!r) return null;
    const a = await this.wallet.balance(call.caller_id);
    const rate =
      call.mode === "video"
        ? r.video_subunits_per_minute
        : r.voice_subunits_per_minute;
    return {
      ...a,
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
        ((BigInt(a.spendable_subunits) + r.reserved_subunits) * 60n) / rate,
      ),
      rate_per_minute: exact(rate / r.subunits_per_diamond),
      video_rate_per_minute: exact(
        r.video_subunits_per_minute / r.subunits_per_diamond,
      ),
    };
  }
  async chatMeta(tx: Tx | WalletService["db"], user: string) {
    if (!this.wallet.admits(user)) return null;
    const p = await this.wallet.pricing(tx);
    const b = await this.wallet.balance(user, tx);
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
      balance: b.spendable_subunits,
      quota: {
        free_limit: p.free_messages,
        free_used: counter?.free_used ?? 0,
        price_per_message: exact(p.message_subunits),
        price_paise: exact(p.message_subunits),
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
    const p = await this.wallet.pricing(tx);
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
    if (paid) {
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
      await this.wallet.post(
        tx,
        host,
        "EARNINGS",
        "INR_PAISE",
        p.message_host_paise,
        `message:${message}:earn`,
        "CHAT",
        message,
        p.id,
      );
    }
    await tx.$executeRaw`UPDATE chat_daily_usage SET free_used=free_used+${!pending && !paid ? 1 : 0},introductions_used=introductions_used+${pending ? 1 : 0} WHERE realm='TEST' AND user_id=${user}::uuid AND ist_date=${day}::date`;
    await tx.$executeRaw`INSERT INTO chat_message_billing(message_id,pricing_version_id,reason,charged_subunits,host_earned_paise) VALUES(${message}::uuid,${p.id}::uuid,${pending ? "INTRODUCTION" : paid ? "PAID" : "FREE_ALLOWANCE"},${paid ? p.message_subunits : 0n},${paid ? p.message_host_paise : 0n})`;
  }
}
