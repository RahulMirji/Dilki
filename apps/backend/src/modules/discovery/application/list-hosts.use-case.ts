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
import type { ListHostsRequest } from "../api/dto/list-hosts.request.js";
import type {
  GetHomeResponse,
  GetHostsPresenceResponse,
  ListHostsResponse,
} from "../api/dto/list-hosts.response.js";

interface DiscoveryHost {
  id: string;
  public_id: string;
  nickname: string;
  age: number | null;
  state: string | null;
  languages: string[];
  activated_at: Date;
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
  private async rows(viewer: string, where: Prisma.Sql, limit = pageSize + 1) {
    return this.db.mediaViewer(
      viewer,
      (tx) => tx.$queryRaw<DiscoveryHost[]>`
      SELECT h.id,h.public_id,h.nickname,h.age,h.state,h.languages,h.activated_at,
        h.online,h.voice_enabled,h.video_enabled,EXISTS(SELECT 1 FROM call_participants p WHERE p.user_id=h.id) AS busy,
        h.avatar_preset_id,a.id AS photo_asset_id FROM discovery_hosts h
      LEFT JOIN media_assets a ON a.id=h.avatar_asset_id AND a.user_id=h.id
        AND a.purpose='AVATAR' AND a.status='APPROVED' AND a.object_key IS NOT NULL
      WHERE ${where} AND ${this.unblocked(viewer)} ORDER BY h.activated_at DESC,h.id DESC LIMIT ${limit}`,
    );
  }
  home(user: UserRecord): GetHomeResponse {
    assertPostOnboardingAccess(user);
    return {
      balance: 0,
      me: {
        nickname: user.nickname ?? "",
        avatar_url: user.avatar_url,
      },
      banners: [],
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
    let after = Prisma.sql`true`;
    if (query.cursor) {
      try {
        if (!/^[A-Za-z0-9_-]+$/.test(query.cursor)) throw new Error();
        const decoded: unknown = JSON.parse(
          Buffer.from(query.cursor, "base64url").toString("utf8"),
        );
        if (!Array.isArray(decoded) || decoded.length !== 3) throw new Error();
        const [time, id, key] = decoded;
        if (
          typeof time !== "string" ||
          typeof id !== "string" ||
          !uuidPattern.test(id) ||
          key !== filterKey ||
          new Date(time).toISOString() !== time
        )
          throw new Error();
        after = Prisma.sql`(h.activated_at,h.id)<(${new Date(time)},${id}::uuid)`;
      } catch {
        throw new ApiError("HOST_CURSOR_INVALID", 422);
      }
    }
    const where = Prisma.sql`${after}
      AND ${languages.length ? Prisma.sql`h.languages && ARRAY[${Prisma.join(languages)}]::text[]` : Prisma.sql`true`}
      AND ${category === "VIDEO" || query.mode === "VIDEO" ? Prisma.sql`h.video_enabled` : Prisma.sql`true`}
      AND ${category === "AUDIO" || query.mode === "VOICE" ? Prisma.sql`h.voice_enabled` : Prisma.sql`true`}`;
    const rows = await this.rows(user.id, where),
      page = rows.slice(0, pageSize);
    const locale = this.locale(language),
      last = page.at(-1);
    return {
      ...(query.cursor ? {} : { featured: [] }),
      items: page.map((host) => ({
        id: host.id,
        name: host.nickname,
        photo_url: this.photo(host),
        presence: host.busy ? "BUSY" : host.online ? "ONLINE" : "OFFLINE",
        country: "IN",
        state:
          profileStates.find((item) => item.code === host.state)?.names[
            locale
          ] ?? host.state,
        age: host.age,
        languages: this.names(host.languages, locale),
        rating: null,
        follower_count: null,
        followers: null,
        voice_rate: null,
        video_rate: null,
        chat_enabled: false,
        non_billable_video:
          user.role === "USER" &&
          host.video_enabled &&
          this.calls.enabled(user.id) &&
          this.calls.enabled(host.id),
        non_billable_voice:
          user.role === "USER" &&
          host.voice_enabled &&
          this.calls.enabled(user.id) &&
          this.calls.enabled(host.id),
      })),
      next_cursor:
        rows.length > pageSize && last
          ? Buffer.from(
              JSON.stringify([
                last.activated_at.toISOString(),
                last.id,
                filterKey,
              ]),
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
    if (!requested.length) return { presence: {} };
    const rows = await this.db.$queryRaw<
      { id: string; online: boolean; busy: boolean }[]
    >`
      SELECT id,online,EXISTS(SELECT 1 FROM call_participants p WHERE p.user_id=h.id) AS busy
      FROM discovery_hosts h WHERE id IN (${Prisma.join(requested.map((id) => Prisma.sql`${id}::uuid`))})
      AND ${this.unblocked(user.id)}`;
    const online = new Map(
      rows.map((row) => [
        row.id,
        row.busy ? "BUSY" : row.online ? "ONLINE" : "OFFLINE",
      ]),
    );
    return {
      presence: Object.fromEntries(
        requested.map((id) => [id, online.get(id) ?? "OFFLINE"]),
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
    const [host] = await this.rows(user.id, Prisma.sql`h.id=${id}::uuid`, 1);
    if (!host) throw new ApiError("HOST_NOT_FOUND", 404);
    const locale = this.locale(language),
      photo = this.photo(host);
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
      rating: null,
      review_count: null,
      talk_hours: null,
      followers: null,
      voice_rate: null,
      video_rate: null,
      chat_enabled: false,
      favorite: false,
      favorite_enabled: false,
      viewer_balance: 0,
      non_billable_video:
        user.role === "USER" &&
        host.video_enabled &&
        this.calls.enabled(user.id) &&
        this.calls.enabled(host.id),
      non_billable_voice:
        user.role === "USER" &&
        host.voice_enabled &&
        this.calls.enabled(user.id) &&
        this.calls.enabled(host.id),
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
