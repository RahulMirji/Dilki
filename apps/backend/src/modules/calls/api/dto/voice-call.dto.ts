import { ApiExtraModels, ApiProperty, ApiPropertyOptional, getSchemaPath } from "@nestjs/swagger";
import { IsBoolean, IsIn, IsOptional, IsUUID } from "class-validator";

export class CreateVoiceCallRequest {
  @ApiPropertyOptional({format:'uuid',deprecated:true,description:'Compatibility hint only. The server selects published pricing for new calls or paid chat blocks.'}) @IsOptional() @IsUUID() pricing_version?:string;
  @ApiProperty({ format: "uuid" }) @IsUUID() host_id!: string;
  @ApiProperty({ enum: ["voice", "video"] }) @IsIn(["voice", "video"]) mode!:
    | "voice"
    | "video";
}
export class CallMediaStateRequest {
 @ApiProperty() @IsBoolean() ready!:boolean;
 @ApiProperty() @IsBoolean() video_ready!:boolean;
}
export class EndVoiceCallRequest {
  @ApiPropertyOptional({
    enum: ["HUNG_UP", "CANCELLED", "DROPPED", "NO_ANSWER"],
    default: "HUNG_UP",
  })
  @IsOptional()
  @IsIn(["HUNG_UP", "CANCELLED", "DROPPED", "NO_ANSWER"])
  reason?: string;
}
export class DeclineVoiceCallRequest {
  @ApiPropertyOptional({ enum: ["DECLINED", "NO_ANSWER"], default: "DECLINED" })
  @IsOptional()
  @IsIn(["DECLINED", "NO_ANSWER"])
  reason?: string;
}
class CallPeerResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
  @ApiProperty() verified!: boolean;
  @ApiProperty({ type: [String] }) languages!: string[];
}
class CallRtcResponse {
  @ApiProperty() url!: string;
  @ApiProperty({
    description:
      "Short-lived mode-scoped token for this participant and room. Never log or cache.",
  })
  token!: string;
  @ApiProperty() identity!: string;
  @ApiProperty() room!: string;
}
export class VideoUpgradeActionRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() upgrade_id!: string;
}
export class VideoUpgradeResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({
    enum: ["PENDING", "ACCEPTED", "DECLINED", "TIMEOUT", "CANCELLED"],
  })
  status!: string;
  @ApiProperty({ type: "integer", nullable: true }) video_rate_per_minute!:
    | number
    | null;
  @ApiProperty({ type: "integer", nullable: true }) host_net_per_minute!:
    | number
    | null;
  @ApiProperty({ type: "integer" }) expires_in_s!: number;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty({ type: "integer" }) requests_left!: number;
}
export class GetVideoUpgradeResponse {
  @ApiProperty({ type: VideoUpgradeResponse }) upgrade!: VideoUpgradeResponse;
}
@ApiExtraModels(VideoUpgradeResponse, CallRtcResponse)
export class VoiceCallResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiPropertyOptional({ type: String, format: "uuid", nullable: true })
  quick_match_attempt_id?: string | null;
  @ApiPropertyOptional({
    type: String,
    enum: ["PREFERRED", "FALLBACK", "ANY", null],
    nullable: true,
  })
  match_result?: string | null;
  @ApiProperty({ enum: ["voice", "video"] }) mode!: string;
  @ApiProperty() can_request_video!: boolean;
  @ApiProperty({ anyOf: [{ $ref: getSchemaPath(VideoUpgradeResponse) }, { type: "null" }] })
  upgrade!: VideoUpgradeResponse | null;
  @ApiProperty({ enum: ["RINGING", "CONNECTING", "ACTIVE", "ENDED"] })
  status!: string;
  @ApiProperty({ type: "integer" }) version!: number;
  @ApiProperty({ enum: ["USER", "HOST"] }) role!: string;
  @ApiProperty({ enum: ["NON_BILLABLE","PAID_TEST"] }) billing_mode!: string;
  @ApiPropertyOptional({type:Object,nullable:true}) billing?:object|null;
  @ApiProperty({ type: CallPeerResponse }) peer!: CallPeerResponse;
  @ApiProperty({ type: "integer", nullable: true }) rate_per_minute!:
    | number
    | null;
  @ApiProperty({ type: "integer", nullable: true }) video_rate_per_minute!:
    | number
    | null;
  @ApiProperty({ type: "integer" }) ring_timeout_s!: number;
  @ApiProperty({ format: "date-time" }) ring_expires_at!: string;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  connect_expires_at!: string | null;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  started_at!: string | null;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  ended_at!: string | null;
  @ApiProperty({ type: String, nullable: true }) end_reason!: string | null;
  @ApiProperty({ type: "integer", minimum: 0 }) duration_seconds!: number;
  @ApiProperty({ format: "date-time" }) server_time!: string;
  @ApiProperty({ anyOf: [{ $ref: getSchemaPath(CallRtcResponse) }, { type: "null" }] })
  rtc!: CallRtcResponse | null;
}
export class GetVoiceCallResponse {
  @ApiProperty({ type: VoiceCallResponse }) call!: VoiceCallResponse;
}
export class ActiveVoiceCallResponse {
  @ApiProperty() enabled!: boolean;
  @ApiProperty({ type: VoiceCallResponse, nullable: true })
  call!: VoiceCallResponse | null;
}

class CallSummaryPeerResponse {
 @ApiProperty({format:'uuid'}) id!:string;
 @ApiProperty() name!:string;
 @ApiProperty({type:String,nullable:true}) photo_url!:string|null;
}
class PaidCallSummary {
 @ApiProperty({format:'uuid'}) call_id!:string;
 @ApiProperty({enum:['USER','HOST']}) role!:string;
 @ApiProperty({type:CallSummaryPeerResponse}) counterpart!:CallSummaryPeerResponse;
 @ApiProperty({type:'integer'}) duration_seconds!:number;
 @ApiProperty({type:'integer',description:'Exact charged subunits; divide by subunits_per_diamond for display.'}) diamonds_spent!:number;
 @ApiProperty() rateable!:boolean;
 @ApiProperty({enum:['NON_BILLABLE','PAID_TEST']}) billing_mode!:string;
 @ApiProperty({enum:['voice','video']}) kind!:string;
 @ApiProperty({type:String,nullable:true}) end_reason!:string|null;
 @ApiProperty({type:'integer'}) subunits_per_diamond!:number;
 @ApiProperty({type:'integer',description:'Exact host accrual in INR paise.'}) earnings_paise!:number;
}
export class PaidCallSummaryResponse {
 @ApiProperty({type:PaidCallSummary}) summary!:PaidCallSummary;
}
