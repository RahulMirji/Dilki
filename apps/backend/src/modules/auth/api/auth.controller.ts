import { Body, Controller, Get, HttpCode, Inject, Post, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import type { FastifyRequest } from 'fastify';
import { Public, RestrictedAllowed } from '../../../platform/auth/public-routes.js';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { SendOtpUseCase } from '../application/send-otp.use-case.js';
import { VerifyOtpUseCase } from '../application/verify-otp.use-case.js';
import { RefreshSessionUseCase } from '../application/refresh-session.use-case.js';
import { LogoutUseCase } from '../application/logout.use-case.js';
import { GetSessionUseCase } from '../application/get-session.use-case.js';
import { SendOtpRequest } from './dto/send-otp.request.js';
import { VerifyOtpRequest } from './dto/verify-otp.request.js';
import { LogoutRequest } from './dto/logout.request.js';
import { RefreshRequest } from './dto/refresh.request.js';
import { SendOtpResponse } from './dto/send-otp.response.js';
import { VerifyOtpResponse } from './dto/verify-otp.response.js';
import { TokenResponse } from './dto/refresh-session.response.js';
import { SessionResponse } from './dto/session.response.js';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(
    @Inject(SendOtpUseCase) private readonly sendOtp: SendOtpUseCase,
    @Inject(VerifyOtpUseCase) private readonly verifyOtp: VerifyOtpUseCase,
    @Inject(RefreshSessionUseCase)
    private readonly refreshSession: RefreshSessionUseCase,
    @Inject(LogoutUseCase) private readonly logoutSession: LogoutUseCase,
    @Inject(GetSessionUseCase) private readonly getSession: GetSessionUseCase,
  ) {}
  @Public()
  @Post('otp/send')
  @HttpCode(200)
  @ApiOperation({ operationId: 'authSendOtp' })
  @ApiOkResponse({ type: SendOtpResponse })
  send(@Body() body: SendOtpRequest, @Req() request: FastifyRequest) {
    return this.sendOtp.execute(body.phone, clientContext(request));
  }

  @Public()
  @Post('otp/verify')
  @HttpCode(200)
  @ApiOperation({ operationId: 'authVerifyOtp' })
  @ApiOkResponse({ type: VerifyOtpResponse })
  verify(@Body() body: VerifyOtpRequest, @Req() request: FastifyRequest) {
    return this.verifyOtp.execute(body.phone, body.code, body.device, clientContext(request));
  }

  @Public()
  @Post('refresh')
  @HttpCode(200)
  @ApiOperation({ operationId: 'authRefresh' })
  @ApiOkResponse({ type: TokenResponse })
  refresh(@Body() body: RefreshRequest, @Req() request: FastifyRequest) {
    return this.refreshSession.execute(body.refresh_token, clientContext(request));
  }

  @Public()
  @RestrictedAllowed()
  @Post('logout')
  @HttpCode(204)
  @ApiOperation({
    operationId: 'authLogout',
    description:
      'Supply refresh_token and the matching X-Device-Id to revoke even after access expiry. An empty body requires a valid bearer token for compatibility. Refresh-token logout is idempotent.',
  })
  @ApiNoContentResponse()
  async logout(@Body() body: LogoutRequest, @Req() request: AuthenticatedRequest) {
    if (body.refresh_token) {
      await this.logoutSession.byRefresh(body.refresh_token, clientContext(request));
      return;
    }
    await this.logoutSession.execute(
      request.principal.session,
      request.principal.user,
      clientContext(request),
    );
  }

  @RestrictedAllowed()
  @Get('session')
  @ApiBearerAuth()
  @ApiOperation({ operationId: 'authGetSession' })
  @ApiOkResponse({ type: SessionResponse })
  session(@Req() request: AuthenticatedRequest) {
    return this.getSession.execute(request.principal.user);
  }
}
