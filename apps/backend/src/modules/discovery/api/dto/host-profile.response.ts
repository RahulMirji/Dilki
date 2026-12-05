import { ApiProperty,ApiPropertyOptional } from "@nestjs/swagger";

export class HostFilterOptionResponse {
  @ApiProperty() code!: string;
  @ApiProperty() label!: string;
}
export class HostFiltersResponse {
  @ApiProperty({ type: [String] }) recent_searches!: string[];
  @ApiProperty({ type: [HostFilterOptionResponse] })
  languages!: HostFilterOptionResponse[];
  @ApiProperty({ type: [HostFilterOptionResponse], nullable: true })
  age_groups!: HostFilterOptionResponse[] | null;
}
export class HostCountryResponse {
  @ApiProperty() code!: string;
  @ApiProperty() name!: string;
}
export class HostProfileResponse {
  @ApiPropertyOptional() paid_calls?:boolean;
  @ApiProperty() id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ enum: ["ONLINE", "BUSY", "OFFLINE"] }) status!: string;
  @ApiProperty({ type: "integer", nullable: true }) age!: number | null;
  @ApiProperty({ type: HostCountryResponse }) country!: HostCountryResponse;
  @ApiProperty({ type: String, nullable: true }) state!: string | null;
  @ApiProperty({ type: [String] }) languages!: string[];
  @ApiProperty({ type: [String] }) photos!: string[];
  @ApiProperty({ type: String, nullable: true }) intro_url!: string | null;
  @ApiProperty() bio!: string;
  @ApiProperty({ type: "number", nullable: true }) rating!: number | null;
  @ApiProperty({ type: "integer", nullable: true }) review_count!:
    | number
    | null;
  @ApiProperty({ type: "integer", nullable: true }) talk_hours!: number | null;
  @ApiProperty({ type: String, nullable: true }) followers!: string | null;
  @ApiProperty({ type: "integer", nullable: true }) voice_rate!: number | null;
  @ApiProperty({ type: "integer", nullable: true }) video_rate!: number | null;
  @ApiProperty() chat_enabled!: boolean;
  @ApiProperty() favorite!: boolean;
  @ApiProperty() favorite_enabled!: boolean;
  @ApiProperty({ type: "integer", minimum: 0 }) viewer_balance!: number;
  @ApiProperty({
    description: "Allowlisted local/test voice call; no diamond billing",
  })
  non_billable_voice!: boolean;
  @ApiProperty({
    description: "Allowlisted non-billable local/test video calling",
  })
  non_billable_video!: boolean;
}
