import { Inject, Injectable, Logger } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { randomBytes, randomUUID } from "node:crypto";
import { Database } from "../../platform/database/prisma.service.js";
import { Environment } from "../../platform/config/environment.js";
import { ApiError } from "../../platform/http/api-exception.filter.js";
import { OtpPolicy } from "../auth/domain/otp-policy.js";
import {
  OtpProvider,
  OtpStore,
  ProviderFailure,
  type ClientContext,
  type SessionRecord,
  type UserRecord,
} from "../auth/application/ports.js";
import { tokenHash } from "../auth/infrastructure/token-signer.js";
import { sessionView } from "../auth/application/get-session.use-case.js";
import { withCurrentLegalConsent } from "../legal/infrastructure/current-consent.js";
import { WalletService } from "../wallet/application/wallet.service.js";

type Tx = Prisma.TransactionClient;
type Account = UserRecord & { phone_e164: string };
type DeletionRequest = {
  id: string;
  delete_at: Date;
  origin: "USER" | "ADMIN";
};
type StepUp = { id: string; expires_at: Date; verified_at: Date | null };
const purpose = "ACCOUNT_DELETION";

@Injectable()
export class AccountService {
  private readonly logger = new Logger(AccountService.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(Environment) private readonly env: Environment,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(OtpProvider) private readonly provider: OtpProvider,
    @Inject(OtpStore) private readonly otp: OtpStore,
    @Inject(WalletService) private readonly wallet: WalletService,
  ) {}

  // Same lock order as logout and host availability: account, session, host.
  private async lock(
    tx: Tx,
    userId: string,
    sessionId: string,
    deleting = false,
  ) {
    const [user] = await tx.$queryRaw<
      Account[]
    >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
    const [session] = await tx.$queryRaw<SessionRecord[]>`SELECT * FROM sessions
      WHERE id=${sessionId}::uuid AND user_id=${userId}::uuid AND revoked_at IS NULL AND expires_at>clock_timestamp() FOR UPDATE`;
    if (!session) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (
      !user ||
      (user.status !== "ACTIVE" && !(deleting && user.status === "DELETING"))
    )
      throw new ApiError("ACCOUNT_RESTRICTED", 403);
    return { user, session };
  }
  private async pending(tx: Tx, userId: string) {
    // Withdrawals are not enabled yet. Never discard unsettled or unpaid host money.
    // TEST withdrawals now reserve part of this retained claim; a payout does not erase unpaid earnings.
    const [row] = await tx.$queryRaw<
      { paise: bigint }[]
    >`SELECT COALESCE(sum(GREATEST(balance,0)),0)::bigint paise
      FROM ledger_accounts WHERE owner_id=${userId}::uuid AND kind='EARNINGS' AND unit='INR_PAISE'`;
    const paise = row?.paise ?? 0n;
    return paise > 0n
      ? {
          display: `₹${paise / 100n}.${(paise % 100n).toString().padStart(2, "0")}`,
        }
      : null;
  }
  private async pendingWithdrawals(tx: Tx, userId: string) {
    const [row] = await tx.$queryRaw<
      { paise: bigint }[]
    >`SELECT COALESCE(sum(amount_paise),0)::bigint paise FROM host_withdrawals WHERE account_id=${userId}::uuid AND realm='TEST' AND funds_status='RESERVED'`;
    const amount = row?.paise ?? 0n;
    return amount > 0n
      ? {
          display: `₹${amount / 100n}.${(amount % 100n).toString().padStart(2, "0")}`,
        }
      : null;
  }
  private async openRequest(tx: Tx, userId: string) {
    return (
      await tx.$queryRaw<
        DeletionRequest[]
      >`SELECT id,delete_at,origin FROM account_deletion_requests
      WHERE user_id=${userId}::uuid AND restored_at IS NULL AND completed_at IS NULL FOR UPDATE`
    )[0];
  }
  private async restores(tx: Tx, userId: string) {
    const [row] = await tx.$queryRaw<
      { count: number }[]
    >`SELECT count(*)::int count FROM account_deletion_requests
      WHERE user_id=${userId}::uuid AND origin='USER' AND restored_at>clock_timestamp()-interval '12 months'`;
    return row!.count;
  }
  async details(userId: string, sessionId: string) {
    return this.db.$transaction(async (tx) => {
      const { user } = await this.lock(tx, userId, sessionId, true);
      const request = await this.openRequest(tx, userId);
      const deleteAt =
        request?.delete_at ?? new Date(Date.now() + 14 * 86_400_000);
      const balance = await this.wallet.balance(userId, tx);
      const [host] = await tx.$queryRaw<{ approved: boolean }[]>`SELECT EXISTS(
        SELECT 1 FROM host_verifications WHERE user_id=${userId}::uuid AND status='APPROVED') approved`;
      const restoreCount = await this.restores(tx, userId);
      const adminOnly = request?.origin === "ADMIN";
      return {
        deletion_scheduled: !!request,
        erasure_pending: !!request && deleteAt.getTime() <= Date.now(),
        financial_reference: user.public_id ?? user.id,
        delete_at: deleteAt.toISOString(),
        days_left: Math.max(
          1,
          Math.ceil((deleteAt.getTime() - Date.now()) / 86_400_000),
        ),
        diamond_balance: Math.floor(
          balance.balance_subunits / balance.subunits_per_diamond,
        ),
        approved_host: host!.approved,
        pending_withdrawals: await this.pendingWithdrawals(tx, userId),
        unpaid_host_earnings: await this.pending(tx, userId),
        can_restore:
          (user.status === "ACTIVE" ||
            (!!request && request.origin === "USER")) &&
          restoreCount < 3,
        restore_block_reason: adminOnly
          ? "ADMIN_ONLY"
          : restoreCount >= 3
            ? "RESTORE_LIMIT"
            : null,
      };
    });
  }
  async send(userId: string, sessionId: string, ctx: ClientContext) {
    const scope = `account-deletion:${sessionId}`;
    const { user, reserved, code } = await this.db.$transaction(async (tx) => {
      const { user } = await this.lock(tx, userId, sessionId);
      const code = this.policy.code(user.phone_e164);
      const reserved = await this.otp.reserve(
        user.phone_hash,
        this.policy.hmac(user.phone_e164, `${scope}:${code}`),
        ctx,
        this.policy.hashIp(ctx.ip),
        this.policy.hashSubnet(ctx.ip),
        scope,
      );
      await tx.$executeRaw`UPDATE account_step_ups SET expires_at=LEAST(expires_at,clock_timestamp()),
        token_expires_at=LEAST(token_expires_at,clock_timestamp()) WHERE user_id=${userId}::uuid AND session_id=${sessionId}::uuid AND purpose='ACCOUNT_DELETION'`;
      await tx.$executeRaw`INSERT INTO account_step_ups(id,user_id,session_id,device_id,purpose,expires_at)
        VALUES(${reserved.challengeId}::uuid,${userId}::uuid,${sessionId}::uuid,${ctx.deviceId}::uuid,${purpose},
          ${new Date(reserved.sentAt + this.env.number("OTP_TTL_S", 300) * 1000)})`;
      return { user, reserved, code };
    });
    let status = "SENT";
    let messageId: string | null = null;
    try {
      messageId = await this.provider.send(user.phone_e164, code);
    } catch (error) {
      status = error instanceof ProviderFailure ? error.category : "UNKNOWN";
      if (status === "REJECTED")
        await this.otp.reject(
          user.phone_hash,
          reserved.challengeId,
          ctx,
          scope,
        );
    }
    await this.db
      .$executeRaw`INSERT INTO sms_deliveries(id,provider,provider_message_id,phone_hash,purpose,status)
      VALUES(${randomUUID()}::uuid,${this.env.provider},${messageId},${user.phone_hash},${purpose},${status})`.catch(
      () => this.logger.error("ACCOUNT_OTP_AUDIT_FAILED"),
    );
    if (status !== "SENT")
      throw new ApiError(
        "AUTH_OTP_SEND_FAILED",
        503,
        null,
        reserved.resendAfter,
      );
    return {
      challenge: {
        challenge_id: reserved.challengeId,
        masked_destination: `+91 ••••••${user.phone_e164.slice(-4)}`,
        code_length: 6,
        resend_after_seconds: reserved.resendAfter,
      },
    };
  }
  async verify(
    userId: string,
    sessionId: string,
    ctx: ClientContext,
    challengeId: string,
    code: string,
  ) {
    return this.db.$transaction(async (tx) => {
      const { user } = await this.lock(tx, userId, sessionId);
      const [challenge] = await tx.$queryRaw<
        StepUp[]
      >`SELECT * FROM account_step_ups WHERE id=${challengeId}::uuid
        AND user_id=${userId}::uuid AND session_id=${sessionId}::uuid AND device_id=${ctx.deviceId}::uuid
        AND purpose=${purpose} FOR UPDATE`;
      if (
        !challenge ||
        challenge.verified_at ||
        challenge.expires_at.getTime() <= Date.now()
      )
        throw new ApiError("AUTH_OTP_EXPIRED", 410);
      const scope = `account-deletion:${sessionId}`;
      await this.otp.verify(
        user.phone_hash,
        this.policy.hmac(user.phone_e164, `${scope}:${code}`),
        ctx,
        this.policy.hashIp(ctx.ip),
        scope,
        challengeId,
      );
      const token = randomBytes(32).toString("base64url");
      await tx.$executeRaw`UPDATE account_step_ups SET verified_at=clock_timestamp(),token_hash=${tokenHash(token)},
        token_expires_at=clock_timestamp()+interval '5 minutes' WHERE id=${challengeId}::uuid`;
      return { step_up_token: token };
    });
  }
  async delete(
    userId: string,
    sessionId: string,
    token: string | undefined,
    ctx: ClientContext,
  ) {
    if (!token || !/^[A-Za-z0-9_-]{43}$/.test(token))
      throw new ApiError("STEP_UP_INVALID", 403);
    return this.db.$transaction(async (tx) => {
      const { user } = await this.lock(tx, userId, sessionId);
      const [stepUp] = await tx.$queryRaw<
        { id: string }[]
      >`SELECT id FROM account_step_ups
        WHERE token_hash=${tokenHash(token)} AND user_id=${userId}::uuid AND session_id=${sessionId}::uuid
          AND device_id=${ctx.deviceId}::uuid AND purpose=${purpose} AND verified_at IS NOT NULL
          AND token_expires_at>clock_timestamp() AND consumed_at IS NULL FOR UPDATE`;
      if (!stepUp) throw new ApiError("STEP_UP_INVALID", 403);
      // Unpaid earnings remain a financial claim under the retained account UUID.
      // Deleting profile PII must not require a payout feature that is not available yet.
      const [busy] = await tx.$queryRaw<{ busy: boolean }[]>`SELECT EXISTS(
        SELECT 1 FROM call_sessions WHERE ${userId}::uuid IN(caller_id,host_id) AND state<>'ENDED') busy`;
      if (busy!.busy) throw new ApiError("ACCOUNT_CALL_ACTIVE", 409);
      const [request] = await tx.$queryRaw<
        DeletionRequest[]
      >`INSERT INTO account_deletion_requests(user_id)
        VALUES(${userId}::uuid) RETURNING id,delete_at`;
      const deletion = {
        requested_at: new Date().toISOString(),
        delete_at: request!.delete_at.toISOString(),
      };
      await tx.$executeRaw`UPDATE users SET status='DELETING',deletion=${JSON.stringify(deletion)}::jsonb WHERE id=${userId}::uuid`;
      await this.offline(tx, userId);
      await tx.$executeRaw`UPDATE sessions SET revoked_at=clock_timestamp(),revoked_reason='ACCOUNT_DELETION'
        WHERE user_id=${userId}::uuid AND revoked_at IS NULL`;
      await tx.$executeRaw`UPDATE refresh_tokens SET revoked_at=clock_timestamp() WHERE revoked_at IS NULL
        AND session_id IN(SELECT id FROM sessions WHERE user_id=${userId}::uuid)`;
      await tx.$executeRaw`UPDATE devices SET push_token=NULL,voip_token=NULL WHERE user_id=${userId}::uuid`;
      await tx.$executeRaw`UPDATE account_step_ups SET consumed_at=clock_timestamp() WHERE user_id=${userId}::uuid`;
      await this.event(tx, user, ctx, "ACCOUNT_DELETION_REQUESTED");
      return { delete_at: request!.delete_at.toISOString() };
    });
  }
  private async offline(tx: Tx, userId: string) {
    await tx.$executeRaw`UPDATE host_profiles SET online_until=NULL,online_device_id=NULL,
      background_until=NULL,background_unavailable_at=NULL,availability_session_id=NULL,
      presence_version=gen_random_uuid() WHERE user_id=${userId}::uuid`;
  }
  private async event(
    tx: Tx,
    user: UserRecord,
    ctx: ClientContext,
    type: string,
  ) {
    await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,phone_hash,device_id,ip_hash,result)
      VALUES(${randomUUID()}::uuid,${type},${user.id}::uuid,${user.phone_hash},${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'OK')`;
  }
  async restore(userId: string, sessionId: string, ctx: ClientContext) {
    return this.db.$transaction(async (tx) => {
      const { user } = await this.lock(tx, userId, sessionId, true);
      // A lost successful response may be retried without counting a second restore.
      if (user.status === "ACTIVE")
        return {
          session: sessionView(await withCurrentLegalConsent(tx, user)),
        };
      const request = await this.openRequest(tx, userId);
      // Finalization and restore serialize on the account. Until erasure commits,
      // an account deferred by a media lease or call remains recoverable.
      if (!request) throw new ApiError("ACCOUNT_RESTORE_EXPIRED", 410);
      if (request.origin === "ADMIN")
        throw new ApiError("ADMIN_RESTORE_FORBIDDEN", 403);
      if ((await this.restores(tx, userId)) >= 3)
        throw new ApiError("ACCOUNT_RESTORE_LIMIT", 403);
      const [active] = await tx.$queryRaw<
        UserRecord[]
      >`UPDATE users SET status='ACTIVE',deletion=NULL WHERE id=${userId}::uuid RETURNING *`;
      await tx.$executeRaw`UPDATE account_deletion_requests SET restored_at=clock_timestamp(),cancellation_origin='USER' WHERE id=${request.id}::uuid`;
      await this.offline(tx, userId);
      await this.event(tx, active!, ctx, "ACCOUNT_RESTORED");
      return {
        session: sessionView(await withCurrentLegalConsent(tx, active!)),
      };
    });
  }
}
