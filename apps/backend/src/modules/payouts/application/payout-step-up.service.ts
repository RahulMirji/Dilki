import { Inject, Injectable, Logger } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { randomBytes, randomUUID } from "node:crypto";
import { isUUID } from "class-validator";
import { Database } from "../../../platform/database/prisma.service.js";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { OtpPolicy } from "../../auth/domain/otp-policy.js";
import {
  OtpProvider,
  OtpStore,
  ProviderFailure,
  type ClientContext,
  type SessionRecord,
} from "../../auth/application/ports.js";
import { tokenHash } from "../../auth/infrastructure/token-signer.js";

export type PayoutStepUpPurpose = "WITHDRAWAL" | "PAYOUT_METHOD_CHANGE";
type Tx = Prisma.TransactionClient;
type Account = {
  id: string;
  status: string;
  role: string;
  phone_e164: string;
  phone_hash: string;
};
type Intent = {
  id: string;
  fingerprint: string;
  expires_at: Date;
  consumed_at: Date | null;
};
type Challenge = {
  id: string;
  expires_at: Date;
  verified_at: Date | null;
  token_expires_at: Date | null;
  consumed_at: Date | null;
};

@Injectable()
export class PayoutStepUpService {
  private readonly logger = new Logger(PayoutStepUpService.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(Environment) private readonly env: Environment,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(OtpProvider) private readonly provider: OtpProvider,
    @Inject(OtpStore) private readonly otp: OtpStore,
  ) {}

  private uuid(value: string) {
    if (typeof value !== "string" || !isUUID(value))
      throw new ApiError("VALIDATION_FAILED", 422);
    return value.toLowerCase();
  }
  private purpose(value: PayoutStepUpPurpose) {
    if (value !== "WITHDRAWAL" && value !== "PAYOUT_METHOD_CHANGE")
      throw new ApiError("VALIDATION_FAILED", 422);
    return value;
  }
  private async now(tx: Tx) {
    const [row] = await tx.$queryRaw<
      { now: Date }[]
    >`SELECT clock_timestamp() AS now`;
    return row.now;
  }
  private scope(session: string, purpose: PayoutStepUpPurpose, intent: Intent) {
    return `payout-step-up:${purpose}:${session}:${intent.id}:${intent.fingerprint}`;
  }
  private proofHash(
    token: string,
    user: string,
    session: string,
    device: string,
    purpose: PayoutStepUpPurpose,
    intent: Intent,
  ) {
    return tokenHash(
      JSON.stringify([
        user,
        session,
        device,
        purpose,
        intent.id,
        intent.fingerprint,
        token,
      ]),
    );
  }

  /** The caller's mutation transaction keeps these locks through proof consumption and its protected write. */
  private async lock(
    tx: Tx,
    userId: string,
    sessionId: string,
    deviceId: string,
    purpose: PayoutStepUpPurpose,
    intentId: string,
    consuming = false,
  ) {
    const [user] = await tx.$queryRaw<
      Account[]
    >`SELECT id,status,role,phone_e164,phone_hash FROM users WHERE id=${userId}::uuid FOR UPDATE`;
    const [session] = await tx.$queryRaw<
      SessionRecord[]
    >`SELECT * FROM sessions WHERE id=${sessionId}::uuid
      AND user_id=${userId}::uuid AND revoked_at IS NULL FOR UPDATE`;
    if (!session || session.device_id !== deviceId)
      throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (!user || user.status !== "ACTIVE" || !user.phone_e164)
      throw new ApiError("ACCOUNT_RESTRICTED", 403);
    if (user.role !== "HOST") throw new ApiError("HOST_ACCOUNT_REQUIRED", 403);
    const [intent] = await tx.$queryRaw<
      Intent[]
    >`SELECT id,fingerprint,expires_at,consumed_at FROM payout_action_intents
      WHERE id=${intentId}::uuid AND account_id=${userId}::uuid AND session_id=${sessionId}::uuid
      AND device_id=${deviceId}::uuid AND purpose=${purpose} FOR UPDATE`;
    const now = await this.now(tx);
    if (session.expires_at.getTime() <= now.getTime())
      throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (
      !intent ||
      intent.consumed_at ||
      intent.expires_at.getTime() <= now.getTime() ||
      !/^[a-f0-9]{64}$/.test(intent.fingerprint)
    )
      throw new ApiError(
        consuming ? "STEP_UP_INVALID" : "PAYOUT_INTENT_INVALID",
        consuming ? 403 : 409,
      );
    return { user, session, intent };
  }

  async send(
    userId: string,
    sessionId: string,
    ctx: ClientContext,
    purpose: PayoutStepUpPurpose,
    intentId: string,
  ) {
    userId = this.uuid(userId);
    sessionId = this.uuid(sessionId);
    intentId = this.uuid(intentId);
    purpose = this.purpose(purpose);
    ctx = { ...ctx, deviceId: this.uuid(ctx.deviceId) };
    const { user, intent, scope, reserved, code } = await this.db.$transaction(
      async (tx) => {
        const { user, intent } = await this.lock(
          tx,
          userId,
          sessionId,
          ctx.deviceId,
          purpose,
          intentId,
        );
        const code = this.policy.code(user.phone_e164),
          scope = this.scope(sessionId, purpose, intent);
        const reserved = await this.otp.reserve(
          user.phone_hash,
          this.policy.hmac(user.phone_e164, `${scope}:${code}`),
          ctx,
          this.policy.hashIp(ctx.ip),
          this.policy.hashSubnet(ctx.ip),
          scope,
        );
        if (intent.expires_at.getTime() <= (await this.now(tx)).getTime())
          throw new ApiError("PAYOUT_INTENT_INVALID", 409);
        // Another purpose or prepared action keeps its own OTP and verified proof.
        // Truncate invalidation times so millisecond columns cannot round them into the future.
        await tx.$executeRaw`UPDATE account_step_ups SET expires_at=LEAST(expires_at,date_trunc('milliseconds',clock_timestamp())),
        token_expires_at=LEAST(token_expires_at,date_trunc('milliseconds',clock_timestamp())) WHERE user_id=${userId}::uuid AND session_id=${sessionId}::uuid
        AND device_id=${ctx.deviceId}::uuid AND purpose=${purpose} AND intent_id=${intent.id}::uuid`;
        await tx.$executeRaw`INSERT INTO account_step_ups(id,user_id,session_id,device_id,purpose,intent_id,expires_at)
        VALUES(${reserved.challengeId}::uuid,${userId}::uuid,${sessionId}::uuid,${ctx.deviceId}::uuid,${purpose},${intent.id}::uuid,
        LEAST(${new Date(reserved.sentAt + this.env.number("OTP_TTL_S", 300) * 1000)}::timestamptz,${intent.expires_at}::timestamptz))`;
        return { user, intent, scope, reserved, code };
      },
    );
    const result = {
      challenge: {
        challenge_id: reserved.challengeId,
        masked_destination: `+91 ••••••${user.phone_e164.slice(-4)}`,
        code_length: 6,
        resend_after_seconds: reserved.resendAfter,
      },
      intent_id: intent.id,
    };
    let status = "SENT",
      messageId: string | null = null;
    try {
      messageId = await this.provider.send(user.phone_e164, code);
    } catch (error) {
      status = error instanceof ProviderFailure ? error.category : "UNKNOWN";
      if (status === "REJECTED") {
        await this.otp
          .reject(user.phone_hash, reserved.challengeId, ctx, scope)
          .catch(() => this.logger.error("PAYOUT_OTP_INVALIDATION_FAILED"));
        await this.db
          .$executeRaw`UPDATE account_step_ups SET expires_at=LEAST(expires_at,date_trunc('milliseconds',clock_timestamp())),
          token_expires_at=LEAST(token_expires_at,date_trunc('milliseconds',clock_timestamp()))
          WHERE id=${reserved.challengeId}::uuid AND user_id=${userId}::uuid AND purpose=${purpose} AND intent_id=${intent.id}::uuid`.catch(
          () => this.logger.error("PAYOUT_OTP_INVALIDATION_FAILED"),
        );
      }
    }
    await this.db
      .$executeRaw`INSERT INTO sms_deliveries(id,provider,provider_message_id,phone_hash,purpose,status)
      VALUES(${randomUUID()}::uuid,${this.env.provider},${messageId},${user.phone_hash},${purpose},${status})`.catch(
      () => this.logger.error("PAYOUT_OTP_AUDIT_FAILED"),
    );
    if (status !== "SENT")
      // An uncertain provider outcome may still deliver its code; expose only safe challenge metadata.
      throw new ApiError(
        "AUTH_OTP_SEND_FAILED",
        503,
        status === "UNKNOWN" ? result : null,
        reserved.resendAfter,
      );
    return result;
  }

  async verify(
    userId: string,
    sessionId: string,
    ctx: ClientContext,
    purpose: PayoutStepUpPurpose,
    intentId: string,
    challengeId: string,
    code: string,
  ) {
    userId = this.uuid(userId);
    sessionId = this.uuid(sessionId);
    intentId = this.uuid(intentId);
    challengeId = this.uuid(challengeId);
    purpose = this.purpose(purpose);
    ctx = { ...ctx, deviceId: this.uuid(ctx.deviceId) };
    if (typeof code !== "string" || !/^\d{6}$/.test(code))
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.db.$transaction(async (tx) => {
      const { user, intent } = await this.lock(
        tx,
        userId,
        sessionId,
        ctx.deviceId,
        purpose,
        intentId,
      );
      const [challenge] = await tx.$queryRaw<
        Challenge[]
      >`SELECT id,expires_at,verified_at,token_expires_at,consumed_at FROM account_step_ups
        WHERE id=${challengeId}::uuid AND user_id=${userId}::uuid AND session_id=${sessionId}::uuid AND device_id=${ctx.deviceId}::uuid
        AND purpose=${purpose} AND intent_id=${intent.id}::uuid FOR UPDATE`;
      if (
        !challenge ||
        challenge.verified_at ||
        challenge.consumed_at ||
        challenge.expires_at.getTime() <= (await this.now(tx)).getTime()
      )
        throw new ApiError("AUTH_OTP_EXPIRED", 410);
      const scope = this.scope(sessionId, purpose, intent);
      await this.otp.verify(
        user.phone_hash,
        this.policy.hmac(user.phone_e164, `${scope}:${code}`),
        ctx,
        this.policy.hashIp(ctx.ip),
        scope,
        challengeId,
      );
      const token = randomBytes(32).toString("base64url");
      await tx.$executeRaw`UPDATE account_step_ups SET verified_at=clock_timestamp(),
        token_hash=${this.proofHash(token, userId, sessionId, ctx.deviceId, purpose, intent)},
        token_expires_at=LEAST(clock_timestamp()+interval '5 minutes',${intent.expires_at}) WHERE id=${challenge.id}::uuid`;
      return { step_up_token: token };
    });
  }

  async consume(
    tx: Tx,
    userId: string,
    sessionId: string,
    deviceId: string,
    purpose: PayoutStepUpPurpose,
    intentId: string,
    token: string,
  ): Promise<void> {
    if (typeof token !== "string" || !/^[A-Za-z0-9_-]{43}$/.test(token))
      throw new ApiError("STEP_UP_INVALID", 403);
    userId = this.uuid(userId);
    sessionId = this.uuid(sessionId);
    deviceId = this.uuid(deviceId);
    intentId = this.uuid(intentId);
    purpose = this.purpose(purpose);
    const { intent } = await this.lock(
      tx,
      userId,
      sessionId,
      deviceId,
      purpose,
      intentId,
      true,
    );
    const [challenge] = await tx.$queryRaw<
      Challenge[]
    >`SELECT id,expires_at,verified_at,token_expires_at,consumed_at FROM account_step_ups
      WHERE token_hash=${this.proofHash(token, userId, sessionId, deviceId, purpose, intent)}
      AND user_id=${userId}::uuid AND session_id=${sessionId}::uuid AND device_id=${deviceId}::uuid
      AND purpose=${purpose} AND intent_id=${intent.id}::uuid FOR UPDATE`;
    if (
      !challenge?.verified_at ||
      challenge.consumed_at ||
      !challenge.token_expires_at ||
      challenge.token_expires_at.getTime() <= (await this.now(tx)).getTime()
    )
      throw new ApiError("STEP_UP_INVALID", 403);
    await tx.$executeRaw`UPDATE account_step_ups SET consumed_at=clock_timestamp() WHERE id=${challenge.id}::uuid`;
    await tx.$executeRaw`UPDATE payout_action_intents SET consumed_at=clock_timestamp() WHERE id=${intent.id}::uuid`;
  }
}
