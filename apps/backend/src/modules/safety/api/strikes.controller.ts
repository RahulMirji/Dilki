import {
  Controller,
  Get,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiExtraModels,
  ApiOkResponse,
  ApiOperation,
  ApiProperty,
  ApiTags,
} from "@nestjs/swagger";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { RestrictedAllowed } from "../../../platform/auth/public-routes.js";
import { SessionStateResponse } from "../../auth/api/dto/session.response.js";
import { StrikesService } from "../application/strikes.service.js";
class ConsequenceResponse {
  @ApiProperty({ enum: ["NONE"] }) code!: string;
}
class PendingStrikeResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["WARNING"] }) level!: string;
  @ApiProperty({
    enum: ["INAPPROPRIATE_CONTENT", "HARASSMENT", "FRAUD", "IMPERSONATION"],
  })
  violation!: string;
  @ApiProperty({ format: "date-time" }) call_at!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty({ type: ConsequenceResponse }) consequence!: ConsequenceResponse;
  @ApiProperty({ type: String, nullable: true }) thumbnail_url!: string | null;
}
class PendingResponse {
  @ApiProperty({
    oneOf: [
      { $ref: "#/components/schemas/PendingStrikeResponse" },
      { type: "null" },
    ],
  })
  strike!: PendingStrikeResponse | null;
}
class AckResponse {
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
@ApiTags("safety")
@ApiExtraModels(PendingStrikeResponse)
@ApiBearerAuth()
@RestrictedAllowed()
@Controller("strikes")
export class StrikesController {
  constructor(
    @Inject(StrikesService) private readonly strikes: StrikesService,
  ) {}
  @Get("pending")
  @ApiOperation({ operationId: "strikesGetPending" })
  @ApiOkResponse({ type: PendingResponse })
  pending(@Req() req: AuthenticatedRequest) {
    return this.strikes.pending(req.principal.user.id);
  }
  @Post(":id/ack")
  @HttpCode(200)
  @ApiOperation({ operationId: "strikesAcknowledge" })
  @ApiOkResponse({ type: AckResponse })
  acknowledge(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.strikes.acknowledge(req.principal.user.id, id);
  }
}
