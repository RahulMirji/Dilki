import { Body, Controller, Get, HttpCode, Inject, Post, Query, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { HostCallHistoryService } from '../../calls/application/host-call-history.service.js';
import { HostCallsQuery, HostCallHistoryResponse } from '../../calls/api/dto/host-call-history.dto.js';
import { HostOnboardingService } from '../application/host-onboarding.service.js';
import {
  AcceptHostTermsRequest,
  HostAvailabilityResponse,
  HostLanguagesResponse,
  HostSessionResponse,
  HostStatsResponse,
  HostTutorialResponse,
  SetHostAvailabilityRequest,
  SetHostLanguagesRequest,
} from './dto/host-onboarding.dto.js';
@ApiTags('host-onboarding')
@ApiBearerAuth()
@Controller('host')
export class HostsController {
  constructor(@Inject(HostOnboardingService) private readonly hosts: HostOnboardingService,
    @Inject(HostCallHistoryService) private readonly history: HostCallHistoryService) {}
  @Get('languages')
  @ApiOperation({ operationId: 'hostGetLanguages' })
  @ApiOkResponse({ type: HostLanguagesResponse })
  languages(@Req() req: AuthenticatedRequest) {
    return this.hosts.languages(req.principal.user, req.headers['accept-language']);
  }
  @Post('languages')
  @HttpCode(200)
  @ApiOperation({ operationId: 'hostSetLanguages' })
  @ApiOkResponse({ type: HostSessionResponse })
  saveLanguages(@Body() body: SetHostLanguagesRequest, @Req() req: AuthenticatedRequest) {
    return this.hosts.saveLanguages(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      body.languages,
    );
  }
  @Get('tutorial')
  @ApiOperation({ operationId: 'hostGetTutorial' })
  @ApiOkResponse({ type: HostTutorialResponse })
  tutorial(@Req() req: AuthenticatedRequest) {
    return this.hosts.tutorial(req.principal.user, req.headers['accept-language']);
  }
  @Post('terms/accept')
  @HttpCode(200)
  @ApiOperation({ operationId: 'hostAcceptTerms' })
  @ApiOkResponse({ type: HostSessionResponse })
  accept(@Body() body: AcceptHostTermsRequest, @Req() req: AuthenticatedRequest) {
    return this.hosts.accept(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      body.version,
    );
  }
  @Get('availability')
  @ApiOperation({ operationId: 'hostGetAvailability' })
  @ApiOkResponse({ type: HostAvailabilityResponse })
  availability(@Req() req: AuthenticatedRequest) {
    return this.hosts.availability(req.principal.user, req.headers['accept-language'], clientContext(req).deviceId);
  }
  @Post('availability')
  @HttpCode(200)
  @ApiOperation({ operationId: 'hostSetAvailability' })
  @ApiOkResponse({ type: HostAvailabilityResponse })
  setAvailability(@Body() body: SetHostAvailabilityRequest, @Req() req: AuthenticatedRequest) {
    return this.hosts.setAvailability(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      body,
    );
  }
  @Get('calls')
  @ApiOperation({ operationId: 'hostListCalls' })
  @ApiOkResponse({ type: HostCallHistoryResponse })
  calls(@Req() req: AuthenticatedRequest, @Query() query: HostCallsQuery) {
    return this.history.list(req.principal.user, query);
  }
  @Get('stats')
  @ApiOperation({ operationId: 'hostGetStats' })
  @ApiOkResponse({ type: HostStatsResponse })
  stats(@Req() req: AuthenticatedRequest) {
    return this.hosts.stats(req.principal.user);
  }
}
