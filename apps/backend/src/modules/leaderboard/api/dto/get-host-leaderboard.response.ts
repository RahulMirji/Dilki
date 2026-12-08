import { ApiProperty } from "@nestjs/swagger";
import { leaderboardPeriods } from "./get-host-leaderboard.request.js";
class LeaderboardEntry {
  @ApiProperty({ type: "integer", minimum: 1 }) rank!: number;
  @ApiProperty() host_id!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
  @ApiProperty({ type: "integer", minimum: 0 }) earnings_paise!: number;
}
class LeaderboardMe {
  @ApiProperty() host_id!: string;
  @ApiProperty({ type: "integer", nullable: true }) rank!: number | null;
  @ApiProperty({ type: "integer", minimum: 0 }) earnings_paise!: number;
  @ApiProperty({ type: "integer", nullable: true }) to_next_paise!:
    | number
    | null;
  @ApiProperty() visible!: boolean;
}
export class GetHostLeaderboardResponse {
  @ApiProperty() available!: boolean;
  @ApiProperty({ enum: leaderboardPeriods }) period!: string;
  @ApiProperty({ enum: ["Asia/Kolkata"] }) reporting_timezone!: string;
  @ApiProperty({ enum: ["INR"] }) currency!: string;
  @ApiProperty({ format: "date-time" }) from!: string;
  @ApiProperty({ format: "date-time" }) to!: string;
  @ApiProperty({ format: "date-time" }) as_of!: string;
  @ApiProperty({ type: "integer" }) refresh_after_seconds!: number;
  @ApiProperty({ type: [LeaderboardEntry] }) entries!: LeaderboardEntry[];
  @ApiProperty({ type: LeaderboardMe }) me!: LeaderboardMe;
}
export class LeaderboardVisibilityResponse {
  @ApiProperty() visible!: boolean;
}
