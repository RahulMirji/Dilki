import {
  ApiExtraModels,
  ApiProperty,
  ApiPropertyOptional,
  getSchemaPath,
} from "@nestjs/swagger";

const methodTypes = ["BANK", "UPI"];
const rails = ["IMPS", "NEFT", "RTGS", "UPI"];
const kycStatuses = [
  "NOT_STARTED",
  "DRAFT",
  "IN_REVIEW",
  "VERIFIED",
  "REJECTED",
];
const publicKycReasons = [
  "NAME_MISMATCH",
  "INVALID_PAN",
  "PENNY_DROP_FAILED",
  "DOCUMENT_UNCLEAR",
  "UNDER_18",
  "MANUAL_REVIEW_REJECTED",
];
const withdrawalStatuses = [
  "REQUESTED",
  "SUBMITTING",
  "PENDING_APPROVAL",
  "QUEUED",
  "PROCESSING",
  "COMPLETED",
  "FAILED",
  "CANCELLED",
  "REVERSED",
  "REVIEW",
];
const providerStatuses = [
  "queued",
  "pending",
  "rejected",
  "processing",
  "processed",
  "cancelled",
  "reversed",
  "failed",
];
const paise = {
  type: "integer" as const,
  minimum: 0,
  maximum: Number.MAX_SAFE_INTEGER,
  description: "Exact TEST INR paise; 100 paise = ₹1.",
};
const version = { type: "integer" as const, minimum: 1, maximum: 2147483647 };

export class PayoutMethodResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty(version) version!: number;
  @ApiProperty({ enum: methodTypes }) type!: "BANK" | "UPI";
  @ApiProperty({
    description:
      "Masked bank account or UPI destination; this legacy field contains the whole mask.",
  })
  last4!: string;
  @ApiProperty({ enum: ["PENDING", "READY", "FAILED", "REVIEW"] })
  state!: string;
  @ApiProperty({ enum: ["UNVERIFIED", "MANUAL_TEST"] }) verification!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
}

export class FinancialKycStepsResponse {
  @ApiProperty({ enum: ["TODO", "CURRENT", "DONE"] }) identity!: string;
  @ApiProperty({ enum: ["TODO", "CURRENT", "DONE"] }) payout!: string;
  @ApiProperty({ enum: ["TODO", "CURRENT", "DONE", "FAILED"] }) review!: string;
}

@ApiExtraModels(PayoutMethodResponse)
export class FinancialKycDetailsResponse {
  @ApiProperty({
    type: String,
    nullable: true,
    description:
      "Masked PAN only; full identity is available solely to authorized reviewers.",
  })
  pan_masked!: string | null;
  @ApiProperty({
    type: "null",
    description: "The host API does not return the stored legal name.",
  })
  name!: null;
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [{ $ref: getSchemaPath(PayoutMethodResponse) }, { type: "null" }],
  })
  payout_method!: PayoutMethodResponse | null;
}

export class FinancialKycTimelineResponse {
  @ApiProperty({ enum: ["SUBMITTED", "APPROVED"] }) kind!: string;
  @ApiProperty({ enum: ["DONE"] }) state!: "DONE";
  @ApiProperty({ format: "date-time" }) at!: string;
}

export class FinancialKycInfoResponse {
  @ApiProperty({ enum: kycStatuses }) status!: string;
  @ApiProperty({
    oneOf: [{ type: "string", enum: publicKycReasons }, { type: "null" }],
  })
  reason!: string | null;
  @ApiProperty({
    type: "integer",
    minimum: 0,
    maximum: 2147483647,
    description: "Zero means financial KYC has not started.",
  })
  revision!: number;
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
  @ApiProperty({ enum: ["MANUAL_TEST"] }) review_basis!: "MANUAL_TEST";
  @ApiProperty({
    enum: ["WITHDRAW", "WAIT", "PAYOUT_METHOD", "SUBMIT", "DOCUMENT"],
  })
  next_action!: string;
  @ApiProperty({ type: FinancialKycStepsResponse })
  steps!: FinancialKycStepsResponse;
  @ApiProperty({ type: FinancialKycDetailsResponse })
  details!: FinancialKycDetailsResponse;
  @ApiProperty({ type: [FinancialKycTimelineResponse], maxItems: 2 })
  timeline!: FinancialKycTimelineResponse[];
}

export class FinancialKycActionResponse extends FinancialKycInfoResponse {
  @ApiProperty({ enum: ["PAYOUT_METHOD", "DOCUMENT", "SUBMIT", "WAIT", "WITHDRAW"] }) next!: string;
}

export class AttachKycDocumentResponse {
  @ApiProperty({ type: Boolean, enum: [true] }) attached!: true;
}

export class PayoutMethodCooldownResponse {
  @ApiProperty({ format: "date-time" }) changed_at!: string;
  @ApiProperty({
    format: "date-time",
    description:
      "Server deadline for editing or withdrawing to the replacement beneficiary.",
  })
  withdraw_after!: string;
}

@ApiExtraModels(PayoutMethodResponse, PayoutMethodCooldownResponse)
export class PayoutMethodInfoResponse {
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [{ $ref: getSchemaPath(PayoutMethodResponse) }, { type: "null" }],
  })
  method!: PayoutMethodResponse | null;
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [
      { $ref: getSchemaPath(PayoutMethodCooldownResponse) },
      { type: "null" },
    ],
  })
  cooldown!: PayoutMethodCooldownResponse | null;
  @ApiProperty({ type: [String], enum: methodTypes })
  supported_types!: string[];
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
}

@ApiExtraModels(PayoutMethodResponse)
export class PayoutMethodByRequestResponse {
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [{ $ref: getSchemaPath(PayoutMethodResponse) }, { type: "null" }],
  })
  method!: PayoutMethodResponse | null;
  @ApiProperty({
    type: Boolean,
    enum: [false],
    description:
      "True absence is reported as a typed 409 error, never inferred from a missing result.",
  })
  definitive_absent!: false;
}

export class SavePayoutMethodResponse {
  @ApiProperty({ type: PayoutMethodResponse }) method!: PayoutMethodResponse;
}

export class PayoutIntentResponse {
  @ApiProperty({ format: "uuid" }) intent_id!: string;
}

export class PayoutDestinationResponse {
  @ApiProperty({ enum: methodTypes }) method_type!: "BANK" | "UPI";
  @ApiProperty() masked_account!: string;
  @ApiProperty({ format: "uuid" }) method_id!: string;
  @ApiProperty(version) version!: number;
}

export class UnavailablePayoutModeResponse {
  @ApiProperty({ enum: ["RTGS"] }) mode!: "RTGS";
  @ApiProperty({
    enum: ["TEST_POLICY_BELOW_BANK_MINIMUM", "MERCHANT_CAPABILITY_DISABLED"],
  })
  reason!: string;
}

@ApiExtraModels(PayoutDestinationResponse)
export class WithdrawalOptionsResponse {
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
  @ApiProperty({ enum: ["INR"] }) currency!: "INR";
  @ApiProperty(paise) available_paise!: number;
  @ApiProperty(paise) earnings_balance_paise!: number;
  @ApiProperty(paise) pending_earnings_paise!: number;
  @ApiProperty(paise) reserved_withdrawal_paise!: number;
  @ApiProperty({ type: "integer", enum: [10000] }) minimum_paise!: number;
  @ApiProperty({ type: "integer", enum: [1000000] }) maximum_paise!: number;
  @ApiProperty({ type: "integer", enum: [86400] })
  withdrawal_interval_seconds!: number;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  next_withdrawal_at!: string | null;
  @ApiProperty({
    format: "date-time",
    description: "Authoritative database clock for deadline comparisons.",
  })
  server_time!: string;
  @ApiProperty({
    type: [String],
    enum: [
      "PAYOUTS_UNAVAILABLE",
      "ACCOUNT_RESTRICTED",
      "KYC_NOT_VERIFIED",
      "PAYOUT_METHOD_UNVERIFIED",
      "PAYOUT_EDIT_COOLDOWN",
      "WITHDRAWAL_COOLDOWN",
    ],
  })
  blocked_reasons!: string[];
  @ApiProperty() withdrawals_enabled!: boolean;
  @ApiProperty({ type: [String], enum: methodTypes })
  supported_types!: string[];
  @ApiProperty({ type: [String], enum: rails }) payout_modes!: string[];
  @ApiProperty({ type: [UnavailablePayoutModeResponse] })
  unavailable_modes!: UnavailablePayoutModeResponse[];
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [
      { $ref: getSchemaPath(PayoutDestinationResponse) },
      { type: "null" },
    ],
  })
  destination!: PayoutDestinationResponse | null;
}

export class WithdrawalQuoteResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
  @ApiProperty({ enum: ["INR"] }) currency!: "INR";
  @ApiProperty({ ...paise, minimum: 10000 }) amount_paise!: number;
  @ApiProperty({
    type: "integer",
    enum: [0],
    description: "Zero host fee under the current TEST policy.",
  })
  fee_paise!: number;
  @ApiProperty({
    type: "integer",
    enum: [0],
    description: "Zero withholding under the current TEST policy.",
  })
  withholding_paise!: number;
  @ApiProperty({ ...paise, minimum: 10000 }) net_paise!: number;
  @ApiProperty({ format: "uuid" }) payout_method_id!: string;
  @ApiProperty(version) payout_method_version!: number;
  @ApiProperty(version) kyc_revision!: number;
  @ApiProperty(version) policy_version!: number;
  @ApiProperty({ enum: rails }) payout_mode!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
}

export class QuoteWithdrawalResponse {
  @ApiProperty({ type: WithdrawalQuoteResponse })
  quote!: WithdrawalQuoteResponse;
}

export class PayoutMoneyResponse {
  @ApiProperty({ enum: ["INR"] }) currency!: "INR";
  @ApiProperty(paise) amount_minor!: number;
}

export class WithdrawalResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({
    format: "uuid",
    description: "Stable local withdrawal reference.",
  })
  reference!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: "TEST";
  @ApiProperty({ enum: ["INR"] }) currency!: "INR";
  @ApiProperty({ ...paise, minimum: 10000 }) amount_paise!: number;
  @ApiProperty({ enum: withdrawalStatuses }) status!: string;
  @ApiProperty({ enum: ["RESERVED", "DEBITED", "RELEASED", "RESTORED"] })
  funds_status!: string;
  @ApiProperty({
    oneOf: [{ type: "string", enum: providerStatuses }, { type: "null" }],
  })
  provider_status!: string | null;
  @ApiProperty({ type: PayoutMoneyResponse }) net!: PayoutMoneyResponse;
  @ApiProperty({ type: PayoutMoneyResponse }) payout!: PayoutMoneyResponse;
  @ApiProperty({ type: PayoutDestinationResponse })
  destination!: PayoutDestinationResponse;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ format: "date-time" }) next_withdrawal_at!: string;
  @ApiProperty({ type: String, nullable: true, maxLength: 100 }) utr!:
    | string
    | null;
  @ApiProperty({
    type: String,
    nullable: true,
    description: "Sanitized failure or review code.",
  })
  failure_reason!: string | null;
  @ApiProperty({
    type: "null",
    description: "No payout receipt URL is issued by this TEST implementation.",
  })
  receipt_url!: null;
}

export class GetWithdrawalResponse {
  @ApiProperty({ type: WithdrawalResponse }) withdrawal!: WithdrawalResponse;
}

@ApiExtraModels(WithdrawalResponse)
export class WithdrawalByRequestResponse {
  @ApiProperty({
    type: Object,
    nullable: true,
    oneOf: [{ $ref: getSchemaPath(WithdrawalResponse) }, { type: "null" }],
  })
  withdrawal!: WithdrawalResponse | null;
  @ApiPropertyOptional({
    type: Boolean,
    enum: [false],
    description:
      "Present for an unresolved missing result. Definitive absence is a typed 409 error.",
  })
  definitive_absent?: false;
}

export class WithdrawalPageResponse {
  @ApiProperty({ type: [WithdrawalResponse], maxItems: 30 })
  items!: WithdrawalResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}

export class PayoutWebhookResponse {
  @ApiProperty({ type: Boolean, enum: [true] }) received!: true;
}
