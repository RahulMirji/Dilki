import type { Prisma } from '@prisma/client';
import type { UserRecord } from '../../auth/application/ports.js';
import { withHostOnboarding } from '../../verification/application/host-onboarding-state.js';

/** Re-evaluate current terms at every session boundary, including later publications. */
export async function withCurrentLegalConsent(
  db: Pick<Prisma.TransactionClient, '$queryRaw'>,
  user: UserRecord,
): Promise<UserRecord> {
  const [consent] = await db.$queryRaw<{ accepted: boolean }[]>`SELECT EXISTS (
    SELECT 1 FROM legal_acceptances a WHERE a.user_id=${user.id}::uuid AND a.document_id=(
      SELECT id FROM legal_documents WHERE type='terms' AND published_at<=now()
      AND effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY published_at DESC LIMIT 1)
  ) AS accepted`;
  return withHostOnboarding(db, {
    ...user,
    legal_acceptance_required: user.legal_acceptance_required || !consent.accepted,
  });
}
