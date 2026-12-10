import { Inject, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { isUUID } from 'class-validator';
import {WalletService,exact} from '../../wallet/application/wallet.service.js';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { UserRecord } from '../../auth/application/ports.js';
import type { HostCallsQuery } from '../api/dto/host-call-history.dto.js';

// One classification drives both the list filters and measured daily totals.
const outcome = Prisma.sql`CASE
  WHEN c.end_reason='NO_ANSWER' THEN 'MISSED'
  WHEN c.end_reason='DECLINED' THEN 'REJECTED'
  WHEN c.end_reason='CANCELLED' THEN 'CANCELLED'
  WHEN c.end_reason='HUNG_UP' AND c.connected_at IS NOT NULL THEN 'ANSWERED'
  WHEN c.end_reason='DROPPED' AND c.connected_at IS NOT NULL THEN 'INTERRUPTED'
  WHEN c.end_reason='BLOCKED' AND c.connected_at IS NOT NULL THEN 'INTERRUPTED'
  WHEN c.end_reason IN ('UNAVAILABLE','BLOCKED') THEN 'UNAVAILABLE'
  ELSE 'FAILED' END`;
type HistoryRow = {
  id: string; nickname: string | null; created_at: Date; connected_at: Date | null;
  ended_at: Date; end_reason: string; mode: string; status: string; duration_seconds: number; earnings_paise:bigint|null;
};

@Injectable()
export class HostCallHistoryService {
  constructor(@Inject(Database) private readonly db: Database,@Inject(WalletService) private readonly wallet:WalletService) {}
  private authorize(user: UserRecord) {
    if (user.role !== 'HOST' || user.status !== 'ACTIVE' || user.onboarding_step !== 'DONE')
      throw new ApiError('CALL_FORBIDDEN', 403);
  }
  private day(value?: string) {
    if (value === undefined) return null;
    const date = new Date(value + 'T00:00:00.000Z');
    if (!Number.isFinite(date.getTime()) || date.getUTCFullYear() < 1 || date.toISOString().slice(0, 10) !== value)
      throw new ApiError('VALIDATION_FAILED', 422);
    return value;
  }
  async list(user: UserRecord, query: HostCallsQuery) {
    this.authorize(user);
    const from = this.day(query.from), to = this.day(query.to);
    if (from && to && from > to) throw new ApiError('VALIDATION_FAILED', 422);
    const scope = JSON.stringify([user.id, query.status ?? null, from, to]);
    let before: { at: string; id: string } | null = null;
    if (query.cursor) {
      try {
        const cursor = JSON.parse(Buffer.from(query.cursor, 'base64url').toString('utf8'));
        if (cursor.scope !== scope || !isUUID(cursor.id) || typeof cursor.at !== 'string' ||
          !Number.isFinite(Date.parse(cursor.at))) throw new Error('cursor');
        before = cursor;
      } catch { throw new ApiError('VALIDATION_FAILED', 422); }
    }
    const rows = await this.db.$queryRaw<HistoryRow[]>(Prisma.sql`
      SELECT c.id,u.nickname,c.created_at,c.connected_at,c.ended_at,c.end_reason,c.mode,
        (SELECT b.host_earned_paise FROM call_billing_states b WHERE b.call_id=c.id) AS earnings_paise,
        ${outcome} AS status,
        CASE WHEN c.connected_at IS NULL THEN 0 ELSE
          GREATEST(0,floor(extract(epoch FROM c.ended_at-c.connected_at)))::int END AS duration_seconds
      FROM call_sessions c JOIN users u ON u.id=c.caller_id
      WHERE c.host_id=${user.id}::uuid AND c.state='ENDED'
        ${query.status ? Prisma.sql`AND (${outcome})=${query.status}` : Prisma.empty}
        ${from ? Prisma.sql`AND c.ended_at>=(${from}::date::timestamp AT TIME ZONE 'Asia/Kolkata')` : Prisma.empty}
        ${to ? Prisma.sql`AND c.ended_at<((${to}::date+1)::timestamp AT TIME ZONE 'Asia/Kolkata')` : Prisma.empty}
        ${before ? Prisma.sql`AND (c.ended_at,c.id)<(${new Date(before.at)}::timestamptz,${before.id}::uuid)` : Prisma.empty}
      ORDER BY c.ended_at DESC,c.id DESC LIMIT 21`);
    const page = rows.slice(0, 20), last = page.at(-1);
    return {
      items: page.map(row => ({
        id: row.id, caller: { name: row.nickname ?? 'Dilki', photo_url: null },
        started_at: row.created_at.toISOString(), connected_at: row.connected_at?.toISOString() ?? null,
        ended_at: row.ended_at.toISOString(), kind: row.mode.toUpperCase(), status: row.status,
        end_reason: row.end_reason, duration_seconds: row.duration_seconds,
        earnings_available: row.earnings_paise!==null, earned: row.earnings_paise===null?null:exact(row.earnings_paise),
        earnings_currency:row.earnings_paise===null?null:'INR',earnings_paise:row.earnings_paise===null?null:exact(row.earnings_paise),
        gross: null, commission_percent: null, commission: null, net: null,
      })),
      next_cursor: rows.length > 20 && last ? Buffer.from(JSON.stringify({
        scope, at: last.ended_at.toISOString(), id: last.id,
      })).toString('base64url') : null,
    };
  }
  async stats(user: UserRecord) {
    this.authorize(user);
    const [today] = await this.db.$queryRaw<{
      calls_completed: number; missed_calls: number; talk_seconds: number;
    }[]>`WITH day AS (SELECT
      date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata' AS start),
      bounds AS (SELECT start,start+interval '1 day' AS finish FROM day)
      SELECT count(*) FILTER (WHERE c.ended_at>=b.start AND c.ended_at<b.finish
          AND c.connected_at IS NOT NULL AND c.end_reason='HUNG_UP')::int AS calls_completed,
        count(*) FILTER (WHERE c.ended_at>=b.start AND c.ended_at<b.finish
          AND c.end_reason IN ('NO_ANSWER','DECLINED'))::int AS missed_calls,
        COALESCE(floor(sum(CASE WHEN c.connected_at IS NULL THEN 0 ELSE GREATEST(0,
          extract(epoch FROM LEAST(c.ended_at,b.finish)-GREATEST(c.connected_at,b.start))) END)),0)::int AS talk_seconds
      FROM bounds b LEFT JOIN call_sessions c ON c.host_id=${user.id}::uuid AND c.state='ENDED'
        AND c.ended_at>=b.start AND COALESCE(c.connected_at,c.ended_at)<b.finish`;
    let earnings:number|null=null;
    if(this.wallet.admits(user.id)){
      const [row]=await this.db.$queryRaw<{amount:bigint}[]>`SELECT COALESCE(sum(l.amount),0)::bigint AS amount FROM ledger_lines l JOIN ledger_journals j ON j.id=l.journal_id JOIN ledger_accounts a ON a.id=l.account_id WHERE a.owner_id=${user.id}::uuid AND a.realm='TEST' AND a.kind='EARNINGS' AND a.unit='INR_PAISE' AND j.source NOT IN('WITHDRAWAL','WITHDRAWAL_REVERSAL') AND j.created_at>=date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'`;
      earnings=exact(row!.amount);
    }
    return { available: false, activity_available: true, earnings_available: earnings!==null,
      reporting_timezone: 'Asia/Kolkata', today: { diamonds: 0,...(earnings===null?{}:{earnings_paise:earnings}), ...today! } };
  }
}
