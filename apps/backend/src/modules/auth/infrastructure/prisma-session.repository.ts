import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { v7 as uuid } from "uuid";
import { Environment } from "../../../platform/config/environment.js";
import { Database } from "../../../platform/database/prisma.service.js";
import { ValkeyClient } from "../../../platform/cache/valkey.client.js";
import { Logger } from "@nestjs/common";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type {
  ClientContext,
  Credentials,
  DeviceInput,
  SessionRecord,
  UserRecord,
} from "../application/ports.js";
import { OtpPolicy } from "../domain/otp-policy.js";
import { SessionRepository } from "../application/ports.js";
import { refreshSecret, tokenHash } from "./token-signer.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";

interface RefreshRecord {
  id: string;
  session_id: string;
  parent_id: string | null;
  expires_at: Date;
  rotated_at: Date | null;
  grace_used_at: Date | null;
  revoked_at: Date | null;
}

@Injectable()
export class PrismaSessionRepository extends SessionRepository {
  private readonly logger = new Logger(PrismaSessionRepository.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(ValkeyClient) private readonly cache: ValkeyClient,
    @Inject(Environment) private readonly env: Environment,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
  ) {
    super();
  }

  async login(
    phone: string,
    device: DeviceInput,
    ctx: ClientContext,
  ): Promise<Credentials> {
    this.policy.phone(phone);
    return this.db.$transaction(async (tx) => {
      const hash = this.policy.hashPhone(phone);
      // Re-registration must not depend on the next worker tick after the grace period.
      const [prior] = await tx.$queryRaw<
        { id: string; status: string }[]
      >`SELECT id,status FROM users
        WHERE phone_e164=${phone} FOR UPDATE`;
      if (prior?.status === "DELETING")
        await tx.$queryRaw`SELECT finalize_account_deletion(${prior.id}::uuid)`;
      if (prior?.status === "SUSPENDED")
        await tx.$queryRaw`SELECT expire_account_suspension(${prior.id}::uuid)`;
      const inserted = await tx.$queryRaw<
        UserRecord[]
      >`INSERT INTO users(id,phone_e164,phone_hash) VALUES (${uuid()}::uuid,${phone},${hash}) ON CONFLICT (phone_e164) DO NOTHING RETURNING *`;
      const [foundUser] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE phone_e164=${phone} FOR UPDATE`;
      await tx.$executeRaw`UPDATE users SET phone_hash=${hash} WHERE id=${foundUser.id}::uuid AND phone_hash<>${hash}`;
      let user = foundUser;
      const blockHash = this.policy.hashUnderageBlock(hash);
      const [blockedRow] = await tx.$queryRaw<
        { block_hash: string }[]
      >`SELECT block_hash FROM underage_blocks WHERE block_hash=${blockHash} AND expires_at>now() LIMIT 1`;
      if (blockedRow && user.status === "ACTIVE") {
        const [blockedUser] = await tx.$queryRaw<
          UserRecord[]
        >`UPDATE users SET status='UNDERAGE_BLOCKED' WHERE id=${user.id}::uuid RETURNING *`;
        user = blockedUser;
        await this.event(tx, "LOGIN_UNDERAGE_BLOCKED", user, ctx, "BLOCKED");
      }
      // Serialize device token ownership before touching sessions or push registrations.
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${device.id},0))`;
      await tx.$executeRaw`UPDATE devices SET push_token=NULL,voip_token=NULL WHERE device_id=${device.id}::uuid AND user_id<>${user.id}::uuid`;
      const old = await tx.$queryRaw<
        SessionRecord[]
      >`SELECT * FROM sessions WHERE user_id=${user.id}::uuid AND device_id=${device.id}::uuid AND revoked_at IS NULL FOR UPDATE`;
      for (const session of old) await this.revoke(tx, session.id, "NEW_LOGIN");
      await tx.$executeRaw`INSERT INTO devices(id,user_id,device_id,platform,model,os_version,app_version)
        VALUES (${uuid()}::uuid,${user.id}::uuid,${device.id}::uuid,${device.platform},${device.model ?? null},${device.os_version ?? null},${device.app_version})
        ON CONFLICT (user_id,device_id) DO UPDATE SET platform=EXCLUDED.platform,model=EXCLUDED.model,os_version=EXCLUDED.os_version,app_version=EXCLUDED.app_version,last_seen_at=now()`;
      const id = uuid();
      const expires = new Date(
        Date.now() + this.env.number("SESSION_MAX_AGE_S", 15552000) * 1000,
      );
      const [session] = await tx.$queryRaw<
        SessionRecord[]
      >`INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES (${id}::uuid,${user.id}::uuid,${device.id}::uuid,${expires}) RETURNING *`;
      const refreshToken = await this.insertToken(tx, session);
      await this.event(tx, "LOGIN_SUCCESS", user, ctx);
      return {
        user: await withCurrentLegalConsent(tx, user),
        session,
        refreshToken,
        isNewUser: inserted.length === 1,
      };
    });
  }

  async refresh(raw: string, ctx: ClientContext): Promise<Credentials> {
    const hash = tokenHash(raw);
    const [found] = await this.db.$queryRaw<
      { session_id: string; user_id: string }[]
    >`SELECT r.session_id,s.user_id FROM refresh_tokens r JOIN sessions s ON s.id=r.session_id WHERE r.token_hash=${hash}`;
    if (!found) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    await this.limitRefresh(found.session_id);
    const result = await this.db
      .$transaction(async (tx) => {
        // Account-first ordering matches administrator revocation and mobile logout.
        await tx.$queryRaw`SELECT id FROM users WHERE id=${found.user_id}::uuid FOR UPDATE`;
        await tx.$queryRaw`SELECT expire_account_suspension(${found.user_id}::uuid)`;
        const [session] = await tx.$queryRaw<
          SessionRecord[]
        >`SELECT * FROM sessions WHERE id=${found.session_id}::uuid FOR UPDATE`;
        const [token] = await tx.$queryRaw<
          RefreshRecord[]
        >`SELECT * FROM refresh_tokens WHERE token_hash=${hash}`;
        const now = new Date();
        if (
          !session ||
          session.revoked_at ||
          session.expires_at <= now ||
          !token ||
          token.expires_at <= now
        )
          return null;
        if (ctx.deviceId !== session.device_id)
          throw new ApiError("AUTH_DEVICE_MISMATCH", 401);
        const [user] = await tx.$queryRaw<
          UserRecord[]
        >`SELECT * FROM users WHERE id=${session.user_id}::uuid`;
        if (!user) return null;
        this.policy.assertAccess(user.phone_hash);
        const [current] = await tx.$queryRaw<
          RefreshRecord[]
        >`SELECT * FROM refresh_tokens WHERE session_id=${session.id}::uuid AND rotated_at IS NULL AND revoked_at IS NULL`;
        if (token.id === current?.id) {
          await tx.$executeRaw`UPDATE refresh_tokens SET rotated_at=${now} WHERE id=${token.id}::uuid`;
          await this.event(tx, "REFRESH_ROTATED", user, ctx);
        } else if (
          token.rotated_at &&
          !token.revoked_at &&
          !token.grace_used_at &&
          now.getTime() - token.rotated_at.getTime() <
            this.env.number("REFRESH_GRACE_S", 30) * 1000 &&
          current?.parent_id === token.id &&
          current.expires_at > now
        ) {
          await tx.$executeRaw`UPDATE refresh_tokens SET grace_used_at=${now} WHERE id=${token.id}::uuid`;
          await tx.$executeRaw`UPDATE refresh_tokens SET revoked_at=${now} WHERE id=${current.id}::uuid`;
          await this.event(tx, "REFRESH_GRACE", user, ctx);
        } else {
          await this.revoke(tx, session.id, "REFRESH_REUSE");
          await this.event(tx, "REFRESH_REUSE", user, ctx, "REJECTED");
          this.logger.warn({
            code: "AUTH_REFRESH_REUSE",
            session_id: session.id,
          });
          // Return a value so the transaction commits the revocation before the HTTP error.
          return null;
        }
        const refreshToken = await this.insertToken(tx, session, token.id);
        await tx.$executeRaw`UPDATE sessions SET last_used_at=${now} WHERE id=${session.id}::uuid`;
        return {
          user,
          session,
          refreshToken,
          isNewUser: false,
        };
      })
      .catch(async (error: unknown) => {
        if (
          error instanceof ApiError &&
          error.code === "AUTH_DEVICE_MISMATCH"
        ) {
          await this.audit("REFRESH_REJECTED", error.code, ctx).catch(() =>
            this.logger.error("OTP_AUDIT_WRITE_FAILED"),
          );
        }
        throw error;
      });
    if (!result) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    return result;
  }

  async active(id: string, userId: string) {
    await this.db.$queryRaw`SELECT expire_account_suspension(${userId}::uuid)`;
    const [session] = await this.db.$queryRaw<
      SessionRecord[]
    >`SELECT * FROM sessions WHERE id=${id}::uuid AND user_id=${userId}::uuid AND revoked_at IS NULL AND expires_at > now()`;
    if (!session) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    const [user] = await this.db.$queryRaw<
      UserRecord[]
    >`SELECT * FROM users WHERE id=${userId}::uuid`;
    if (!user) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    this.policy.assertAccess(user.phone_hash);
    return { session, user: await withCurrentLegalConsent(this.db, user) };
  }

  async logout(session: SessionRecord, user: UserRecord, ctx: ClientContext) {
    await this.db.$transaction(async (tx) => {
      // Match presence writes: account, session, then host profile.
      await tx.$queryRaw`SELECT id FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
      const [current] = await tx.$queryRaw<
        SessionRecord[]
      >`SELECT * FROM sessions WHERE id=${session.id}::uuid FOR UPDATE`;
      if (!current || current.revoked_at) return;
      await this.revoke(tx, session.id, "LOGOUT");
      await tx.$executeRaw`UPDATE host_profiles SET online_until=NULL,background_until=NULL,background_unavailable_at=NULL,availability_session_id=NULL,online_device_id=NULL,presence_version=gen_random_uuid()
        WHERE user_id=${user.id}::uuid AND online_device_id=${session.device_id}::uuid`;
      await tx.$executeRaw`UPDATE devices SET push_token=NULL,voip_token=NULL WHERE user_id=${user.id}::uuid AND device_id=${session.device_id}::uuid`;
      await this.event(tx, "LOGOUT", user, ctx);
    });
  }

  async logoutByRefresh(raw: string, ctx: ClientContext) {
    const hash = tokenHash(raw);
    const [found] = await this.db.$queryRaw<
      { session_id: string; user_id: string }[]
    >`SELECT r.session_id,s.user_id FROM refresh_tokens r JOIN sessions s ON s.id=r.session_id WHERE r.token_hash=${hash}`;
    if (!found) return;
    await this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM users WHERE id=${found.user_id}::uuid FOR UPDATE`;
      const [session] = await tx.$queryRaw<
        SessionRecord[]
      >`SELECT * FROM sessions WHERE id=${found.session_id}::uuid FOR UPDATE`;
      if (!session || session.revoked_at || session.device_id !== ctx.deviceId)
        return;
      const [user] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${session.user_id}::uuid`;
      if (!user) return;
      await this.revoke(tx, session.id, "LOGOUT");
      await tx.$executeRaw`UPDATE host_profiles SET online_until=NULL,background_until=NULL,background_unavailable_at=NULL,availability_session_id=NULL,online_device_id=NULL,presence_version=gen_random_uuid()
        WHERE user_id=${user.id}::uuid AND online_device_id=${session.device_id}::uuid`;
      await tx.$executeRaw`UPDATE devices SET push_token=NULL,voip_token=NULL WHERE user_id=${user.id}::uuid AND device_id=${session.device_id}::uuid`;
      await this.event(tx, "LOGOUT", user, ctx);
    });
  }

  async audit(
    type: string,
    result: string,
    ctx: ClientContext,
    phoneHash?: string,
  ) {
    await this.db
      .$executeRaw`INSERT INTO auth_events(id,type,phone_hash,device_id,ip_hash,result)
      VALUES (${uuid()}::uuid,${type},${phoneHash ?? null},${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},${result})`;
  }

  private async limitRefresh(session: string) {
    let result: number[];
    try {
      await this.cache.connect();
      result = (await this.cache.redis.eval(
        "local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],60) end; return {n,redis.call('TTL',KEYS[1])}",
        1,
        `${this.env.values.REDIS_KEY_PREFIX ?? "dilki:"}rl:refresh:${session}`,
      )) as number[];
    } catch {
      throw new ApiError("SERVICE_UNAVAILABLE", 503, null, 5);
    }
    if (result[0] > this.env.number("REFRESH_PER_SESSION_PER_MIN", 6))
      throw new ApiError("RATE_LIMITED", 429, null, Math.max(1, result[1]));
  }

  async registerDevice(
    user: UserRecord,
    ctx: ClientContext,
    data: {
      device_id: string;
      platform: string;
      app_version: string;
      push_token?: string | null;
      voip_token?: string;
      os_version?: string;
      locale?: string;
    },
  ) {
    if (
      data.device_id !== ctx.deviceId ||
      (data.platform !== "IOS" && data.voip_token)
    )
      throw new ApiError("VALIDATION_FAILED");
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${ctx.deviceId},0))`;
      for (const token of [data.push_token, data.voip_token]
        .filter(Boolean)
        .sort()) {
        await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${token!},1))`;
      }
      // Lock both destinations in one order when concurrent installs exchange tokens.
      await tx.$queryRaw`SELECT id FROM devices WHERE
        (user_id=${user.id}::uuid AND device_id=${ctx.deviceId}::uuid)
        OR push_token=${data.push_token ?? null} OR voip_token=${data.voip_token ?? null}
        ORDER BY id FOR UPDATE`;
      await tx.$executeRaw`UPDATE devices SET push_token=NULL WHERE push_token=${data.push_token ?? null} AND NOT(user_id=${user.id}::uuid AND device_id=${ctx.deviceId}::uuid)`;
      await tx.$executeRaw`UPDATE devices SET voip_token=NULL WHERE voip_token=${data.voip_token ?? null} AND NOT(user_id=${user.id}::uuid AND device_id=${ctx.deviceId}::uuid)`;
      const [device] = await tx.$queryRaw<
        { id: string }[]
      >`UPDATE devices SET platform=${data.platform},
      app_version=${data.app_version},push_token=CASE WHEN ${data.push_token !== undefined} THEN ${data.push_token ?? null} ELSE push_token END,voip_token=COALESCE(${data.voip_token ?? null},voip_token),
      os_version=COALESCE(${data.os_version ?? null},os_version),locale=${data.locale ?? ctx.locale},last_seen_at=now()
      WHERE user_id=${user.id}::uuid AND device_id=${ctx.deviceId}::uuid RETURNING id`;
      if (!device) throw new ApiError("NOT_FOUND", 404);
      return device;
    });
  }

  async delivery(
    phoneHash: string,
    ctx: ClientContext,
    provider: string,
    status: string,
    messageId: string | null,
  ) {
    await this.db.$transaction(async (tx) => {
      await tx.$executeRaw`INSERT INTO auth_events(id,type,phone_hash,device_id,ip_hash,result,provider_message_id)
        VALUES (${uuid()}::uuid,${status === "SENT" ? "OTP_SENT" : "OTP_SEND_FAILED"},${phoneHash},${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},${status},${messageId})`;
      await tx.$executeRaw`INSERT INTO sms_deliveries(id,provider,provider_message_id,phone_hash,status)
        VALUES (${uuid()}::uuid,${provider},${messageId},${phoneHash},${status}) ON CONFLICT DO NOTHING`;
    });
  }

  private async insertToken(
    tx: Prisma.TransactionClient,
    session: SessionRecord,
    parent: string | null = null,
  ) {
    const token = refreshSecret();
    const expires = new Date(
      Math.min(
        session.expires_at.getTime(),
        Date.now() + this.env.number("REFRESH_TOKEN_TTL_S", 2592000) * 1000,
      ),
    );
    await tx.$executeRaw`INSERT INTO refresh_tokens(id,session_id,parent_id,token_hash,expires_at)
      VALUES (${uuid()}::uuid,${session.id}::uuid,${parent}::uuid,${tokenHash(token)},${expires})`;
    return token;
  }
  private async revoke(
    tx: Prisma.TransactionClient,
    id: string,
    reason: string,
  ) {
    await tx.$executeRaw`UPDATE sessions SET revoked_at=COALESCE(revoked_at,now()),revoked_reason=COALESCE(revoked_reason,${reason}) WHERE id=${id}::uuid`;
    await tx.$executeRaw`UPDATE refresh_tokens SET revoked_at=COALESCE(revoked_at,now()) WHERE session_id=${id}::uuid`;
  }
  private async event(
    tx: Prisma.TransactionClient,
    type: string,
    user: UserRecord,
    ctx: ClientContext,
    result = "SUCCESS",
  ) {
    await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
      VALUES (${uuid()}::uuid,${type},${user.id}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},${result})`;
  }
}
