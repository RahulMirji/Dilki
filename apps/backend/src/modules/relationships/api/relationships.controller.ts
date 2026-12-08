import {
  Controller,
  Delete,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Put,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { RelationshipsService } from "../application/relationships.service.js";

@ApiTags("relationships")
@ApiBearerAuth()
@Controller("hosts")
export class RelationshipsController {
  constructor(
    @Inject(RelationshipsService)
    private readonly relationships: RelationshipsService,
  ) {}
  @Put(":id/favorite")
  @HttpCode(204)
  @ApiOperation({ operationId: "hostsFavorite" })
  @ApiNoContentResponse()
  async favorite(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    await this.relationships.set(req.principal.user, id, true);
  }
  @Delete(":id/favorite")
  @HttpCode(204)
  @ApiOperation({ operationId: "hostsUnfavorite" })
  @ApiNoContentResponse()
  async unfavorite(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    await this.relationships.set(req.principal.user, id, false);
  }
}
