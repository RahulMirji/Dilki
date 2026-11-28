import type { Prisma } from '@prisma/client';
import type { ClientContext, SessionRecord, UserRecord } from '../../auth/application/ports.js';
import { withCurrentLegalConsent } from '../../legal/infrastructure/current-consent.js';
import { bindMediaOwner } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';

export function assertHostApplicant(user: UserRecord) {
  if (user.legal_acceptance_required) throw new ApiError('LEGAL_ACCEPTANCE_REQUIRED', 403);
  if (
    user.status !== 'ACTIVE' ||
    user.gender !== 'FEMALE' ||
    !user.profile_completed_at ||
    (user.intended_role !== 'HOST' && user.role !== 'HOST') ||
    !['HOST_VERIFICATION', 'DONE'].includes(user.onboarding_step)
  )
    throw new ApiError('USER_ONBOARDING_STATE_INVALID', 409);
}

/** Same publication, account, session lock order as the existing onboarding writes. */
export async function lockHostAccount(
  tx: Prisma.TransactionClient,
  userId: string,
  sessionId: string,
  ctx: ClientContext,
) {
  await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
  const [user] = await tx.$queryRaw<
    UserRecord[]
  >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
  const [session] = await tx.$queryRaw<
    SessionRecord[]
  >`SELECT * FROM sessions WHERE id=${sessionId}::uuid
    AND user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid AND revoked_at IS NULL AND expires_at>now() FOR UPDATE`;
  if (!user || !session) throw new ApiError('AUTH_UNAUTHENTICATED', 401);
  const current = await withCurrentLegalConsent(tx, user);
  assertHostApplicant(current);
  await bindMediaOwner(tx, userId);
  return current;
}
