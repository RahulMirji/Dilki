import { Controller, Get, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { assertPostOnboardingAccess } from '../../../platform/auth/onboarding-access.js';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { GetWalletOfferResponse } from './dto/get-wallet-offer.response.js';

@ApiTags('wallet')
@ApiBearerAuth()
@Controller('wallet')
export class WalletController {
  @Get('offer')
  @ApiOperation({ operationId: 'walletGetOffer' })
  @ApiOkResponse({ type: GetWalletOfferResponse })
  offer(@Req() request: AuthenticatedRequest): GetWalletOfferResponse {
    assertPostOnboardingAccess(request.principal.user);
    return { offer: null };
  }
}
