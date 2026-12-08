import { Inject, Injectable } from "@nestjs/common";
import { isUUID } from "class-validator";
import { ValkeyClient } from "../../../platform/cache/valkey.client.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UserRecord } from "../../auth/application/ports.js";
import {
  WalletService,
  exact,
} from "../../wallet/application/wallet.service.js";
import {
  leaderboardPeriods,
  type LeaderboardPeriod,
} from "../api/dto/get-host-leaderboard.request.js";

const minute = 60_000,
  day = 86_400_000,
  ist = 330 * minute,
  ttl = 300;
export function leaderboardBounds(period: LeaderboardPeriod, at: Date) {
  if (!leaderboardPeriods.includes(period) || !Number.isFinite(at.getTime()))
    throw new ApiError("VALIDATION_FAILED", 422);
  const local = new Date(at.getTime() + ist),
    y = local.getUTCFullYear(),
    m = local.getUTCMonth(),
    d = local.getUTCDate();
  let start = Date.UTC(y, m, d),
    end: number;
  if (period === "WEEKLY") {
    start -= ((local.getUTCDay() + 6) % 7) * day;
    end = start + 7 * day;
  } else if (period === "MONTHLY") {
    start = Date.UTC(y, m, 1);
    end = Date.UTC(y, m + 1, 1);
  } else end = start + day;
  return { from: new Date(start - ist), to: new Date(end - ist) };
}
type Score = { host_id: string; earnings_paise: number };
type Snapshot = { as_of: string; entries: Score[] };
type Host = {
  id: string;
  name: string;
  leaderboard_visible: boolean;
  photo_version: string | null;
};
@Injectable()
export class GetHostLeaderboardUseCase {
  constructor(
    @Inject(WalletService) private readonly wallet: WalletService,
    @Inject(ValkeyClient) private readonly cache: ValkeyClient,
  ) {}

  private assertHost(user: UserRecord) {
    assertPostOnboardingAccess(user);
    if (user.role !== "HOST" || user.status !== "ACTIVE")
      throw new ApiError("LEADERBOARD_UNAVAILABLE", 403);
  }
  private async hosts(viewer: string) {
    // Reuse discovery's verified activation and current legal-consent rules, including offline hosts.
    const rows = await this.wallet.db.mediaViewer(
      viewer,
      (tx) => tx.$queryRaw<
        Host[]
      >`SELECT u.id,u.nickname AS name,h.leaderboard_visible,
      COALESCE(u.avatar_asset_id::text,u.avatar_preset_id) AS photo_version
      FROM discovery_hosts u JOIN host_profiles h ON h.user_id=u.id
      WHERE u.nickname IS NOT NULL AND length(trim(u.nickname))>0`,
    );
    return rows.filter((row) => this.wallet.admits(row.id));
  }
  async execute(
    user: UserRecord,
    period: LeaderboardPeriod = "DAILY",
    at?: Date,
  ) {
    this.assertHost(user);
    const now =
      at ??
      (
        await this.wallet.db.$queryRaw<
          { now: Date }[]
        >`SELECT statement_timestamp() AS now`
      )[0]!.now;
    const bounds = leaderboardBounds(period, now);
    if (!this.wallet.admits(user.id)) {
      const [eligible] = await this.wallet.db.mediaViewer(
        user.id,
        (tx) => tx.$queryRaw<{ id: string }[]>`
        SELECT id FROM discovery_hosts WHERE id=${user.id}::uuid`,
      );
      if (!eligible) throw new ApiError("LEADERBOARD_UNAVAILABLE", 403);
      return {
        available: false,
        period,
        reporting_timezone: "Asia/Kolkata" as const,
        currency: "INR" as const,
        from: bounds.from.toISOString(),
        to: bounds.to.toISOString(),
        as_of: now.toISOString(),
        refresh_after_seconds: ttl,
        entries: [],
        me: {
          host_id: user.id,
          rank: null,
          earnings_paise: 0,
          to_next_paise: null,
          visible: false,
        },
      };
    }
    const snapshot = await this.scores(period, now);
    // Identity, activation and visibility are never cached: opt-outs and suspensions apply immediately.
    const hosts = await this.hosts(user.id),
      own = hosts.find((h) => h.id === user.id);
    if (!own) throw new ApiError("LEADERBOARD_UNAVAILABLE", 403);
    const visible = new Map(
      hosts.filter((h) => h.leaderboard_visible).map((h) => [h.id, h]),
    );
    const entries = snapshot.entries
      .filter((s) => visible.has(s.host_id))
      .sort(
        (a, b) =>
          b.earnings_paise - a.earnings_paise ||
          a.host_id.localeCompare(b.host_id),
      );
    let previous = -1,
      rank = 0;
    const ranked = entries.map((entry, i) => {
      if (entry.earnings_paise !== previous) {
        rank = i + 1;
        previous = entry.earnings_paise;
      }
      return { ...entry, rank };
    });
    const score =
      snapshot.entries.find((s) => s.host_id === user.id)?.earnings_paise ?? 0;
    const me = own.leaderboard_visible
      ? ranked.find((s) => s.host_id === user.id)
      : undefined;
    const next = me
      ? ranked.filter((s) => s.earnings_paise > score).at(-1)
      : undefined;
    return {
      available: true,
      period,
      reporting_timezone: "Asia/Kolkata" as const,
      currency: "INR" as const,
      from: bounds.from.toISOString(),
      to: bounds.to.toISOString(),
      as_of: snapshot.as_of,
      refresh_after_seconds: Math.max(
        0,
        Math.ceil(ttl - (now.getTime() - Date.parse(snapshot.as_of)) / 1000),
      ),
      entries: ranked.slice(0, 100).map((row) => ({
        ...row,
        name: visible.get(row.host_id)!.name,
        photo_url: visible.get(row.host_id)!.photo_version
          ? `/hosts/${row.host_id}/photo?v=${encodeURIComponent(visible.get(row.host_id)!.photo_version!)}`
          : null,
      })),
      me: {
        host_id: user.id,
        rank: me?.rank ?? null,
        earnings_paise: score,
        to_next_paise: next ? next.earnings_paise - score + 1 : null,
        visible: own.leaderboard_visible,
      },
    };
  }
  async setVisibility(user: UserRecord, visible: boolean) {
    this.assertHost(user);
    if (!this.wallet.admits(user.id))
      throw new ApiError("LEADERBOARD_UNAVAILABLE", 403);
    if (typeof visible !== "boolean")
      throw new ApiError("VALIDATION_FAILED", 422);
    if (!(await this.hosts(user.id)).some((h) => h.id === user.id))
      throw new ApiError("LEADERBOARD_UNAVAILABLE", 403);
    await this.wallet.db
      .$executeRaw`UPDATE host_profiles SET leaderboard_visible=${visible} WHERE user_id=${user.id}::uuid`;
    return { visible };
  }
  private async scores(
    period: LeaderboardPeriod,
    now: Date,
  ): Promise<Snapshot> {
    const { from, to } = leaderboardBounds(period, now);
    const key = `leaderboard:v1:TEST:${period}:${from.toISOString()}`;
    try {
      await this.cache.connect();
      const raw = await this.cache.redis.get(key);
      if (raw) {
        const value = JSON.parse(raw) as Snapshot,
          stamp = Date.parse(value.as_of);
        if (
          stamp <= now.getTime() &&
          stamp >= from.getTime() &&
          stamp + ttl * 1000 > now.getTime() &&
          Array.isArray(value.entries) &&
          value.entries.every(
            (e) =>
              isUUID(e.host_id) &&
              Number.isSafeInteger(e.earnings_paise) &&
              e.earnings_paise > 0,
          )
        )
          return value;
      }
    } catch {
      /* A cache outage must not replace real earnings with empty or invented data. */
    }
    // Posted service amounts and explicitly labelled local/test demo credits only.
    // Withdrawals, ordinary adjustments, recharges and active-call credits are excluded.
    const rows = await this.wallet.db.$queryRaw<
      { host_id: string; amount: bigint }[]
    >`SELECT a.owner_id AS host_id,sum(l.amount)::bigint AS amount
      FROM ledger_accounts a JOIN ledger_lines l ON l.account_id=a.id JOIN ledger_journals j ON j.id=l.journal_id
      WHERE a.realm='TEST' AND j.realm='TEST' AND a.kind='EARNINGS' AND a.unit='INR_PAISE' AND j.unit='INR_PAISE'
        AND j.created_at>=${from} AND j.created_at<${to} AND j.created_at<=${now}
        AND (j.source='CHAT' OR (j.source='LOCAL_DEMO' AND ${this.wallet.enabled}
          AND j.operation_key NOT LIKE '%:reversal' AND NOT EXISTS(
            SELECT 1 FROM ledger_journals r WHERE r.operation_key=j.operation_key||':reversal'
              AND r.realm='TEST' AND r.source='LOCAL_DEMO'
          )) OR (j.source='CALL' AND EXISTS(
          SELECT 1 FROM call_billing_states b WHERE b.call_id::text=j.source_id AND b.settled_at IS NOT NULL AND b.settled_at<=${now}
        )))
      GROUP BY a.owner_id HAVING sum(l.amount)>0`;
    const value = {
      as_of: now.toISOString(),
      entries: rows.map((r) => ({
        host_id: r.host_id,
        earnings_paise: exact(r.amount),
      })),
    };
    try {
      await this.cache.connect();
      await this.cache.redis.set(key, JSON.stringify(value), "EX", ttl);
    } catch {
      /* Read-through fallback remains available. */
    }
    return value;
  }
}
