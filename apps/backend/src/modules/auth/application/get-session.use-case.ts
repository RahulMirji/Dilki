import { Injectable } from "@nestjs/common";
import type { UserRecord } from "./ports.js";

export function sessionView(user: UserRecord) {
  return {
    account_id: user.id,
    status: user.status,
    role: user.role,
    ...(user.intended_role ? { intended_role: user.intended_role } : {}),
    onboarding_step: user.onboarding_step,
    ...(user.host_onboarding ? { host_onboarding: user.host_onboarding } : {}),
    legal_acceptance_required: user.legal_acceptance_required,
    strike_pending: user.strike_pending,
    restriction: user.restriction,
    deletion: user.deletion,
  };
}

@Injectable()
export class GetSessionUseCase {
  execute(user: UserRecord) {
    return {
      user: {
        id: user.id,
        nickname: user.nickname,
        avatar_url: user.avatar_url,
      },
      session: sessionView(user),
    };
  }
}
