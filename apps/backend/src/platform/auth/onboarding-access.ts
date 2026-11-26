import type { UserRecord } from '../../modules/auth/application/ports.js';
import { ApiError } from '../http/api-exception.filter.js';

/** Enforce legal consent and completed/guest onboarding on post-onboarding read endpoints. */
export function assertPostOnboardingAccess(user: UserRecord) {
  if (user.legal_acceptance_required)
    throw new ApiError('LEGAL_ACCEPTANCE_REQUIRED', 403);
  if (
    !['DONE', 'HOST_VERIFICATION'].includes(user.onboarding_step) ||
    !user.profile_completed_at
  )
    throw new ApiError('USER_ONBOARDING_STATE_INVALID', 409);
}
