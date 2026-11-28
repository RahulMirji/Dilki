import { Controller, Get, Inject, Param, ParseUUIDPipe, Query, Req, Res } from '@nestjs/common';
import type { FastifyReply } from 'fastify';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags, ApiProduces } from '@nestjs/swagger';
import { HostFiltersResponse, HostProfileResponse } from './dto/host-profile.response.js';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { ListHostsUseCase } from '../application/list-hosts.use-case.js';
import { GetHostsPresenceRequest, ListHostsRequest } from './dto/list-hosts.request.js';
import {
  GetHomeResponse,
  GetHostsPresenceResponse,
  ListHostsResponse,
} from './dto/list-hosts.response.js';

@ApiTags('discovery')
@ApiBearerAuth()
@Controller()
export class DiscoveryController {
  constructor(@Inject(ListHostsUseCase) private readonly discovery: ListHostsUseCase) {}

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
  ): Promise<GetHostsPresenceResponse> {
    return this.discovery.presence(request.principal.user, query.ids);
  }

  @Get('hosts')
  @ApiOperation({ operationId: 'discoveryListHosts' })
  @ApiOkResponse({ type: ListHostsResponse })
  hosts(
    @Query() query: ListHostsRequest,
    @Req() request: AuthenticatedRequest,
  ): Promise<ListHostsResponse> {
    return this.discovery.hosts(request.principal.user, query, request.headers['accept-language']);
  }

  @Get('hosts/filters')
  @ApiOperation({ operationId: 'discoveryGetFilters' })
  @ApiOkResponse({ type: HostFiltersResponse })
  filters(@Req() request: AuthenticatedRequest) {
    return this.discovery.filters(request.principal.user, request.headers['accept-language']);
  }

  @Get('hosts/:id/photo')
  @ApiOperation({ operationId: 'discoveryGetHostPhoto' })
  @ApiProduces('image/webp')
  @ApiOkResponse({ schema: { type: 'string', format: 'binary' } })
  async photo(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
    @Res() reply: FastifyReply,
  ) {
    const bytes = await this.discovery.image(request.principal.user, id);
    return reply
      .header('Cache-Control', 'private, no-store')
      .header('Content-Type', 'image/webp')
      .header('X-Content-Type-Options', 'nosniff')
      .send(bytes);
  }

  @Get('hosts/:id')
  @ApiOperation({ operationId: 'discoveryGetHostProfile' })
  @ApiOkResponse({ type: HostProfileResponse })
  profile(@Param('id', new ParseUUIDPipe()) id: string, @Req() request: AuthenticatedRequest) {
    return this.discovery.profile(request.principal.user, id, request.headers['accept-language']);
  }
}
