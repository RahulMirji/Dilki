import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { IsIn, IsOptional, IsString, MaxLength } from "class-validator";

export const earningsRanges = [
  "today",
  "yesterday",
  "7d",
  "30d",
  "90d",
  "year",
] as const;
export type EarningsRange = (typeof earningsRanges)[number];

export class HostEarningsQuery {
  @ApiPropertyOptional({ enum: earningsRanges, default: "today" })
  @IsOptional()
  @IsIn(earningsRanges)
  range?: EarningsRange;
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(1024)
  cursor?: string;
}

class EarningsSummary {
  @ApiProperty({ type: "integer" }) total_paise!: number;
  @ApiProperty({ type: "integer" }) voice_paise!: number;
  @ApiProperty({ type: "integer" }) video_paise!: number;
  @ApiProperty({ type: "integer" }) message_paise!: number;
  @ApiProperty({ type: "integer" }) adjustment_paise!: number;
  @ApiProperty({ type: "integer" }) call_count!: number;
  @ApiProperty({ type: "integer" }) message_count!: number;
  @ApiProperty({ type: "integer" }) voice_seconds!: number;
  @ApiProperty({ type: "integer" }) video_seconds!: number;
}

class HostEarningEntry {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: ["VOICE", "VIDEO", "MIXED", "MESSAGE", "ADJUSTMENT"] })
  kind!: string;
  @ApiProperty({
    type: String,
    nullable: true,
    description: "Authenticated participant-photo route, when available.",
  })
  counterpart_photo_url!: string | null;
  @ApiProperty({ type: String, nullable: true }) counterpart_name!:
    | string
    | null;
  @ApiProperty({
    type: "integer",
    description: "Signed INR paise, from the earnings ledger.",
  })
  amount_paise!: number;
  @ApiProperty({
    format: "date-time",
    description: "Last credit within the selected period.",
  })
  credited_at!: string;
  @ApiProperty({
    type: "integer",
    description: "Paid connected seconds credited within this period.",
  })
  duration_seconds!: number;
  @ApiProperty({ type: "integer" }) voice_seconds!: number;
  @ApiProperty({ type: "integer" }) video_seconds!: number;
}

export class HostEarningsResponse {
  @ApiProperty({ enum: earningsRanges }) range!: string;
  @ApiProperty({ enum: ["Asia/Kolkata"] }) reporting_timezone!: string;
  @ApiProperty({ enum: ["INR"] }) currency!: string;
  @ApiProperty({ format: "date-time" }) from!: string;
  @ApiProperty({ format: "date-time" }) to!: string;
  @ApiProperty({ format: "date-time" }) as_of!: string;
  @ApiProperty({ type: EarningsSummary }) summary!: EarningsSummary;
  @ApiProperty({ type: [HostEarningEntry] }) items!: HostEarningEntry[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
