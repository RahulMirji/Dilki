import { Controller, Get, Inject, Query, Req } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { ListHostsUseCase } from '../application/list-hosts.use-case.js';
import {
  GetHostsPresenceRequest,
  ListHostsRequest,
} from './dto/list-hosts.request.js';
import {
  GetHomeResponse,
  GetHostsPresenceResponse,
  ListHostsResponse,
} from './dto/list-hosts.response.js';

@ApiTags('discovery')
@ApiBearerAuth()
@Controller()
export class DiscoveryController {
  constructor(
    @Inject(ListHostsUseCase) private readonly discovery: ListHostsUseCase,
  ) {}

  @Get('home')
  @ApiOperation({ operationId: 'discoveryGetHome' })
  @ApiOkResponse({ type: GetHomeResponse })
  home(@Req() request: AuthenticatedRequest): GetHomeResponse {
    return this.discovery.home(request.principal.user);
  }

  @Get('hosts/presence')
  @ApiOperation({ operationId: 'discoveryGetHostsPresence' })
  @ApiOkResponse({ type: GetHostsPresenceResponse })
  presence(
    @Query() query: GetHostsPresenceRequest,
    @Req() request: AuthenticatedRequest,
  ): GetHostsPresenceResponse {
    return this.discovery.presence(request.principal.user, query.ids);
  }

  @Get('hosts')
  @ApiOperation({ operationId: 'discoveryListHosts' })
  @ApiOkResponse({ type: ListHostsResponse })
  hosts(
    @Query() query: ListHostsRequest,
    @Req() request: AuthenticatedRequest,
  ): ListHostsResponse {
    return this.discovery.hosts(request.principal.user, query);
  }
}
