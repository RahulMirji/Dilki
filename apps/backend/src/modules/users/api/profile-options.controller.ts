import { Controller, Get, Inject, Req, Res } from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import type { FastifyReply } from "fastify";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { GetProfileOptionsUseCase } from "../application/get-profile-options.use-case.js";
import { GetProfileOptionsResponse } from "./dto/get-profile-options.response.js";

@ApiTags("profile")
@ApiBearerAuth()
@Controller("profile")
export class ProfileOptionsController {
  constructor(
    @Inject(GetProfileOptionsUseCase)
    private readonly getOptions: GetProfileOptionsUseCase,
  ) {}

  @Get("options")
  @ApiOperation({
    operationId: "profileGetOptions",
    description:
      "Localized form rules, stable avatar URLs and language/state choices for active signed-in accounts. Referral rules are omitted until supported.",
  })
  @ApiOkResponse({ type: GetProfileOptionsResponse })
  get(
    @Req() request: AuthenticatedRequest,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const { locale, options } = this.getOptions.execute(
      request.headers["accept-language"],
      request.principal.user.gender ?? null,
      request.principal.user.role,
    );
    reply
      .header("Content-Language", locale)
      .header("Vary", "Accept-Language, Origin");
    return options;
  }
}
