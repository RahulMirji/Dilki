import { Controller, Get, Inject, Query, Req } from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { HostEarningsService } from "../application/host-earnings.service.js";
import {
  HostEarningsQuery,
  HostEarningsResponse,
} from "./dto/host-earnings.dto.js";

@ApiTags("wallet")
@ApiBearerAuth()
@Controller("host")
export class HostEarningsController {
  constructor(
    @Inject(HostEarningsService) private readonly earnings: HostEarningsService,
  ) {}

  @Get("earnings")
  @ApiOperation({ operationId: "hostListEarnings" })
  @ApiOkResponse({ type: HostEarningsResponse })
  list(
    @Req() request: AuthenticatedRequest,
    @Query() query: HostEarningsQuery,
  ) {
    return this.earnings.list(request.principal.user, query);
  }
}
