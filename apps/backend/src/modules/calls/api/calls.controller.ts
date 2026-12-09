import { CallRatingsService } from '../application/call-ratings.service.js';
import { CallRatingRequest } from './dto/call-rating.request.js';
import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  Res,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiHeader,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
  ApiProduces,
} from "@nestjs/swagger";
import type { FastifyReply } from "fastify";
import { isUUID } from "class-validator";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { type AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { QuickMatchService } from "../application/quick-match.service.js";
import { QuickMatchRequest, QuickMatchResponse, QuickMatchCancelledResponse } from "./dto/quick-match.dto.js";
import { CallsService } from "../application/calls.service.js";
import {
  ActiveVoiceCallResponse,
  VideoUpgradeActionRequest,
  GetVideoUpgradeResponse,
  CreateVoiceCallRequest,
  DeclineVoiceCallRequest,
  EndVoiceCallRequest,
  GetVoiceCallResponse,
  CallMediaStateRequest,
  PaidCallSummaryResponse,
} from "./dto/voice-call.dto.js";

@ApiTags("calls")
@ApiBearerAuth()
@Controller("calls")
export class CallsController {
  constructor(
    @Inject(CallRatingsService) private readonly ratings:CallRatingsService,@Inject(CallsService) private readonly calls: CallsService,
    @Inject(QuickMatchService) private readonly matching: QuickMatchService) {}
  private actor(req: AuthenticatedRequest) {
    return {
      userId: req.principal.user.id,
      sessionId: req.principal.session.id,
      deviceId: req.principal.session.device_id,
    };
  }
  @Post()
  @HttpCode(200)
  @ApiOperation({
    operationId: "callsCreate",
    summary:
      "Start an allowlisted local/test non-billable foreground audio/video call",
  })
  @ApiHeader({
    name: "Idempotency-Key",
    required: true,
    schema: { type: "string", format: "uuid" },
  })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  create(
    @Req() req: AuthenticatedRequest,
    @Body() body: CreateVoiceCallRequest,
    @Headers("idempotency-key") key: string,
  ) {
    if (typeof key !== "string" || !isUUID(key))
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.calls.create(
      {...this.actor(req),pricingVersion:body.pricing_version},
      body.host_id.toLowerCase(),
      key.toLowerCase(),
      body.mode,
    );
  }
  @Post("quick-match")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsQuickMatch", summary: "Select an available host, prefer requested languages, and reserve a real call" })
  @ApiHeader({ name: "Idempotency-Key", required: true, schema: { type: "string", format: "uuid" } })
  @ApiOkResponse({ type: QuickMatchResponse })
  quickMatch(@Req() req: AuthenticatedRequest, @Body() body: QuickMatchRequest,
    @Headers("idempotency-key") key: string) {
    if (typeof key !== "string" || !isUUID(key)) throw new ApiError("VALIDATION_FAILED", 422);
    return this.matching.start({...this.actor(req),pricingVersion:body.pricing_version}, key.toLowerCase(), body.mode, body.languages ?? []);
  }
  @Post("quick-match/:attempt/cancel")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsCancelQuickMatch", summary: "Cancel an owned attempt, including a start whose response was lost" })
  @ApiOkResponse({ type: QuickMatchCancelledResponse })
  cancelQuickMatch(@Req() req: AuthenticatedRequest, @Param("attempt", new ParseUUIDPipe()) id: string) {
    return this.matching.cancel(this.actor(req), id.toLowerCase());
  }
  @Post(':id/rating') @HttpCode(204) @ApiOperation({operationId:'callsSubmitRating'}) @ApiNoContentResponse()
  async rate(@Req() req:AuthenticatedRequest,@Param('id',new ParseUUIDPipe()) id:string,@Body() body:CallRatingRequest){await this.ratings.rate(req.principal.user,id,body);}
  @Get("active")
  @ApiOperation({
    operationId: "callsActive",
    summary:
      "Foreground discovery and authoritative recovery; no background delivery",
  })
  @ApiOkResponse({ type: ActiveVoiceCallResponse })
  active(@Req() req: AuthenticatedRequest) {
    return this.calls.active(this.actor(req));
  }
  @Post(':id/media-state') @HttpCode(200) @ApiOperation({operationId:'callsMediaState'}) @ApiOkResponse({type:GetVoiceCallResponse})
  mediaState(@Req() req:AuthenticatedRequest,@Param('id',new ParseUUIDPipe()) id:string,@Body() body:CallMediaStateRequest){
    return this.calls.mediaState(this.actor(req),id,body.ready,body.video_ready);
  }
  @Get(':id/summary') @ApiOperation({operationId:'callsGetPaidSummary'}) @ApiOkResponse({type:PaidCallSummaryResponse})
  summary(@Req() req:AuthenticatedRequest,@Param('id',new ParseUUIDPipe()) id:string){return this.calls.summary(this.actor(req),id);}
  @Get(":id")
  @ApiOperation({ operationId: "callsGet" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  get(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.calls.get(this.actor(req), id.toLowerCase());
  }
  @Get(":id/peer-photo")
  @ApiOperation({
    operationId: "callsGetPeerPhoto",
    summary: "Approved peer avatar for the owning call participants",
  })
  @ApiProduces("image/webp")
  @ApiOkResponse({ schema: { type: "string", format: "binary" } })
  async peerPhoto(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Res() reply: FastifyReply,
  ) {
    const bytes = await this.calls.peerPhoto(this.actor(req), id.toLowerCase());
    return reply
      .header("Cache-Control", "private, no-store")
      .header("Content-Type", "image/webp")
      .header("X-Content-Type-Options", "nosniff")
      .send(bytes);
  }
  @Post(":id/accept")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsAccept" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  accept(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.calls.action(
      this.actor(req),
      id.toLowerCase(),
      "accept",
      "HUNG_UP",
    );
  }
  @Post(":id/decline")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsDecline" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  decline(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: DeclineVoiceCallRequest,
  ) {
    return this.calls.action(
      this.actor(req),
      id.toLowerCase(),
      "decline",
      body.reason ?? "DECLINED",
    );
  }
  @Post(":id/end")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsEnd" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  end(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: EndVoiceCallRequest,
  ) {
    return this.calls.action(
      this.actor(req),
      id.toLowerCase(),
      "end",
      body.reason ?? "HUNG_UP",
    );
  }
  @Post(":id/upgrade-video")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsRequestVideo" })
  @ApiHeader({
    name: "Idempotency-Key",
    required: true,
    schema: { type: "string", format: "uuid" },
  })
  @ApiOkResponse({ type: GetVideoUpgradeResponse })
  requestVideo(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Headers("idempotency-key") key: string,
  ) {
    if (typeof key !== "string" || !isUUID(key))
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.calls.requestVideo(
      this.actor(req),
      id.toLowerCase(),
      key.toLowerCase(),
    );
  }
  @Post(":id/upgrade-video/accept")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsAcceptVideo" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  acceptVideo(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: VideoUpgradeActionRequest,
  ) {
    return this.calls.answerVideo(
      this.actor(req),
      id.toLowerCase(),
      body.upgrade_id.toLowerCase(),
      "accept",
    );
  }
  @Post(":id/upgrade-video/decline")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsDeclineVideo" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  declineVideo(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: VideoUpgradeActionRequest,
  ) {
    return this.calls.answerVideo(
      this.actor(req),
      id.toLowerCase(),
      body.upgrade_id.toLowerCase(),
      "decline",
    );
  }
  @Post(":id/upgrade-video/cancel")
  @HttpCode(200)
  @ApiOperation({ operationId: "callsCancelVideo" })
  @ApiOkResponse({ type: GetVoiceCallResponse })
  cancelVideo(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: VideoUpgradeActionRequest,
  ) {
    return this.calls.answerVideo(
      this.actor(req),
      id.toLowerCase(),
      body.upgrade_id.toLowerCase(),
      "cancel",
    );
  }
}
