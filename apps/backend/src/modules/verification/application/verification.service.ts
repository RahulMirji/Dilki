import { Inject, Injectable } from '@nestjs/common';
import { v7 as uuid } from 'uuid';
import type { Prisma } from '@prisma/client';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { ClientContext, UserRecord } from '../../auth/application/ports.js';
import { OtpPolicy } from '../../auth/domain/otp-policy.js';
import { sessionView } from '../../auth/application/get-session.use-case.js';
import { withCurrentLegalConsent } from '../../legal/infrastructure/current-consent.js';
import { assertHostApplicant, lockHostAccount } from './host-account.js';
import {
  verificationPolicy,
  verificationScript,
  scriptLanguages,
} from '../domain/verification-policy.js';

export interface VerificationApplication {
  id: string;
  user_id: string;
  asset_id: string;
  challenge_id: string;
  status: 'PENDING' | 'APPROVED' | 'REJECTED';
  submitted_at: Date;
  sla_due_at: Date;
  decided_at: Date | null;
  reason_code: string | null;
  permanent: boolean;
}
export async function applicationFor(
  db: Pick<Prisma.TransactionClient, '$queryRaw'>,
  userId: string,
) {
  const [row] = await db.$queryRaw<VerificationApplication[]>`SELECT * FROM host_verifications
    WHERE user_id=${userId}::uuid ORDER BY submitted_at DESC,id DESC LIMIT 1`;
  return row;
}
/** Daily limits reset at midnight India time. Retakes and challenge reads are not submissions. */
export async function submissionBudget(
  db: Pick<Prisma.TransactionClient, '$queryRaw'>,
  userId: string,
) {
  const [row] = await db.$queryRaw<
    { today: number; rejected: number; permanent: boolean; retry_after: number }[]
  >`SELECT
    count(*) FILTER (WHERE submitted_at >= (date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'))::int AS today,
    count(*) FILTER (WHERE status='REJECTED' AND decided_at>now()-interval '30 days')::int AS rejected,
    COALESCE(bool_or(permanent),false) AS permanent,
    GREATEST(1,ceil(EXTRACT(epoch FROM (GREATEST(
      CASE WHEN count(*) FILTER (WHERE submitted_at >= (date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'))>=5
        THEN (date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata')+interval '1 day') AT TIME ZONE 'Asia/Kolkata' ELSE now() END,
      CASE WHEN count(*) FILTER (WHERE status='REJECTED' AND decided_at>now()-interval '30 days')>=3
        THEN min(decided_at) FILTER (WHERE status='REJECTED' AND decided_at>now()-interval '30 days')+interval '30 days' ELSE now() END
    )-now()))))::int AS retry_after FROM host_verifications WHERE user_id=${userId}::uuid`;
  return {
    ...row,
    attempts_left: Math.max(0, verificationPolicy.dailyAttempts - row.today),
    can_reapply: !row.permanent && row.today < 5 && row.rejected < 3,
  };
}
export function requireBudget(budget: Awaited<ReturnType<typeof submissionBudget>>) {
  if (budget.permanent) throw new ApiError('HOST_VERIFICATION_PERMANENTLY_REJECTED', 403);
  if (!budget.can_reapply)
    throw new ApiError(
      'HOST_VERIFICATION_LIMIT',
      429,
      { attempts_left: budget.attempts_left },
      budget.retry_after,
    );
}

@Injectable()
export class VerificationService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
  ) {}

  async challenge(userId: string, sessionId: string, ctx: ClientContext, language: string) {
    if (!scriptLanguages.some((l) => l.code === language))
      throw new ApiError('VALIDATION_FAILED', 422);
    return this.db.$transaction(async (tx) => {
      await lockHostAccount(tx, userId, sessionId, ctx);
      const current = await applicationFor(tx, userId);
      if (current && current.status !== 'REJECTED')
        throw new ApiError('HOST_VERIFICATION_ALREADY_SUBMITTED', 409);
      const budget = await submissionBudget(tx, userId);
      requireBudget(budget);
      const [count] = await tx.$queryRaw<
        { count: number }[]
      >`SELECT count(*)::int AS count FROM host_verification_challenges
        WHERE user_id=${userId}::uuid AND created_at>now()-interval '1 hour'`;
      if (count.count >= 30) throw new ApiError('RATE_LIMITED', 429, null, 3600);
      const id = uuid(),
        sentences = verificationScript(language),
        expires = new Date(Date.now() + verificationPolicy.challengeSeconds * 1000);
      await tx.hostVerificationChallenge.create({
        data: { id, user_id: userId, language, sentences, expires_at: expires },
      });
      return {
        challenge_id: id,
        language,
        sentences,
        expires_at: expires.toISOString(),
        duration_seconds: verificationPolicy.durationSeconds,
        attempts_left: budget.attempts_left,
      };
    });
  }

  async submit(
    userId: string,
    sessionId: string,
    ctx: ClientContext,
    body: { asset_id: string; challenge_id: string; method: 'VIDEO' },
  ) {
    return this.db.$transaction(async (tx) => {
      await lockHostAccount(tx, userId, sessionId, ctx);
      const [existing] = await tx.$queryRaw<
        VerificationApplication[]
      >`SELECT * FROM host_verifications
        WHERE user_id=${userId}::uuid AND challenge_id=${body.challenge_id}::uuid`;
      if (existing) {
        if (existing.asset_id !== body.asset_id)
          throw new ApiError('HOST_VERIFICATION_CHALLENGE_USED', 409);
        return this.submissionView(tx, userId, existing);
      }
      const current = await applicationFor(tx, userId);
      if (current && current.status !== 'REJECTED')
        throw new ApiError('HOST_VERIFICATION_ALREADY_SUBMITTED', 409);
      requireBudget(await submissionBudget(tx, userId));
      const [challenge] = await tx.$queryRaw<
        { expires_at: Date; consumed_at: Date | null }[]
      >`SELECT * FROM host_verification_challenges
        WHERE id=${body.challenge_id}::uuid AND user_id=${userId}::uuid FOR UPDATE`;
      if (!challenge || challenge.expires_at.getTime() <= Date.now())
        throw new ApiError('HOST_VERIFICATION_CHALLENGE_EXPIRED', 410);
      if (challenge.consumed_at) throw new ApiError('HOST_VERIFICATION_CHALLENGE_USED', 409);
      const [asset] = await tx.$queryRaw<{ status: string }[]>`SELECT status FROM media_assets
        WHERE id=${body.asset_id}::uuid AND user_id=${userId}::uuid AND purpose='HOST_VERIFICATION_VIDEO' FOR UPDATE`;
      if (!asset || asset.status !== 'APPROVED')
        throw new ApiError('HOST_VERIFICATION_ASSET_INVALID', 409);
      const [row] = await tx.$queryRaw<
        VerificationApplication[]
      >`INSERT INTO host_verifications(id,user_id,asset_id,challenge_id)
        VALUES(${uuid()}::uuid,${userId}::uuid,${body.asset_id}::uuid,${body.challenge_id}::uuid) RETURNING *`;
      await tx.$executeRaw`UPDATE host_verification_challenges SET consumed_at=now() WHERE id=${body.challenge_id}::uuid`;
      await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
        VALUES(${uuid()}::uuid,'HOST_VERIFICATION_SUBMITTED',${userId}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'SUCCESS')`;
      return this.submissionView(tx, userId, row);
    });
  }

  private async submissionView(
    tx: Prisma.TransactionClient,
    userId: string,
    row: VerificationApplication,
  ) {
    const [user] = await tx.$queryRaw<UserRecord[]>`SELECT * FROM users WHERE id=${userId}::uuid`;
    return {
      id: row.id,
      status: row.status,
      sla_due_at: row.sla_due_at.toISOString(),
      session: sessionView(await withCurrentLegalConsent(tx, user)),
    };
  }

  async status(user: UserRecord) {
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
      const [account] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${user.id}::uuid FOR SHARE`;
      user = await withCurrentLegalConsent(tx, account);
      assertHostApplicant(user);
      const row = await applicationFor(tx, user.id),
        budget = await submissionBudget(tx, user.id);
      return {
        id: row?.id ?? null,
        status: row?.status ?? 'NONE',
        submitted_at: row?.submitted_at.toISOString() ?? null,
        sla_due_at: row?.sla_due_at.toISOString() ?? null,
        taking_longer: row?.status === 'PENDING' && row.sla_due_at.getTime() < Date.now(),
        reason: row?.reason_code ?? null,
        permanent: row?.permanent ?? budget.permanent,
        can_reapply: (!row || row.status === 'REJECTED') && budget.can_reapply,
        attempts_left_today: budget.attempts_left,
        retry_after: budget.can_reapply ? null : budget.retry_after,
        tutorial_done: user.host_onboarding?.terms_accepted ?? false,
        session: sessionView(user),
      };
    });
  }
}
