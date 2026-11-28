import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiProduces,
  ApiTags,
} from "@nestjs/swagger";
import type { FastifyReply } from "fastify";
import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import {
  AdminArea,
  AdminSessionGuard,
  type AdminRequest,
} from "../../../admin-access/index.js";
import { AdminVerificationService } from "../../application/admin/admin-verification.service.js";
import { videoRange } from "../../application/admin/video-range.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
import {
  AdminListVerificationsRequest,
  AdminDecideVerificationRequest,
  AdminVerificationListResponse,
  AdminDashboardResponse,
  AdminVerificationResponse,
  AdminVerificationDecisionResponse,
} from "./dto/admin-verification.dto.js";

@AdminArea()
@UseGuards(AdminSessionGuard)
@ApiBearerAuth()
@ApiTags("admin-verification")
@Controller("admin/v1")
export class AdminVerificationController {
  constructor(
    @Inject(AdminVerificationService)
    private readonly verification: AdminVerificationService,
  ) {}
  @Get("dashboard")
  @ApiOperation({ operationId: "adminDashboard" })
  @ApiOkResponse({ type: AdminDashboardResponse })
  dashboard() {
    return this.verification.dashboard();
  }
  @Get("verifications")
  @ApiOperation({ operationId: "adminListVerifications" })
  @ApiOkResponse({ type: AdminVerificationListResponse })
  list(@Query() query: AdminListVerificationsRequest) {
    return this.verification.list(query);
  }
  @Get("verifications/:id")
  @ApiOperation({ operationId: "adminGetVerification" })
  @ApiOkResponse({ type: AdminVerificationResponse })
  get(@Param("id", new ParseUUIDPipe()) id: string, @Req() req: AdminRequest) {
    return this.verification.get(id, req.admin.id);
  }
  @Post("verifications/:id/decision")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminDecideVerification" })
  @ApiOkResponse({ type: AdminVerificationDecisionResponse })
  decide(
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: AdminDecideVerificationRequest,
    @Req() req: AdminRequest,
  ) {
    return this.verification.decide(id, req.admin.id, body);
  }
  @Get("verifications/:id/video")
  @ApiOperation({ operationId: "adminLocalVerificationVideo" })
  @ApiProduces("video/mp4")
  @ApiOkResponse({ schema: { type: "string", format: "binary" } })
  async video(
    @Param("id", new ParseUUIDPipe()) id: string,
    @Req() req: AdminRequest,
    @Res() reply: FastifyReply,
  ) {
    const path = await this.verification.localVideo(id, req.admin.id);
    let size: number;
    try {
      size = (await stat(path)).size;
    } catch {
      throw new ApiError("ADMIN_VERIFICATION_MEDIA_UNAVAILABLE", 404);
    }
    if (!size) throw new ApiError("ADMIN_VERIFICATION_MEDIA_UNAVAILABLE", 404);
    reply
      .header("Accept-Ranges", "bytes")
      .header("Cache-Control", "private, no-store");
    let range: ReturnType<typeof videoRange>;
    try {
      range = videoRange(req.headers.range, size);
    } catch {
      return reply.code(416).header("Content-Range", `bytes */${size}`).send();
    }
    reply
      .type("video/mp4")
      .header("Content-Length", range.end - range.start + 1);
    if (range.partial)
      reply
        .code(206)
        .header("Content-Range", `bytes ${range.start}-${range.end}/${size}`);
    return reply.send(
      createReadStream(path, { start: range.start, end: range.end }),
    );
  }
}
