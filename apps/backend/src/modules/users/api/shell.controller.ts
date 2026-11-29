import { Controller, Get, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { assertPostOnboardingAccess } from '../../../platform/auth/onboarding-access.js';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { GetShellSummaryResponse } from './dto/get-shell-summary.response.js';

@ApiTags('shell')
@ApiBearerAuth()
@Controller('shell')
export class ShellController {
  @Get('summary')
  @ApiOperation({ operationId: 'shellGetSummary' })
  @ApiOkResponse({ type: GetShellSummaryResponse })
  summary(@Req() request: AuthenticatedRequest): GetShellSummaryResponse {
    const user = request.principal.user;
    assertPostOnboardingAccess(user);
    const approvedHost =
      user.role === 'HOST' && user.onboarding_step === 'DONE';
    return {
      nickname: user.nickname ?? '',
      public_id: user.public_id ?? '',
      host_id: approvedHost ? user.id : null,
      avatar_url: user.avatar_url,
      diamond_balance: 0,
      available_earnings: null,
      is_approved_host: approvedHost,
      unread_chats: 0,
    };
  }
}
