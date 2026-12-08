import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { createHash } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { preferredLanguage } from "../../../platform/http/accept-language.js";
import {
  profileLanguages,
  profileLocales,
  profileStates,
  type ProfileLocale,
} from "../../users/domain/profile-options.catalogue.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import type {
  HostFiltersResponse,
  HostProfileResponse,
} from "../api/dto/host-profile.response.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/application/ports.js";
import { CallsService } from "../../calls/index.js";
import { ChatConfig } from "../../chat/domain/chat-config.js";
import {WalletService,exact} from '../../wallet/application/wallet.service.js';
import type { ListHostsRequest } from "../api/dto/list-hosts.request.js";
import type {
  GetHomeResponse,
  GetHostsPresenceResponse,
  ListHostsResponse,
} from "../api/dto/list-hosts.response.js";

interface DiscoveryHost {
  id: string;
  rating: number|null;
  review_count: bigint;
  favorite: boolean;
  public_id: string;
  nickname: string;
  age: number | null;
  state: string | null;
  languages: string[];
  activated_at: Date;
  went_online_at: Date | null;
  sort_time: Date;
  discovery_rank?: number;
  online: boolean;
  busy: boolean;
  voice_enabled: boolean;
  video_enabled: boolean;
  avatar_preset_id: string | null;
  photo_asset_id: string | null;
}
const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const pageSize = 20;

@Injectable()
export class ListHostsUseCase {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(CallsService) private readonly calls: CallsService,
    @Inject(ChatConfig) private readonly chat: ChatConfig,
    @Inject(WalletService) readonly wallet:WalletService,
  ) {}

  locale(language?: string) {
    return preferredLanguage(language, profileLocales, "en");
  }
  private names(codes: string[], locale: ProfileLocale) {
    return codes.map(
      (code) =>
        profileLanguages.find((item) => item.code === code)?.names[locale] ??
        code,
    );
  }
  private photo(host: DiscoveryHost) {
    const version = host.photo_asset_id ?? host.avatar_preset_id;
    return version
      ? `${this.storage.config.apiBase}/hosts/${host.id}/photo?v=${encodeURIComponent(version)}`
      : null;
  }
  /** A block in either direction hides the pair from each other. */
  private unblocked(viewer: string) {
    return Prisma.sql`NOT EXISTS (SELECT 1 FROM user_blocks b
      WHERE (b.blocker_id=${viewer}::uuid AND b.blocked_id=h.id) OR (b.blocker_id=h.id AND b.blocked_id=${viewer}::uuid))`;
  }
  private rowsQuery(
    viewer: string,
    where: Prisma.Sql,
    limit: number,
    order: Prisma.Sql,
  ) {
    return Prisma.sql`
      SELECT h.id,h.public_id,h.nickname,h.age,h.state,h.languages,h.activated_at,
        p.went_online_at,COALESCE(p.went_online_at,p.activated_at) AS sort_time,
        h.online,h.voice_enabled,h.video_enabled,
        EXISTS(SELECT 1 FROM call_participants p WHERE p.user_id=h.id) AS busy,
        h.avatar_preset_id,a.id AS photo_asset_id,
        (SELECT avg(r.stars)::float8 FROM call_ratings r WHERE r.host_id=h.id) AS rating,
        (SELECT count(*) FROM call_ratings r WHERE r.host_id=h.id) AS review_count,
        EXISTS(SELECT 1 FROM host_favorites f WHERE f.account_id=${viewer}::uuid AND f.host_id=h.id) AS favorite
        FROM host_profiles p
      -- Keep the ordered profile scan outside the volatile eligibility/presence view.
      JOIN LATERAL (SELECT * FROM discovery_hosts h WHERE h.id=p.user_id OFFSET 0) h ON true
      LEFT JOIN media_assets a ON a.id=h.avatar_asset_id AND a.user_id=h.id
        AND a.purpose='AVATAR' AND a.status='APPROVED' AND a.object_key IS NOT NULL
      WHERE p.activated_at IS NOT NULL AND ${where} AND ${this.unblocked(viewer)}
      ORDER BY ${order} LIMIT ${limit}`;
  }
  private rows(viewer: string, where: Prisma.Sql, limit = pageSize + 1) {
    return this.db.mediaViewer(viewer, (tx) =>
      tx.$queryRaw<DiscoveryHost[]>(
        this.rowsQuery(
          viewer,
          where,
          limit,
          Prisma.sql`p.activated_at DESC,p.user_id DESC`,
        ),
      ),
    );
  }
  async home(user: UserRecord): Promise<GetHomeResponse> {
    assertPostOnboardingAccess(user);
    const b=await this.wallet.balance(user.id);
    return {
      balance: Math.floor(b.balance_subunits/b.subunits_per_diamond),
      balance_subunits:b.balance_subunits,subunits_per_diamond:b.subunits_per_diamond,
      me: {
        nickname: user.nickname ?? "",
        avatar_url: user.avatar_url,
      },
      banners: user.role === "USER" && this.wallet.admits(user.id) ? await this.wallet.promotions.banners(user.id) : [],
      categories: ["POPULAR", "NEW", "VIDEO", "AUDIO"],
      host_verification_pending:
        user.role === "USER" &&
        user.intended_role === "HOST" &&
        user.onboarding_step === "HOST_VERIFICATION",
    };
  }

  async hosts(
    user: UserRecord,
    query: ListHostsRequest,
    language?: string,
  ): Promise<ListHostsResponse> {
    assertPostOnboardingAccess(user);
    const languages = [...new Set(query.languages?.split(",") ?? [])].sort();
    if (query.recent_since && query.cursor)
      throw new ApiError("VALIDATION_FAILED", 422);
    if (
      languages.some(
        (code) => !profileLanguages.some((item) => item.code === code),
      )
    )
      throw new ApiError("HOST_LANGUAGES_INVALID", 422);
    if (query.category === "NEARBY")
      throw new ApiError("VALIDATION_FAILED", 422);
    const category = query.category ?? "POPULAR";
    const filterKey = createHash("sha256")
      .update(JSON.stringify([category, query.mode ?? null, languages]))
      .digest("hex")
      .slice(0, 16);
    let cursor: { time: Date; id: string; rank: number | null } | undefined;
    if (query.cursor) {
      try {
        if (!/^[A-Za-z0-9_-]+$/.test(query.cursor)) throw new Error();
        const decoded: unknown = JSON.parse(
          Buffer.from(query.cursor, "base64url").toString("utf8"),
        );
        if (!Array.isArray(decoded) || ![3, 4].includes(decoded.length))
          throw new Error();
        const legacy = decoded.length === 3;
        const [rank, time, id, key] = legacy ? [null, ...decoded] : decoded;
        if (
          (!legacy && ![0, 1, 2].includes(rank)) ||
          typeof time !== "string" ||
          typeof id !== "string" ||
          !uuidPattern.test(id) ||
          key !== filterKey ||
          new Date(time).toISOString() !== time
        )
          throw new Error();
        cursor = { time: new Date(time), id, rank };
      } catch {
        throw new ApiError("HOST_CURSOR_INVALID", 422);
      }
    }
    const where = Prisma.sql`${languages.length ? Prisma.sql`p.languages && ARRAY[${Prisma.join(languages)}]::text[]` : Prisma.sql`true`}
      AND ${category === "VIDEO" || query.mode === "VIDEO" ? Prisma.sql`p.video_enabled` : Prisma.sql`true`}
      AND ${category === "AUDIO" || query.mode === "VOICE" ? Prisma.sql`p.voice_enabled` : Prisma.sql`true`}`;
    const legacy = cursor?.rank === null;
    let observedAt: Date | undefined;
    const recentSince = query.recent_since
      ? new Date(query.recent_since)
      : null;
    const rows = recentSince
      ? await this.db.mediaViewer(user.id, (tx) =>
          tx.$queryRaw<DiscoveryHost[]>(
            this.rowsQuery(
              user.id,
              Prisma.sql`${where}
            AND COALESCE(p.went_online_at,p.activated_at)>${recentSince}
            AND p.went_online_at>${recentSince}
            AND GREATEST(p.online_until,p.background_until)>statement_timestamp()
            AND h.online AND NOT EXISTS(SELECT 1 FROM call_participants c WHERE c.user_id=p.user_id)`,
              5,
              Prisma.sql`COALESCE(p.went_online_at,p.activated_at) DESC,p.user_id DESC`,
            ),
          ),
        )
      : legacy
        ? await this.rows(
            user.id,
            Prisma.sql`${where} AND (p.activated_at,p.user_id)<(${cursor!.time},${cursor!.id}::uuid)`,
          )
        : await this.db.mediaViewer(user.id, async (tx) => {
            if (!cursor) {
              const [stamp] = await tx.$queryRaw<
                { now: Date }[]
              >`SELECT clock_timestamp() AS now`;
              observedAt = stamp!.now;
            }
            const found: DiscoveryHost[] = [];
            // Only fill lower-priority groups when the higher group cannot fill this page.
            for (
              let rank = cursor?.rank ?? 2;
              rank >= 0 && found.length <= pageSize;
              rank--
            ) {
              const busy = Prisma.sql`EXISTS(SELECT 1 FROM call_participants c WHERE c.user_id=p.user_id)`;
              const group =
                rank === 2
                  ? Prisma.sql`GREATEST(p.online_until,p.background_until)>statement_timestamp() AND h.online AND NOT ${busy}`
                  : rank === 1
                    ? busy
                    : Prisma.sql`NOT h.online AND NOT ${busy}`;
              const time =
                rank === 0
                  ? Prisma.sql`p.activated_at`
                  : Prisma.sql`COALESCE(p.went_online_at,p.activated_at)`;
              const after =
                cursor?.rank === rank
                  ? Prisma.sql`(${time},p.user_id)<(${cursor.time},${cursor.id}::uuid)`
                  : Prisma.sql`true`;
              const batch = await tx.$queryRaw<DiscoveryHost[]>(
                this.rowsQuery(
                  user.id,
                  Prisma.sql`${where} AND ${group} AND ${after}`,
                  pageSize + 1 - found.length,
                  Prisma.sql`${time} DESC,p.user_id DESC`,
                ),
              );
              found.push(
                ...batch.map((host) => ({ ...host, discovery_rank: rank })),
              );
            }
            return found;
          });
    const page = rows.slice(0, pageSize);
    const locale = this.locale(language),
      last = page.at(-1);
    const paid=this.wallet.admits(user.id),prices=paid?await this.wallet.pricingForService(user.id,"voice"):null,videoPrices=paid?await this.wallet.pricingForService(user.id,"video"):null;
    return {
      ...(observedAt ? { observed_at: observedAt.toISOString() } : {}),
      ...(query.cursor ? {} : { featured: [] }),
      items: page.map((host) => ({
        id: host.id,
        name: host.nickname,
        photo_url: this.photo(host),
        avatar_preset_id: host.photo_asset_id ? null : host.avatar_preset_id,
        presence: host.busy ? "BUSY" : host.online ? "ONLINE" : "OFFLINE",
        went_online_at: host.went_online_at?.toISOString() ?? null,
        country: "IN",
        state:
          profileStates.find((item) => item.code === host.state)?.names[
            locale
          ] ?? host.state,
        age: host.age,
        languages: this.names(host.languages, locale),
        rating: host.rating,
        follower_count: null,
        followers: null,
        voice_rate: prices&&this.wallet.admits(host.id)&&host.voice_enabled?exact(prices.voice_subunits_per_minute/prices.subunits_per_diamond):null,
        video_rate: prices&&this.wallet.admits(host.id)&&host.video_enabled?exact(videoPrices!.video_subunits_per_minute/videoPrices!.subunits_per_diamond):null,
        chat_enabled:
          user.role === "USER" &&
          this.chat.samePool(user.id, host.id),
        non_billable_video:
          !paid &&
          user.role === "USER" &&
          host.video_enabled &&
          this.calls.pairEnabled(user.id, host.id),
        non_billable_voice:
          !paid &&
          user.role === "USER" &&
          host.voice_enabled &&
          this.calls.pairEnabled(user.id, host.id),
      })),
      next_cursor:
        rows.length > pageSize && last
          ? Buffer.from(
              JSON.stringify(
                legacy
                  ? [last.activated_at.toISOString(), last.id, filterKey]
                  : [
                      last.discovery_rank,
                      (last.discovery_rank === 0
                        ? last.activated_at
                        : last.sort_time
                      ).toISOString(),
                      last.id,
                      filterKey,
                    ],
              ),
            ).toString("base64url")
          : null,
    };
  }

  async presence(
    user: UserRecord,
    ids?: string,
  ): Promise<GetHostsPresenceResponse> {
    assertPostOnboardingAccess(user);
    const requested = [
      ...new Set(
        (ids?.trim() ? ids.split(",") : []).map((id) =>
          id.trim().toLowerCase(),
        ),
      ),
    ];
    if (requested.length > 50 || requested.some((id) => !uuidPattern.test(id)))
      throw new ApiError("VALIDATION_FAILED", 422);
    if (!requested.length) return { presence: {}, went_online_at: {} };
    const rows = await this.db.$queryRaw<
      {
        id: string;
        online: boolean;
        busy: boolean;
        went_online_at: Date | null;
      }[]
    >`
      SELECT h.id,h.online,p.went_online_at,EXISTS(SELECT 1 FROM call_participants c WHERE c.user_id=h.id) AS busy
      FROM discovery_hosts h JOIN host_profiles p ON p.user_id=h.id WHERE h.id IN (${Prisma.join(requested.map((id) => Prisma.sql`${id}::uuid`))})
      AND ${this.unblocked(user.id)}`;
    const online = new Map(
      rows.map((row) => [
        row.id,
        row.busy ? "BUSY" : row.online ? "ONLINE" : "OFFLINE",
      ]),
    );
    const onlineTimes = new Map(
      rows.map((row) => [row.id, row.went_online_at?.toISOString() ?? null]),
    );
    return {
      presence: Object.fromEntries(
        requested.map((id) => [id, online.get(id) ?? "OFFLINE"]),
      ),
      went_online_at: Object.fromEntries(
        requested.map((id) => [id, onlineTimes.get(id) ?? null]),
      ),
    };
  }

  filters(user: UserRecord, language?: string): HostFiltersResponse {
    assertPostOnboardingAccess(user);
    const locale = this.locale(language);
    return {
      recent_searches: [],
      age_groups: null,
      languages: profileLanguages.map((item) => ({
        code: item.code,
        label: item.names[locale],
      })),
    };
  }

  async profile(
    user: UserRecord,
    id: string,
    language?: string,
  ): Promise<HostProfileResponse> {
    assertPostOnboardingAccess(user);
    const [host] = await this.rows(
      user.id,
      Prisma.sql`p.user_id=${id}::uuid`,
      1,
    );
    if (!host) throw new ApiError("HOST_NOT_FOUND", 404);
    const locale = this.locale(language),
      photo = this.photo(host);
    const paid=this.wallet.admits(user.id),prices=paid?await this.wallet.pricingForService(user.id,"voice"):null,videoPrices=paid?await this.wallet.pricingForService(user.id,"video"):null,balance=await this.wallet.balance(user.id);
    return {
      id: host.id,
      public_id: host.public_id,
      name: host.nickname,
      status: host.busy ? "BUSY" : host.online ? "ONLINE" : "OFFLINE",
      age: host.age,
      country: { code: "IN", name: "India" },
      state:
        profileStates.find((item) => item.code === host.state)?.names[locale] ??
        host.state,
      languages: this.names(host.languages, locale),
      photos: photo ? [photo] : [],
      intro_url: null,
      bio: "",
      rating: host.rating,
      review_count: Number(host.review_count),
      talk_hours: null,
      followers: null,
      voice_rate: prices&&this.wallet.admits(host.id)&&host.voice_enabled?exact(prices.voice_subunits_per_minute/prices.subunits_per_diamond):null,
      video_rate: prices&&this.wallet.admits(host.id)&&host.video_enabled?exact(videoPrices!.video_subunits_per_minute/videoPrices!.subunits_per_diamond):null,
      paid_calls:paid&&this.wallet.admits(host.id),
      chat_enabled:
        user.role === "USER" &&
        this.chat.samePool(user.id, host.id),
      favorite: host.favorite,
      favorite_enabled: user.id !== host.id,
      viewer_balance: Math.floor(balance.balance_subunits/balance.subunits_per_diamond),
      non_billable_video:
        !paid &&
        user.role === "USER" &&
        host.video_enabled &&
        this.calls.pairEnabled(user.id, host.id),
      non_billable_voice:
        !paid &&
        user.role === "USER" &&
        host.voice_enabled &&
        this.calls.pairEnabled(user.id, host.id),
    };
  }

  async image(user: UserRecord, id: string) {
    const [host] = await this.db.mediaViewer(
      user.id,
      (tx) => tx.$queryRaw<
        { object_key: string | null; avatar_preset_id: string | null }[]
      >`SELECT a.object_key,h.avatar_preset_id FROM discovery_hosts h
      LEFT JOIN media_assets a ON a.id=h.avatar_asset_id AND a.user_id=h.id
        AND a.purpose='AVATAR' AND a.status='APPROVED' AND a.object_key IS NOT NULL
      WHERE h.id=${id}::uuid AND ${this.unblocked(user.id)}`,
    );
    if (host?.object_key) return this.storage.read(host.object_key);
    if (host?.avatar_preset_id)
      return this.storage.read(`presets/${host.avatar_preset_id}.webp`, true);
    throw new ApiError("HOST_NOT_FOUND", 404);
  }
}
