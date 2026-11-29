import { Inject, Injectable } from "@nestjs/common";
import { v7 as uuid } from "uuid";
import {
  Database,
  bindMediaOwner,
} from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type {
  ClientContext,
  SessionRecord,
  UserRecord,
} from "../../auth/application/ports.js";
import { sessionView } from "../../auth/application/get-session.use-case.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";
import { OtpPolicy } from "../../auth/domain/otp-policy.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import { avatarPresets } from "../../uploads/domain/avatar-policy.js";
import { validateNickname } from "../domain/nickname-policy.js";
import { validateProfile } from "../domain/profile-policy.js";
import { validateProfileUpdate } from "../domain/profile-update-policy.js";
import type { UpdateMyProfileRequest } from "../api/dto/update-my-profile.request.js";
import type { CreateProfileRequest } from "../api/dto/create-profile.request.js";
import type { SavePermissionsRequest } from "../api/dto/save-permissions.request.js";
import type { MyAccount } from "./ports.js";
import { Prisma } from "@prisma/client";

type ProfileAccount = MyAccount & {
  intended_role: string | null;
  profile_completed_at: Date | null;
};
@Injectable()
export class ProfileSetupService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}

  checkNickname(nickname: string) {
    validateNickname(nickname);
  }

  private async locked(
    tx: Prisma.TransactionClient,
    userId: string,
    sessionId: string,
    ctx: ClientContext,
  ) {
    await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
    const [user] = await tx.$queryRaw<
      ProfileAccount[]
    >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
    const [session] = await tx.$queryRaw<
      SessionRecord[]
    >`SELECT * FROM sessions WHERE id=${sessionId}::uuid AND user_id=${userId}::uuid
      AND device_id=${ctx.deviceId}::uuid AND revoked_at IS NULL AND expires_at>now() FOR UPDATE`;
    if (!user || !session) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (user.status !== "ACTIVE")
      throw new ApiError("ACCOUNT_RESTRICTED", 403, { status: user.status });
    const current = await withCurrentLegalConsent(tx, user);
    if (current.legal_acceptance_required)
      throw new ApiError("LEGAL_ACCEPTANCE_REQUIRED", 403);
    return current;
  }
  async setRole(
    userId: string,
    sessionId: string,
    role: "USER" | "HOST",
    ctx: ClientContext,
  ) {
    const saved = await this.db.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      const user = await this.locked(tx, userId, sessionId, ctx);
      if (user.intended_role === role && user.onboarding_step !== "ROLE")
        return user;
      if (
        user.gender !== "FEMALE" ||
        !["ROLE", "PROFILE"].includes(user.onboarding_step) ||
        user.profile_completed_at
      )
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      const [result] = await tx.$queryRaw<
        UserRecord[]
      >`UPDATE users SET intended_role=${role},onboarding_step='PROFILE' WHERE id=${userId}::uuid RETURNING *`;
      await this.audit(tx, "ROLE_INTENT_SET", userId, ctx);
      return result;
    });
    return {
      session: sessionView(await withCurrentLegalConsent(this.db, saved)),
    };
  }
  async save(
    userId: string,
    sessionId: string,
    body: CreateProfileRequest,
    ctx: ClientContext,
  ) {
    const profile = validateProfile(body);
    const saved = await this.db.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      const user = await this.locked(tx, userId, sessionId, ctx);
      // Profile creation is idempotent. Later edits belong to PATCH /users/me.
      if (user.profile_completed_at) return user;
      if (user.onboarding_step !== "PROFILE" || !user.gender)
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      if (
        profile.avatar_preset_id &&
        !avatarPresets.some(
          (preset) =>
            preset.id === profile.avatar_preset_id &&
            preset.gender === user.gender,
        )
      )
        throw new ApiError("PROFILE_AVATAR_INVALID", 422);
      if (profile.age < 18) {
        const block = this.policy.hashUnderageBlock(user.phone_hash);
        await tx.$executeRaw`INSERT INTO underage_blocks(block_hash,expires_at)
          VALUES(${block},now()+interval '12 months')
          ON CONFLICT (block_hash) DO UPDATE SET expires_at=EXCLUDED.expires_at`;
        const [blocked] = await tx.$queryRaw<
          UserRecord[]
        >`UPDATE users SET status='UNDERAGE_BLOCKED' WHERE id=${userId}::uuid RETURNING *`;
        await this.audit(tx, "PROFILE_UNDERAGE_BLOCKED", userId, ctx);
        return blocked;
      }
      let url: string | null = null;
      if (profile.avatar_upload_id) {
        const [asset] = await tx.$queryRaw<
          { url: string }[]
        >`SELECT url FROM media_assets WHERE id=${profile.avatar_upload_id}::uuid
          AND user_id=${userId}::uuid AND purpose='AVATAR' AND status='APPROVED' FOR UPDATE`;
        if (!asset) throw new ApiError("PROFILE_AVATAR_INVALID", 422);
        url = this.storage.avatarUrl(profile.avatar_upload_id);
      } else if (profile.avatar_preset_id)
        url = this.storage.publicUrl(
          `presets/${profile.avatar_preset_id}.webp`,
        );
      const next =
        user.role === "HOST" || user.intended_role === "HOST"
          ? "HOST_VERIFICATION"
          : "PERMISSIONS";
      const [result] = await tx.$queryRaw<
        UserRecord[]
      >`UPDATE users SET nickname=${profile.nickname},date_of_birth=${profile.date_of_birth}::date,
        state=${profile.state},languages=${profile.languages ? Prisma.sql`ARRAY[${Prisma.join(profile.languages)}]::text[]` : Prisma.sql`languages`},
        avatar_asset_id=${profile.avatar_upload_id ?? null}::uuid,avatar_preset_id=${profile.avatar_preset_id ?? null},avatar_url=${url},
        profile_completed_at=now(),onboarding_step=${next} WHERE id=${userId}::uuid RETURNING *`;
      await this.audit(tx, "PROFILE_COMPLETED", userId, ctx);
      return result;
    });
    return {
      session: sessionView(await withCurrentLegalConsent(this.db, saved)),
    };
  }

  /** Patch only supplied fields, retaining immutable identity and onboarding progress. */
  async update(
    userId: string,
    sessionId: string,
    body: UpdateMyProfileRequest,
    ctx: ClientContext,
  ) {
    await this.db.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      const user = await this.locked(tx, userId, sessionId, ctx);
      if (!user.profile_completed_at || user.onboarding_step !== "DONE")
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      const profile = validateProfileUpdate(body, user.role);
      if (profile.avatar_preset_id !== undefined && (
        profile.avatar_upload_id !== undefined ||
        !avatarPresets.some((preset) => preset.id === profile.avatar_preset_id && preset.gender === user.gender)
      )) throw new ApiError("PROFILE_AVATAR_INVALID", 422);
      const fields: Prisma.Sql[] = [];
      if (profile.nickname !== undefined)
        fields.push(Prisma.sql`nickname=${profile.nickname}`);
      if (profile.state !== undefined)
        fields.push(Prisma.sql`state=${profile.state}`);
      if (profile.languages !== undefined)
        fields.push(
          Prisma.sql`languages=ARRAY[${Prisma.join(profile.languages)}]::text[]`,
        );
      if (profile.avatar_upload_id !== undefined) {
        let url: string | null = null;
        if (profile.avatar_upload_id !== null) {
          const [asset] = await tx.$queryRaw<
            { id: string }[]
          >`SELECT id FROM media_assets
            WHERE id=${profile.avatar_upload_id}::uuid AND user_id=${userId}::uuid
              AND purpose='AVATAR' AND status='APPROVED' AND object_key IS NOT NULL AND purged_at IS NULL
            FOR UPDATE`;
          if (!asset) throw new ApiError("PROFILE_AVATAR_INVALID", 422);
          url = this.storage.avatarUrl(asset.id);
        }
        fields.push(
          Prisma.sql`avatar_asset_id=${profile.avatar_upload_id}::uuid`,
          Prisma.sql`avatar_preset_id=NULL`,
          Prisma.sql`avatar_url=${url}`,
        );
      }
      if (profile.avatar_preset_id !== undefined) {
        fields.push(
          Prisma.sql`avatar_asset_id=NULL`,
          Prisma.sql`avatar_preset_id=${profile.avatar_preset_id}`,
          Prisma.sql`avatar_url=${this.storage.publicUrl(`presets/${profile.avatar_preset_id}.webp`)}`,
        );
      }
      if (!fields.length) return;
      await tx.$executeRaw(
        Prisma.sql`UPDATE users SET ${Prisma.join(fields)} WHERE id=${userId}::uuid`,
      );
      if (profile.languages !== undefined && user.role === "HOST") {
        await tx.$executeRaw`UPDATE host_profiles
          SET languages=ARRAY[${Prisma.join(profile.languages)}]::text[] WHERE user_id=${userId}::uuid`;
      }
      await this.audit(tx, "PROFILE_UPDATED", userId, ctx);
    });
  }

  async savePermissions(
    userId: string,
    sessionId: string,
    body: SavePermissionsRequest,
    ctx: ClientContext,
  ) {
    const saved = await this.db.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      const user = await this.locked(tx, userId, sessionId, ctx);
      if (
        !["PERMISSIONS", "DONE"].includes(user.onboarding_step) ||
        !user.profile_completed_at
      )
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      await tx.$executeRaw`UPDATE devices
        SET camera_granted=${body.camera},
            microphone_granted=${body.microphone},
            notifications_granted=${body.notifications},
            permissions_updated_at=now()
        WHERE user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid`;
      if (
        user.role === "HOST" &&
        (!body.camera || !body.microphone || !body.notifications)
      )
        await tx.$executeRaw`UPDATE host_profiles SET online_until=NULL,online_device_id=NULL,presence_version=gen_random_uuid()
          WHERE user_id=${userId}::uuid AND online_device_id=${ctx.deviceId}::uuid`;
      if (user.onboarding_step === "DONE") return user;
      const [result] = await tx.$queryRaw<
        UserRecord[]
      >`UPDATE users SET onboarding_step='DONE' WHERE id=${userId}::uuid RETURNING *`;
      await this.audit(tx, "PERMISSIONS_COMPLETED", userId, ctx);
      return result;
    });
    return {
      session: sessionView(await withCurrentLegalConsent(this.db, saved)),
    };
  }

  /** Lift an UNDERAGE_BLOCKED hold after back-office ID verification with an immutable audit event. */
  async unblockUnderage(userId: string) {
    const restored = await this.db.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      const [user] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
      if (!user) throw new ApiError("USER_NOT_FOUND", 404);
      if (user.status !== "UNDERAGE_BLOCKED")
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      const block = this.policy.hashUnderageBlock(user.phone_hash);
      await tx.$executeRaw`DELETE FROM underage_blocks WHERE block_hash=${block}`;
      const [updated] = await tx.$queryRaw<UserRecord[]>`UPDATE users
        SET status='ACTIVE',
            date_of_birth=NULL,
            profile_completed_at=NULL,
            onboarding_step=CASE WHEN gender IS NULL THEN 'GENDER' ELSE 'PROFILE' END
        WHERE id=${userId}::uuid RETURNING *`;
      await tx.$executeRaw`INSERT INTO auth_events(id,type,phone_hash,user_id,result)
        VALUES(${uuid()}::uuid,'PROFILE_UNDERAGE_UNBLOCKED',${user.phone_hash},${userId}::uuid,'SUCCESS')`;
      return updated;
    });
    return { session: sessionView(restored) };
  }

  private async audit(
    tx: Prisma.TransactionClient,
    type: string,
    userId: string,
    ctx: ClientContext,
  ) {
    await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
      VALUES(${uuid()}::uuid,${type},${userId}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'SUCCESS')`;
  }
}
