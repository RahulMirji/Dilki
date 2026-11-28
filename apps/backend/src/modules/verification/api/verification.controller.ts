import { Body, Controller, Get, Inject, Post, Query, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { assertHostApplicant } from '../application/host-account.js';
import { VerificationService } from '../application/verification.service.js';
import { scriptLanguages } from '../domain/verification-policy.js';
import { preferredLanguage } from '../../../platform/http/accept-language.js';
import {
  HostVerificationStatusResponse,
  ScriptLanguagesResponse,
  SubmitHostVerificationRequest,
  SubmitHostVerificationResponse,
  VerificationChallengeRequest,
  VerificationChallengeResponse,
} from './dto/host-verification.dto.js';

@ApiTags('host-verification')
@ApiBearerAuth()
@Controller()
export class VerificationController {
  constructor(@Inject(VerificationService) private readonly verification: VerificationService) {}
  @Get('verification/script-languages')
  @ApiOperation({ operationId: 'verificationScriptLanguages' })
  @ApiOkResponse({ type: ScriptLanguagesResponse })
  languages(@Req() req: AuthenticatedRequest) {
    assertHostApplicant(req.principal.user);
    return {
      options: scriptLanguages,
      default: preferredLanguage(
        req.headers['accept-language'],
        ['en', 'hi', 'kn', 'ta', 'te'],
        'en',
      ),
    };
  }
  @Get('verification/challenge')
  @ApiOperation({ operationId: 'verificationChallenge' })
  @ApiOkResponse({ type: VerificationChallengeResponse })
  challenge(@Query() query: VerificationChallengeRequest, @Req() req: AuthenticatedRequest) {
    return this.verification.challenge(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      query.language,
    );
  }
  @Post('host/verification')
  @ApiOperation({ operationId: 'hostSubmitVerification' })
  @ApiCreatedResponse({ type: SubmitHostVerificationResponse })
  submit(@Body() body: SubmitHostVerificationRequest, @Req() req: AuthenticatedRequest) {
    return this.verification.submit(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      body,
    );
  }
  @Get('host/verification/status')
  @ApiOperation({ operationId: 'hostVerificationStatus' })
  @ApiOkResponse({ type: HostVerificationStatusResponse })
  status(@Req() req: AuthenticatedRequest) {
    return this.verification.status(req.principal.user);
  }
}
