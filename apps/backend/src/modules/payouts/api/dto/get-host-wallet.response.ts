import { ApiProperty } from "@nestjs/swagger";

/** Read-only development earnings. No payout setup or execution is exposed. */
export class GetHostWalletResponse {
  @ApiProperty({ type: "integer", description: "Accrued INR paise." })
  available_paise!: number;
  @ApiProperty({ type: "integer" }) lifetime_earned_paise!: number;
  @ApiProperty({ enum: ["INR"] }) earnings_currency!: string;
  @ApiProperty({ enum: [false] }) withdrawals_enabled!: boolean;
}
