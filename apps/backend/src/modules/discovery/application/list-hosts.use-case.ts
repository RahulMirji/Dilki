import { Injectable } from '@nestjs/common';
import { assertPostOnboardingAccess } from '../../../platform/auth/onboarding-access.js';
import type { UserRecord } from '../../auth/application/ports.js';
import type { ListHostsRequest } from '../api/dto/list-hosts.request.js';
import type {
  GetHomeResponse,
  GetHostsPresenceResponse,
  ListHostsResponse,
} from '../api/dto/list-hosts.response.js';

@Injectable()
export class ListHostsUseCase {
  home(user: UserRecord): GetHomeResponse {
    assertPostOnboardingAccess(user);
    return {
      balance: 0,
      me: {
        nickname: user.nickname ?? '',
        avatar_url: user.avatar_url,
      },
      banners: [],
      categories: ['POPULAR', 'NEW', 'VIDEO', 'AUDIO'],
      host_verification_pending:
        user.role === 'USER' &&
        user.intended_role === 'HOST' &&
        user.onboarding_step === 'HOST_VERIFICATION',
    };
  }

  hosts(user: UserRecord, query: ListHostsRequest): ListHostsResponse {
    assertPostOnboardingAccess(user);
    return {
      ...(query.cursor ? {} : { featured: [] }),
      items: [],
      next_cursor: null,
    };
  }

  presence(user: UserRecord, _ids?: string): GetHostsPresenceResponse {
    assertPostOnboardingAccess(user);
    return { presence: {} };
  }
}
