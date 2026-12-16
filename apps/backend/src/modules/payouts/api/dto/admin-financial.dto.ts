import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { Type } from "class-transformer";
import {
  IsIn,
  IsInt,
  IsISO8601,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";

export class FinancialPageQuery {
  @ApiPropertyOptional({ maximum: 50, minimum: 1, default: 25 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
  @ApiPropertyOptional({ maxLength: 1600 })
  @IsOptional()
  @IsString()
  @MaxLength(1600)
  cursor?: string;
}
export class FinancialKycQuery extends FinancialPageQuery {
  @ApiPropertyOptional({
    enum: ["IN_REVIEW", "VERIFIED", "REJECTED"],
    default: "IN_REVIEW",
  })
  @IsOptional()
  @IsIn(["IN_REVIEW", "VERIFIED", "REJECTED"])
  status?: string;
  @ApiPropertyOptional({ maxLength: 80 })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  q?: string;
  @ApiPropertyOptional({
    enum: [
      "ACTIVE",
      "SUSPENDED",
      "BANNED",
      "UNDERAGE_BLOCKED",
      "DELETING",
      "DELETED",
    ],
  })
  @IsOptional()
  @IsIn([
    "ACTIVE",
    "SUSPENDED",
    "BANNED",
    "UNDERAGE_BLOCKED",
    "DELETING",
    "DELETED",
  ])
  account_status?: string;
  @ApiPropertyOptional() @IsOptional() @IsISO8601() from?: string;
  @ApiPropertyOptional() @IsOptional() @IsISO8601() to?: string;
}
export class FinancialWithdrawalQuery extends FinancialPageQuery {
  @ApiPropertyOptional({
    enum: ["ATTENTION", "IN_PROGRESS", "COMPLETED", "FAILED", "ALL"],
  })
  @IsOptional()
  @IsIn(["ATTENTION", "IN_PROGRESS", "COMPLETED", "FAILED", "ALL"])
  tab?: string;
  @ApiPropertyOptional({
    enum: [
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
    ],
  })
  @IsOptional()
  @IsIn([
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
  ])
  status?: string;
  @ApiPropertyOptional({
    enum: ["RESERVED", "DEBITED", "RELEASED", "RESTORED"],
  })
  @IsOptional()
  @IsIn(["RESERVED", "DEBITED", "RELEASED", "RESTORED"])
  funds_status?: string;
  @ApiPropertyOptional({ maxLength: 80 })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  provider_status?: string;
  @ApiPropertyOptional({ maxLength: 80 })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  account?: string;
  @ApiPropertyOptional({ maxLength: 80 })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  q?: string;
  @ApiPropertyOptional() @IsOptional() @IsISO8601() from?: string;
  @ApiPropertyOptional() @IsOptional() @IsISO8601() to?: string;
}
export class ReconcileRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() request_key!: string;
  @ApiProperty({ minLength: 1, maxLength: 350 })
  @IsString()
  @MinLength(1)
  @MaxLength(350)
  reason!: string;
}
export class FinancialApplicantResponse {
  @ApiProperty() id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty() role!: string;
  @ApiProperty() account_status!: string;
}
export class FinancialMethodResponse {
  @ApiProperty() id!: string;
  @ApiProperty() version!: number;
  @ApiProperty() kyc_revision!: number;
  @ApiProperty() type!: string;
  @ApiProperty() masked_account!: string;
  @ApiProperty() state!: string;
  @ApiProperty() verification!: string;
}
export class FinancialDocumentResponse {
  @ApiProperty() id!: string;
  @ApiProperty() revision!: number;
  @ApiProperty({ enum: ["image/webp"] }) content_type!: string;
  @ApiProperty({ type: String, nullable: true }) read_path!: string | null;
  @ApiProperty({ enum: ["AVAILABLE", "UNAVAILABLE"] }) state!: string;
}
export class FinancialManifestResponse {
  @ApiProperty() token!: string;
  @ApiProperty() total!: number;
  @ApiProperty() limit!: number;
  @ApiProperty() available!: boolean;
}
export class FinancialIdentityResponse {
  @ApiProperty() name!: string;
  @ApiProperty() pan!: string;
}
export class FinancialKycItemResponse {
  @ApiProperty() account_id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ type: FinancialApplicantResponse })
  applicant!: FinancialApplicantResponse;
  @ApiProperty() account_status!: string;
  @ApiProperty() revision!: number;
  @ApiProperty() status!: string;
  @ApiProperty({ type: String, nullable: true }) submitted_at!: string | null;
  @ApiProperty({ type: String, nullable: true }) reviewed_at!: string | null;
  @ApiProperty({ type: String, nullable: true }) reviewer_name!: string | null;
  @ApiProperty({ type: FinancialMethodResponse, nullable: true })
  method!: FinancialMethodResponse | null;
}
export class FinancialKycListResponse {
  @ApiProperty({ type: [FinancialKycItemResponse] })
  items!: FinancialKycItemResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
  @ApiProperty({ enum: ["MANUAL_TEST"] }) review_basis!: string;
}
export class FinancialKycDetailResponse extends FinancialKycItemResponse {
  @ApiProperty({ type: FinancialIdentityResponse, nullable: true })
  identity!: FinancialIdentityResponse | null;
  @ApiProperty({ type: String, nullable: true }) pan_masked!: string | null;
  @ApiProperty({ type: String, nullable: true }) reason!: string | null;
  @ApiProperty({ type: [FinancialDocumentResponse] })
  documents!: FinancialDocumentResponse[];
  @ApiProperty({ type: FinancialManifestResponse })
  document_manifest!: FinancialManifestResponse;
  @ApiProperty({ type: [String] }) allowed_actions!: string[];
  @ApiProperty({ type: [String] }) block_reasons!: string[];
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
  @ApiProperty({ enum: ["MANUAL_TEST"] }) review_basis!: string;
}
export class FinancialAuditEventResponse {
  @ApiProperty() id!: string;
  @ApiProperty() action!: string;
  @ApiProperty() actor!: string;
  @ApiProperty({ type: String, nullable: true }) actor_name!: string | null;
  @ApiProperty() reason!: string;
  @ApiProperty() created_at!: string;
  @ApiProperty({ type: Number, nullable: true }) kyc_revision!: number | null;
  @ApiProperty({ type: Number, nullable: true }) method_version!: number | null;
  @ApiProperty({ type: String, nullable: true }) public_reason_code!:
    | string
    | null;
}
export class FinancialHistoryResponse {
  @ApiProperty({ type: [FinancialAuditEventResponse] })
  items!: FinancialAuditEventResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
export class FinancialDestinationResponse {
  @ApiProperty() method_type!: string;
  @ApiProperty() masked_account!: string;
  @ApiProperty() method_id!: string;
  @ApiProperty() version!: number;
}
export class FinancialWithdrawalItemResponse {
  @ApiProperty() id!: string;
  @ApiProperty() account_id!: string;
  @ApiProperty({ type: FinancialApplicantResponse })
  applicant!: FinancialApplicantResponse;
  @ApiProperty() account_status!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
  @ApiProperty() amount_paise!: string;
  @ApiProperty() net_paise!: string;
  @ApiProperty() fee_paise!: string;
  @ApiProperty() tds_paise!: string;
  @ApiProperty() gst_paise!: string;
  @ApiProperty() provider_fees_paise!: string;
  @ApiProperty() provider_tax_paise!: string;
  @ApiProperty() status!: string;
  @ApiProperty() funds_status!: string;
  @ApiProperty({ type: FinancialDestinationResponse })
  destination!: FinancialDestinationResponse;
  @ApiProperty() payout_mode!: string;
  @ApiProperty({ type: String, nullable: true }) provider_id!: string | null;
  @ApiProperty({ type: String, nullable: true }) provider_status!:
    | string
    | null;
  @ApiProperty({ type: String, nullable: true }) utr!: string | null;
  @ApiProperty({ type: String, nullable: true }) failure_code!: string | null;
  @ApiProperty() uncertain!: boolean;
  @ApiProperty() attempts!: number;
  @ApiProperty() accepted_at!: string;
  @ApiProperty() updated_at!: string;
  @ApiProperty({ type: String, nullable: true }) completed_at!: string | null;
  @ApiProperty() next_withdrawal_at!: string;
  @ApiProperty() attention!: boolean;
  @ApiProperty({ type: [String] }) attention_reasons!: string[];
  @ApiProperty({ type: [String] }) allowed_actions!: string[];
  @ApiProperty({ type: [String] }) block_reasons!: string[];
  @ApiProperty({ type: String, nullable: true }) active_operation_id!:
    | string
    | null;
}
export class FinancialWithdrawalListResponse {
  @ApiProperty({ type: [FinancialWithdrawalItemResponse] })
  items!: FinancialWithdrawalItemResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
  @ApiProperty() mode!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
}
export class FinancialHoldResponse {
  @ApiProperty() amount_paise!: string;
  @ApiProperty() state!: string;
}
export class FinancialJournalResponse {
  @ApiProperty() id!: string;
  @ApiProperty() source!: string;
  @ApiProperty() source_id!: string;
  @ApiProperty() created_at!: string;
}
export class FinancialWithdrawalDetailResponse extends FinancialWithdrawalItemResponse {
  @ApiProperty({ type: FinancialHoldResponse, nullable: true })
  hold!: FinancialHoldResponse | null;
  @ApiProperty({ type: [FinancialJournalResponse] })
  journals!: FinancialJournalResponse[];
}
export class FinancialOperationResponse {
  @ApiProperty() id!: string;
  @ApiProperty() withdrawal_id!: string;
  @ApiProperty() request_key!: string;
  @ApiProperty({
    enum: ["QUEUED", "RUNNING", "SUCCEEDED", "CANCELLED", "FAILED"],
  })
  state!: string;
  @ApiProperty({ type: String, nullable: true }) outcome!: string | null;
  @ApiProperty() attempts!: number;
  @ApiProperty() accepted_at!: string;
  @ApiProperty() updated_at!: string;
  @ApiProperty({ type: String, nullable: true }) completed_at!: string | null;
  @ApiProperty() next_attempt_at!: string;
  @ApiProperty() deadline_at!: string;
}
export class FinancialSummaryResponse {
  @ApiProperty({ type: Number, nullable: true }) kyc_pending!: number | null;
  @ApiProperty({ type: Number, nullable: true }) withdrawals_attention!:
    | number
    | null;
}

export class FinancialKycDecisionResponse {
  @ApiProperty() account_id!: string;
  @ApiProperty() revision!: number;
  @ApiProperty({ enum: ["VERIFIED", "REJECTED"] }) status!: string;
  @ApiProperty({ enum: ["MANUAL_TEST", "UNVERIFIED"] }) verification!: string;
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
  @ApiProperty({ enum: ["MANUAL_TEST"] }) review_basis!: string;
}
