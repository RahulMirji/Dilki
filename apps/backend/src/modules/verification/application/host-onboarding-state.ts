import type { Prisma } from '@prisma/client';
import type { UserRecord } from '../../auth/application/ports.js';

export const hostStages = [
  'METHOD',
  'LANGUAGES',
  'PENDING',
  'APPROVED',
  'REJECTED',
  'TERMS',
  'ACTIVE',
] as const;
export type HostStage = (typeof hostStages)[number];
export interface HostOnboardingState {
  stage: HostStage;
  application_id: string | null;
  verification_status: string;
  languages_confirmed: boolean;
  terms_accepted: boolean;
}

/** Derived from durable review, language and consent evidence; never trusted from client input. */
export async function withHostOnboarding(
  db: Pick<Prisma.TransactionClient, '$queryRaw'>,
  user: UserRecord,
): Promise<UserRecord> {
  if (!user.profile_completed_at || (user.intended_role !== 'HOST' && user.role !== 'HOST'))
    return user;
  const [row] = await db.$queryRaw<
    {
      id: string | null;
      status: string | null;
      languages_confirmed: boolean;
      terms_accepted: boolean;
    }[]
  >`SELECT v.id,v.status,
    COALESCE(p.languages_confirmed_at IS NOT NULL AND cardinality(p.languages)>0,false) AS languages_confirmed,
    EXISTS (SELECT 1 FROM legal_acceptances a WHERE a.user_id=u.id AND a.document_id=(
      SELECT id FROM legal_documents WHERE type='host_terms' AND published_at<=now()
      AND effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY published_at DESC LIMIT 1)) AS terms_accepted
    FROM users u LEFT JOIN host_profiles p ON p.user_id=u.id
    LEFT JOIN LATERAL (SELECT id,status FROM host_verifications WHERE user_id=u.id ORDER BY submitted_at DESC,id DESC LIMIT 1) v ON true
    WHERE u.id=${user.id}::uuid`;
  const status = row?.status ?? 'NONE';
  const languages = row?.languages_confirmed ?? false;
  const terms = row?.terms_accepted ?? false;
  const stage: HostStage =
    status === 'NONE'
      ? 'METHOD'
      : status === 'REJECTED'
        ? 'REJECTED'
        : !languages
          ? 'LANGUAGES'
          : status === 'PENDING'
            ? 'PENDING'
            : !terms
              ? user.role === 'HOST'
                ? 'TERMS'
                : 'APPROVED'
              : user.role === 'HOST' && user.onboarding_step === 'DONE'
                ? 'ACTIVE'
                : 'APPROVED';
  return {
    ...user,
    host_onboarding: {
      stage,
      application_id: row?.id ?? null,
      verification_status: status,
      languages_confirmed: languages,
      terms_accepted: terms,
    },
  };
}
