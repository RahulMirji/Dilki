import { ApiExtraModels, ApiProperty, getSchemaPath } from "@nestjs/swagger";
import {
  WithdrawalOptionsResponse,
  PayoutMethodResponse,
} from "./payouts.response.js";

/** Development earnings and explicitly gated TEST withdrawal eligibility. */
@ApiExtraModels(PayoutMethodResponse)
export class GetHostWalletResponse extends WithdrawalOptionsResponse {
  @ApiProperty({ type: "integer", description: "Accrued INR paise." })
  declare available_paise: number;
  @ApiProperty({
    type: "integer",
    description: "Approved INR paise from consumed services.",
  })
  approved_paise!: number;
  @ApiProperty({
    type: "integer",
    description: "Accrued INR paise pending call completion.",
  })
  pending_paise!: number;
  @ApiProperty({ type: "integer" }) lifetime_earned_paise!: number;
  @ApiProperty({ enum: ["INR"] }) earnings_currency!: string;
  @ApiProperty() declare withdrawals_enabled: boolean;
  @ApiProperty({ enum: ["TEST"] }) declare realm: "TEST";
  @ApiProperty({ type: "integer" }) declare reserved_withdrawal_paise: number;
  @ApiProperty() kyc_status!: string;
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [{ $ref: getSchemaPath(PayoutMethodResponse) }, { type: "null" }],
  })
  payout_method!: PayoutMethodResponse | null;
}
