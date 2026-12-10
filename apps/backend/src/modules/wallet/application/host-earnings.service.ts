import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { isUUID } from "class-validator";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/application/ports.js";
import { WalletService, exact } from "./wallet.service.js";
import {
  earningsRanges,
  type EarningsRange,
  type HostEarningsQuery,
} from "../api/dto/host-earnings.dto.js";

const day = 86_400_000,
  ist = 19_800_000;
export function earningsBounds(range: EarningsRange, at: Date) {
  const local = new Date(at.getTime() + ist);
  const today =
    Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate()) -
    ist;
  const days = {
    today: 1,
    yesterday: 1,
    "7d": 7,
    "30d": 30,
    "90d": 90,
    year: 365,
  }[range];
  return {
    from: new Date(today - (range === "yesterday" ? 1 : days - 1) * day),
    to: new Date(today + (range === "yesterday" ? 0 : 1) * day),
  };
}

type EarningRow = {
  id: string;
  source: string;
  source_id: string;
  credited_at: Date;
  amount_paise: bigint;
  voice_paise: bigint;
  video_paise: bigint;
  voice_seconds: bigint;
  video_seconds: bigint;
  counterpart_name: string | null;
  photo_path: string | null;
  photo_version: string | null;
};

@Injectable()
export class HostEarningsService {
  constructor(@Inject(WalletService) private readonly wallet: WalletService) {}

  async list(user: UserRecord, query: HostEarningsQuery, now?: Date) {
    assertPostOnboardingAccess(user);
    if (
      user.role !== "HOST" ||
      user.status !== "ACTIVE" ||
      !this.wallet.admits(user.id)
    )
      throw new ApiError("WALLET_UNAVAILABLE", 403);
    now??=(await this.wallet.db.$queryRaw<{now:Date}[]>`SELECT statement_timestamp() AS now`)[0]!.now;
    const range = query.range ?? "today";
    if (!earningsRanges.includes(range))
      throw new ApiError("VALIDATION_FAILED", 422);
    const scope = JSON.stringify([user.id, range]);
    let asOf = now,
      before: { at: Date; id: string } | null = null;
    if (query.cursor) {
      try {
        if (query.cursor.length > 1024) throw new Error();
        const value = JSON.parse(
          Buffer.from(query.cursor, "base64url").toString("utf8"),
        );
        const snapshot = new Date(value.snapshot),
          at = new Date(value.at);
        if (
          value.scope !== scope ||
          typeof value.snapshot !== "string" ||
          typeof value.at !== "string" ||
          !Number.isFinite(snapshot.getTime()) ||
          !Number.isFinite(at.getTime()) ||
          snapshot.getTime() > now.getTime() ||
          at > snapshot ||
          typeof value.id !== "string" ||
          !isUUID(value.id)
        )
          throw new Error();
        asOf = snapshot;
        before = { at, id: value.id };
      } catch {
        throw new ApiError("VALIDATION_FAILED", 422);
      }
    }
    const bounds = earningsBounds(range, asOf);
    // Use posted ledger amounts; no current rate can re-price an historical credit.
    // One call row groups its accrual ticks, retaining mode-specific paid duration.
    const entries = Prisma.sql`WITH credits AS MATERIALIZED (
      SELECT j.id,j.source,j.source_id,j.operation_key,j.created_at,l.amount
      FROM ledger_accounts a JOIN ledger_lines l ON l.account_id=a.id
      JOIN ledger_journals j ON j.id=l.journal_id
      WHERE a.owner_id=${user.id}::uuid AND a.realm='TEST' AND j.source NOT IN('WITHDRAWAL','WITHDRAWAL_REVERSAL')
        AND a.kind='EARNINGS' AND a.unit='INR_PAISE'
        AND j.created_at>=${bounds.from} AND j.created_at<${bounds.to} AND j.created_at<=${asOf}
    ), grouped AS (
      SELECT source,source_id,min(id::text)::uuid AS id,
        date_trunc('milliseconds',max(created_at)) AS credited_at,sum(amount)::bigint AS amount_paise
      FROM credits GROUP BY source,source_id
    ), usage AS (
      SELECT e.source_id,
        COALESCE(sum(c.seconds) FILTER(WHERE c.mode='voice'),0)::bigint AS voice_seconds,
        COALESCE(sum(c.seconds) FILTER(WHERE c.mode='video'),0)::bigint AS video_seconds,
        COALESCE(sum(e.amount) FILTER(WHERE c.mode='voice'),0)::bigint AS voice_paise,
        COALESCE(sum(e.amount) FILTER(WHERE c.mode='video'),0)::bigint AS video_paise
      FROM credits e JOIN call_usage_charges c ON e.source='CALL' AND e.source_id=c.call_id::text
        AND e.operation_key='call:'||c.call_id::text||':'||c.sequence::text||':earn'
      GROUP BY e.source_id
    ), entries AS (
      SELECT g.*,COALESCE(v.voice_seconds,0)::bigint AS voice_seconds,
        CASE WHEN g.source='CHAT' THEN COALESCE((SELECT p.messages_per_block FROM chat_paid_block_messages bm
          JOIN chat_paid_blocks b ON b.id=bm.block_id JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id
          WHERE bm.message_id::text=g.source_id),1) ELSE 0 END AS paid_message_count,
        COALESCE(v.video_seconds,0)::bigint AS video_seconds,
        COALESCE(v.voice_paise,0)::bigint AS voice_paise,
        COALESCE(v.video_paise,0)::bigint AS video_paise,
        u.nickname AS counterpart_name,
        COALESCE(u.avatar_asset_id::text,u.avatar_preset_id) AS photo_version,
        CASE WHEN c.id IS NOT NULL THEN '/calls/'||c.id::text||'/peer-photo'
          WHEN t.id IS NOT NULL THEN '/chats/'||t.id::text||'/peer-photo' END AS photo_path
      FROM grouped g LEFT JOIN usage v ON v.source_id=g.source_id AND g.source='CALL'
      LEFT JOIN call_sessions c ON g.source='CALL' AND c.id::text=g.source_id AND c.host_id=${user.id}::uuid
      LEFT JOIN chat_messages m ON g.source='CHAT' AND m.id::text=g.source_id
      LEFT JOIN chat_threads t ON t.id=m.chat_id AND t.host_id=${user.id}::uuid
      LEFT JOIN users u ON u.id=CASE WHEN g.source='CALL' THEN c.caller_id WHEN t.id IS NOT NULL THEN m.sender_id END
    )`;
    const [summary, rows] = await this.wallet.db.$transaction(
      async (tx) => {
        const totals = await tx.$queryRaw<
          {
            total_paise: bigint;
            voice_paise: bigint;
            video_paise: bigint;
            message_paise: bigint;
            adjustment_paise: bigint;
            call_count: bigint;
            message_count: bigint;
            voice_seconds: bigint;
            video_seconds: bigint;
          }[]
        >(Prisma.sql`${entries} SELECT
        COALESCE(sum(amount_paise),0)::bigint AS total_paise,
        COALESCE(sum(voice_paise),0)::bigint AS voice_paise,
        COALESCE(sum(video_paise),0)::bigint AS video_paise,
        COALESCE(sum(amount_paise) FILTER(WHERE source='CHAT'),0)::bigint AS message_paise,
        COALESCE(sum(amount_paise-voice_paise-video_paise) FILTER(WHERE source<>'CHAT'),0)::bigint AS adjustment_paise,
        count(*) FILTER(WHERE source='CALL')::bigint AS call_count,
        COALESCE(sum(paid_message_count),0)::bigint AS message_count,
        COALESCE(sum(voice_seconds),0)::bigint AS voice_seconds,
        COALESCE(sum(video_seconds),0)::bigint AS video_seconds FROM entries`);
        const page = await tx.$queryRaw<
          EarningRow[]
        >(Prisma.sql`${entries} SELECT * FROM entries
        ${before ? Prisma.sql`WHERE (credited_at,id)<(${before.at},${before.id}::uuid)` : Prisma.empty}
        ORDER BY credited_at DESC,id DESC LIMIT 31`);
        return [totals[0]!, page] as const;
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
    const page = rows.slice(0, 30),
      last = page.at(-1);
    return {
      range,
      reporting_timezone: "Asia/Kolkata",
      currency: "INR",
      from: bounds.from.toISOString(),
      to: bounds.to.toISOString(),
      as_of: asOf.toISOString(),
      summary: Object.fromEntries(
        Object.entries(summary).map(([key, value]) => [key, exact(value)]),
      ),
      items: page.map((row) => ({
        id: row.id,
        kind:
          row.source === "CHAT"
            ? "MESSAGE"
            : row.source !== "CALL"
              ? "ADJUSTMENT"
              : row.voice_seconds > 0n && row.video_seconds > 0n
                ? "MIXED"
                : row.video_seconds > 0n
                  ? "VIDEO"
                  : "VOICE",
        counterpart_name: row.counterpart_name,
        counterpart_photo_url:
          row.photo_path && row.photo_version
            ? `${row.photo_path}?v=${encodeURIComponent(row.photo_version)}`
            : null,
        amount_paise: exact(row.amount_paise),
        credited_at: row.credited_at.toISOString(),
        duration_seconds: exact(row.voice_seconds + row.video_seconds),
        voice_seconds: exact(row.voice_seconds),
        video_seconds: exact(row.video_seconds),
      })),
      next_cursor:
        rows.length > 30 && last
          ? Buffer.from(
              JSON.stringify({
                scope,
                snapshot: asOf.toISOString(),
                at: last.credited_at.toISOString(),
                id: last.id,
              }),
            ).toString("base64url")
          : null,
    };
  }
}
