import { Body, Controller, Get, Inject, Put, Query, Req } from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { GetHostLeaderboardUseCase } from "../application/get-host-leaderboard.use-case.js";
import {
  GetHostLeaderboardRequest,
  SetLeaderboardVisibilityRequest,
} from "./dto/get-host-leaderboard.request.js";
import {
  GetHostLeaderboardResponse,
  LeaderboardVisibilityResponse,
} from "./dto/get-host-leaderboard.response.js";
@ApiTags("leaderboard")
@ApiBearerAuth()
@Controller("host/leaderboard")
export class LeaderboardController {
  constructor(
    @Inject(GetHostLeaderboardUseCase)
    private readonly board: GetHostLeaderboardUseCase,
  ) {}
  @Get()
  @ApiOperation({ operationId: "hostGetLeaderboard" })
  @ApiOkResponse({ type: GetHostLeaderboardResponse })
  get(
    @Req() req: AuthenticatedRequest,
    @Query() query: GetHostLeaderboardRequest,
  ) {
    return this.board.execute(req.principal.user, query.period ?? "DAILY");
  }
  @Put("visibility")
  @ApiOperation({ operationId: "hostSetLeaderboardVisibility" })
  @ApiOkResponse({ type: LeaderboardVisibilityResponse })
  visibility(
    @Req() req: AuthenticatedRequest,
    @Body() body: SetLeaderboardVisibilityRequest,
  ) {
    return this.board.setVisibility(req.principal.user, body.visible);
  }
}
