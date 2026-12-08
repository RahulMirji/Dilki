import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
class PromotionMoney {
  @ApiProperty({ enum: ["INR"] }) currency!: string;
  @ApiProperty({ type: "integer", minimum: 0 }) amount_minor!: number;
}
class Wheel {
  @ApiProperty({ format: "uuid" }) version!: string;
  @ApiProperty({ type: [Number], minItems: 2 }) segments!: number[];
  @ApiProperty({ type: [String] }) segment_ids!: string[];
  @ApiProperty({ type: [Number] }) probabilities!: number[];
  @ApiProperty({ type: "integer", minimum: 0 }) spins_left!: number;
  @ApiProperty({ format: "date-time" }) reset_at!: string;
  @ApiProperty({ format: "date-time" }) server_time!: string;
  @ApiProperty({ type: "integer" }) max_discount_paise!: number;
  @ApiProperty({ type: "integer" }) min_recharge_paise!: number;
  @ApiProperty({ type: "integer" }) reward_hours!: number;
}
export class SpinWheelResponse {
  @ApiProperty({ type: Wheel }) wheel!: Wheel;
}
export class PromotionPrize {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ type: "integer", minimum: 1, maximum: 99 })
  discount_percent!: number;
  @ApiProperty() segment_id!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty({ type: "integer", minimum: 0 }) spins_left!: number;
  @ApiProperty({ type: "integer" }) max_discount_paise!: number;
  @ApiProperty({ type: "integer" }) min_recharge_paise!: number;
  @ApiProperty({ type: String, nullable: true }) resume_quote_id!:
    | string
    | null;
  @ApiPropertyOptional({ enum: ["SPIN", "WELCOME"] }) kind?: string;
}
export class SpinPrizeResponse {
  @ApiProperty({ type: PromotionPrize }) prize!: PromotionPrize;
}
export class PromotionRewardsResponse {
  @ApiProperty({ type: [PromotionPrize] }) items!: PromotionPrize[];
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class RechargeUsageRates {
  @ApiProperty({ type: "integer", minimum: 1 }) voice_subunits_per_minute!: number;
  @ApiProperty({ type: "integer", minimum: 1 }) video_subunits_per_minute!: number;
  @ApiProperty({ type: "integer", minimum: 1 }) chat_subunits_per_block!: number;
  @ApiProperty({ type: "integer", minimum: 1 }) chat_messages_per_block!: number;
}
class RechargeQuote {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "uuid" }) bundle_id!: string;
  @ApiProperty() bundle_name!: string;
  @ApiProperty({ format: "uuid" }) pricing_version!: string;
  @ApiProperty({ type: RechargeUsageRates }) usage_rates!: RechargeUsageRates;
  @ApiProperty({ type: PromotionMoney }) price!: PromotionMoney;
  @ApiProperty({ type: PromotionMoney }) original_price!: PromotionMoney;
  @ApiProperty({ type: "integer", minimum: 0 }) discount_paise!: number;
  @ApiProperty({ type: "integer", minimum: 0, maximum: 99 })
  discount_percent!: number;
  @ApiProperty({ type: "integer", minimum: 1 }) diamonds!: number;
  @ApiProperty({ type: "integer", minimum: 1 }) subunits_per_diamond!: number;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
}
export class RechargeQuoteResponse {
  @ApiProperty({ type: RechargeQuote }) quote!: RechargeQuote;
}
