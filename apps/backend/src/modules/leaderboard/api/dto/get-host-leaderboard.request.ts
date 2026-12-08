import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { IsBoolean, IsIn, IsOptional } from "class-validator";
export const leaderboardPeriods = ["DAILY", "WEEKLY", "MONTHLY"] as const;
export type LeaderboardPeriod = (typeof leaderboardPeriods)[number];
export class GetHostLeaderboardRequest {
  @ApiPropertyOptional({ enum: leaderboardPeriods, default: "DAILY" })
  @IsOptional()
  @IsIn(leaderboardPeriods)
  period?: LeaderboardPeriod;
}
export class SetLeaderboardVisibilityRequest {
  @ApiProperty() @IsBoolean() visible!: boolean;
}
