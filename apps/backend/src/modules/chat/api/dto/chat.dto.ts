import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsBoolean,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  MinLength,
} from "class-validator";

export class OpenChatRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() host_id!: string;
}
export class SendTextRequest {
  @ApiPropertyOptional({format:'uuid',deprecated:true,description:'Compatibility hint only. The server selects published pricing for new calls or paid chat blocks.'}) @IsOptional() @IsUUID() pricing_version?:string;
  @ApiProperty({ format: "uuid" }) @IsUUID() client_msg_id!: string;
  @ApiProperty({ maxLength: 2000 })
  @IsString()
  @MinLength(1)
  @MaxLength(4000)
  text!: string;
}
export class ChatPageQuery {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(160)
  cursor?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(100) q?: string;
}
export class UpdateThreadRequest {
  @ApiPropertyOptional({ enum: ["off", "1h", "8h", "1w", "always"] })
  @IsOptional()
  @IsIn(["off", "1h", "8h", "1w", "always"])
  mute?: string;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() clear?: boolean;
}
export class ChatReceiptRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() up_to_message_id!: string;
}
export class ChatPreferencesRequest {
  @ApiProperty() @IsBoolean() accept_new_requests!: boolean;
}
export class ChatPreferencesResponse {
  @ApiProperty() accept_new_requests!: boolean;
}
export class ChatPeerResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() name!: string;
  @ApiProperty() online!: boolean;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
}
export class ChatMetaResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["USER", "HOST"] }) viewer_role!: string;
  @ApiProperty({
    enum: ["OPEN", "REQUEST_PENDING", "HOST_NOT_ACCEPTING", "BLOCKED"],
  })
  state!: string;
  @ApiProperty({ type: ChatPeerResponse }) peer!: ChatPeerResponse;
  @ApiProperty() muted!: boolean;
  @ApiProperty({ enum: ["FREE_TEST","PAID_TEST"] }) billing_mode!: string;
  @ApiPropertyOptional({format:'uuid'}) pricing_version?:string;
  @ApiPropertyOptional({type:Object}) quota?:object;
  @ApiPropertyOptional({type:'integer'}) balance?:number;
  @ApiPropertyOptional({type:'integer'}) subunits_per_diamond?:number;
  @ApiPropertyOptional() can_send_intro?:boolean;
  @ApiProperty() can_unblock!: boolean;
}
export class ChatMessageResponse {
  @ApiProperty({pattern:'^[1-9][0-9]*$'}) sequence!:string;
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "uuid" }) client_msg_id!: string;
  @ApiProperty() from_me!: boolean;
  @ApiProperty() text!: string;
  @ApiProperty() masked!: boolean;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ enum: ["SENT", "DELIVERED", "READ"] }) status!: string;
}
export class ChatMessagesResponse {
  @ApiProperty({ type: ChatMetaResponse }) chat!: ChatMetaResponse;
  @ApiProperty({ type: [ChatMessageResponse] }) items!: ChatMessageResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
export class SendTextResponse {
  @ApiProperty({ type: ChatMetaResponse }) chat!: ChatMetaResponse;
  @ApiProperty({ type: ChatMessageResponse }) message!: ChatMessageResponse;
}
export class OpenChatResponse {
  @ApiProperty({ format: "uuid" }) chat_id!: string;
  @ApiProperty({ type: ChatMetaResponse }) chat!: ChatMetaResponse;
}
export class ThreadUpdatedResponse {
  @ApiProperty({ type: ChatMetaResponse }) chat!: ChatMetaResponse;
}
export class ChatIdResponse {
  @ApiProperty({ format: "uuid" }) chat_id!: string;
}
export class ChatOkResponse {
  @ApiProperty() ok!: boolean;
}
export class InboxPeerResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() name!: string;
  @ApiProperty() verified!: boolean;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
}
export class PreviewResponse {
  @ApiProperty() text!: string;
  @ApiProperty({ format: "date-time" }) at!: string;
}
export class InboxItemResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ type: InboxPeerResponse }) peer!: InboxPeerResponse;
  @ApiProperty({ type: PreviewResponse, nullable: true })
  last_message!: PreviewResponse | null;
  @ApiProperty({ type: "integer", minimum: 0 }) unread_count!: number;
  @ApiProperty() typing!: boolean;
  @ApiProperty() muted!: boolean;
}
export class InboxResponse {
  @ApiProperty({ type: [InboxItemResponse] }) items!: InboxItemResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
export class RequestItemResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ type: InboxPeerResponse }) user!: InboxPeerResponse;
  @ApiProperty({ type: "integer", nullable: true }) recharged_tier!:
    | number
    | null;
  @ApiProperty() new_user!: boolean;
  @ApiProperty() preview!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
}
export class ChatRequestsResponse {
  @ApiProperty({ type: [RequestItemResponse] }) items!: RequestItemResponse[];
  @ApiProperty({ type: "integer" }) expiry_days!: number;
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
