import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";

export class HomeMeResponse {
  @ApiProperty() nickname!: string;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
}

export class HomeBannerResponse {
  @ApiProperty() id!: string;
  @ApiProperty() title!: string;
  @ApiProperty() body!: string;
  @ApiProperty() cta!: string;
  @ApiProperty({ type: String, nullable: true }) image_url!: string | null;
  @ApiProperty() target!: string;
  @ApiProperty({ type: String, nullable: true }) host_id!: string | null;
  @ApiPropertyOptional({ enum: ["STANDARD", "OFFER", "SPIN"] }) kind?: string;
}

export class GetHomeResponse {
  @ApiPropertyOptional({type:"integer"}) balance_subunits?:number;
  @ApiPropertyOptional({type:"integer"}) subunits_per_diamond?:number;
  @ApiProperty({ type: "integer", minimum: 0 }) balance!: number;
  @ApiProperty({ type: HomeMeResponse }) me!: HomeMeResponse;
  @ApiProperty({ type: [HomeBannerResponse] }) banners!: HomeBannerResponse[];
  @ApiProperty({ type: [String] }) categories!: string[];
  @ApiProperty() host_verification_pending!: boolean;
}

export class FeedHostResponse {
  @ApiPropertyOptional({ type: String, nullable: true }) avatar_preset_id?: string | null;
  @ApiProperty() id!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
  @ApiProperty({ enum: ["ONLINE", "BUSY", "OFFLINE"] }) presence!: string;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  went_online_at!: string | null;
  @ApiProperty({ type: String, nullable: true }) country!: string | null;
  @ApiProperty({ type: String, nullable: true }) state!: string | null;
  @ApiProperty({ type: "integer", nullable: true }) age!: number | null;
  @ApiProperty({ type: [String] }) languages!: string[];
  @ApiProperty({ type: "number", nullable: true }) rating!: number | null;
  @ApiProperty({ type: "integer", nullable: true }) follower_count!:
    | number
    | null;
  @ApiProperty({ type: String, nullable: true }) followers!: string | null;
  @ApiProperty({ type: "integer", nullable: true }) voice_rate!: number | null;
  @ApiProperty({ type: "integer", nullable: true }) video_rate!: number | null;
  @ApiPropertyOptional({ default: false }) chat_enabled?: boolean;
  @ApiProperty({
    description:
      "Allowlisted local/test voice capability, independent of price",
  })
  non_billable_voice!: boolean;
  @ApiProperty({
    description: "Allowlisted non-billable local/test video calling",
  })
  non_billable_video!: boolean;
}

export class ListHostsResponse {
  @ApiPropertyOptional({ type: String, format: 'date-time' }) observed_at?: string;
  @ApiPropertyOptional({ type: [FeedHostResponse] })
  featured?: FeedHostResponse[];
  @ApiProperty({ type: [FeedHostResponse] }) items!: FeedHostResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}

export class GetHostsPresenceResponse {
  @ApiProperty({
    type: "object",
    additionalProperties: {
      type: "string",
      enum: ["ONLINE", "BUSY", "OFFLINE"],
    },
  })
  presence!: Record<string, string>;
  @ApiProperty({
    type: "object",
    additionalProperties: {
      type: "string",
      format: "date-time",
      nullable: true,
    },
  })
  went_online_at!: Record<string, string | null>;
}
