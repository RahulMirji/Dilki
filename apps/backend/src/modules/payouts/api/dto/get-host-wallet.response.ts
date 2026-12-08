import { ApiProperty } from "@nestjs/swagger";

/** Read-only development earnings. No payout setup or execution is exposed. */
export class GetHostWalletResponse {
  @ApiProperty({ type: "integer", description: "Accrued INR paise." })
  available_paise!: number;
  @ApiProperty({ type: "integer", description: "Approved INR paise from consumed services." })
  approved_paise!: number;
  @ApiProperty({ type: "integer", description: "Accrued INR paise pending call completion." })
  pending_paise!: number;
  @ApiProperty({ type: "integer" }) lifetime_earned_paise!: number;
  @ApiProperty({ enum: ["INR"] }) earnings_currency!: string;
  @ApiProperty({ enum: [false] }) withdrawals_enabled!: boolean;
}
