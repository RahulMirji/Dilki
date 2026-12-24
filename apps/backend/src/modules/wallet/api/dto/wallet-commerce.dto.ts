import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {RechargeUsageRates} from "./promotions.dto.js";
import {
  IsString,
  IsUUID,
  IsOptional,
  Matches,
  MaxLength,
} from "class-validator";
export class CreateWalletOrderRequest {
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  bundle_id?: string;
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  quote_id?: string;
}
export class VerifyWalletOrderRequest {
  @ApiProperty()
  @IsString()
  @Matches(/^pay_[A-Za-z0-9]+$/)
  @MaxLength(100)
  razorpay_payment_id!: string;
  @ApiProperty()
  @IsString()
  @Matches(/^[a-fA-F0-9]{64}$/)
  razorpay_signature!: string;
}
export class WalletBalanceResponse {
  @ApiPropertyOptional({type:"integer",description:"Deprecated compatibility field; zero after fund unification."}) legacy_balance_subunits?:number;
  @ApiPropertyOptional({type:"integer",description:"Unified spending balance, including exact remaining historical funds."}) new_balance_subunits?:number;
  @ApiProperty({ type: "integer" }) balance_subunits!: number;
  @ApiProperty({ type: "integer" }) reserved_subunits!: number;
  @ApiProperty({ type: "integer" }) spendable_subunits!: number;
  @ApiProperty({ type: "integer", example: 300 }) subunits_per_diamond!: number;
  @ApiProperty({ type: "integer" }) revision!: number;
  @ApiProperty() frozen!: boolean;
}
class WalletMoney {
  @ApiProperty({ type: "integer", description: "INR paise, never rupees." })
  amount_minor!: number;
  @ApiProperty({ enum: ["INR"] }) currency!: string;
}
class WalletBundle {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() name!: string;
  @ApiProperty({
    type: "integer",
    description:
      "Integer subunits. Divide by subunits_per_diamond for display.",
  })
  diamonds!: number;
  @ApiProperty({ type: "integer" }) subunits_per_diamond!: number;
  @ApiProperty({ type: "integer" }) bonus_percent!: number;
  @ApiProperty() vip!: boolean;
  @ApiProperty({ type: WalletMoney }) price!: WalletMoney;
}
export class WalletCatalogResponse extends WalletBalanceResponse {
  @ApiPropertyOptional({type:RechargeUsageRates}) usage_rates?:RechargeUsageRates;
  @ApiPropertyOptional({enum:["LEGACY_SECONDS","WHOLE_DIAMOND_SECONDS"]}) billing_policy?:string;
  @ApiProperty({
    type: "integer",
    description: "Legacy alias of balance_subunits.",
  })
  balance!: number;
  @ApiProperty({ format: "uuid" }) pricing_version!: string;
  @ApiProperty({ type: [WalletBundle] }) bundles!: WalletBundle[];
}
export class WalletPricingResponse {
  @ApiProperty() enabled!: boolean;
  @ApiProperty({ type: String, nullable: true, format: "uuid" })
  pricing_version!: string | null;
  @ApiPropertyOptional({ type: "integer" }) subunits_per_diamond?: number;
  @ApiPropertyOptional({ type: "integer" }) voice_rate?: number;
  @ApiPropertyOptional({ type: "integer" }) video_rate?: number;
}
class WalletPurchaseOrder {
  @ApiPropertyOptional({
    description:
      "Checkout ended without a completed payment; the order remains recoverable.",
  })
  checkout_incomplete?: boolean;
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["PENDING", "SUCCEEDED", "FAILED"] }) status!: string;
  @ApiProperty({ type: "integer", description: "Integer subunits." })
  diamonds!: number;
  @ApiProperty({ type: "integer" }) bonus_diamonds!: number;
  @ApiProperty({ type: Number, nullable: true }) new_balance!: number | null;
  @ApiProperty({ type: String, nullable: true }) failure_reason!: string | null;
  @ApiProperty({ type: "integer" }) subunits_per_diamond!: number;
  @ApiProperty({ type: WalletMoney }) amount_paid!: WalletMoney;
  @ApiProperty({ format: "date-time" }) created_at!: string;
}
class WalletCheckout {
  @ApiProperty({ description: "Public Razorpay test key ID." }) key!: string;
  @ApiProperty() order_id!: string;
  @ApiProperty({ type: "integer" }) amount!: number;
  @ApiProperty() currency!: string;
  @ApiProperty() name!: string;
  @ApiProperty() description!: string;
}
export class WalletOrderResponse {
  @ApiProperty({ type: WalletPurchaseOrder }) order!: WalletPurchaseOrder;
}
export class WalletCreateOrderResponse extends WalletOrderResponse {
  @ApiProperty({ type: WalletCheckout, nullable: true })
  checkout!: WalletCheckout | null;
}
export class WalletOrdersResponse {
  @ApiProperty({ type: [WalletPurchaseOrder] }) items!: WalletPurchaseOrder[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
class WalletTransaction {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["RECHARGE", "CALL", "CHAT"] }) kind!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ type: "integer", description: "Signed integer subunits." })
  diamonds!: number;
  @ApiProperty({ type: "integer" }) subunits_per_diamond!: number;
  @ApiProperty({ enum: ["PENDING", "SUCCEEDED", "FAILED"] }) status!: string;
  @ApiProperty({ type: String, nullable: true }) receipt_id!: string | null;
  @ApiProperty() counterpart_name!: string;
  @ApiProperty() call_mode!: string;
  @ApiProperty({ type: "integer" }) duration_seconds!: number;
  @ApiProperty({ type: "integer" }) message_count!: number;
  @ApiProperty({ type: "integer" }) rate_per_minute!: number;
  @ApiPropertyOptional({ type: "integer" }) bundle_diamonds?: number;
  @ApiPropertyOptional({ type: "integer" }) bonus_diamonds?: number;
  @ApiPropertyOptional({ type: WalletMoney }) amount_paid?: WalletMoney;
  @ApiPropertyOptional() payment_method?: string;
  @ApiPropertyOptional() order_id?: string;
  @ApiPropertyOptional({ type: String, nullable: true }) invoice_id?:
    | string
    | null;
}
export class WalletTransactionsResponse {
  @ApiProperty({ type: [WalletTransaction] }) items!: WalletTransaction[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
  @ApiProperty({ type: "integer" }) subunits_per_diamond!: number;
}
export class WalletTransactionResponse {
  @ApiProperty({ type: WalletTransaction }) transaction!: WalletTransaction;
}
