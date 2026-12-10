import {
  Body,
  Controller,
  Get,
  Header,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiAcceptedResponse,
  ApiOkResponse,
  ApiOperation,
  ApiProduces,
  ApiProperty,
  ApiTags,
} from "@nestjs/swagger";
import { Type } from "class-transformer";
import {
  IsIn,
  IsArray,
  IsUUID,
  ArrayMaxSize,
  ArrayUnique,
  IsInt,
  IsString,
  IsOptional,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";
import type { FastifyReply } from "fastify";
import {
  AdminArea,
  AdminSessionGuard,
  type AdminRequest,
} from "../../admin-access/index.js";
import { PayoutReviewService } from "../application/payout-review.service.js";
import { FinancialAdminService } from "../application/financial-admin.service.js";
import {
  FinancialKycQuery,
  FinancialPageQuery,
  FinancialWithdrawalQuery,
  ReconcileRequest,
  FinancialKycListResponse,
  FinancialKycDecisionResponse,
  FinancialKycDetailResponse,
  FinancialHistoryResponse,
  FinancialWithdrawalListResponse,
  FinancialWithdrawalDetailResponse,
  FinancialOperationResponse,
  FinancialSummaryResponse,
} from "./dto/admin-financial.dto.js";

class ReviewReasonRequest {
  @ApiProperty({ minLength: 1, maxLength: 350 })
  @IsString()
  @MinLength(1)
  @MaxLength(350)
  reason!: string;
}
class KycDecisionRequest extends ReviewReasonRequest {
  @ApiProperty({
    required: false,
    enum: [
      "NAME_MISMATCH",
      "INVALID_PAN",
      "PENNY_DROP_FAILED",
      "DOCUMENT_UNCLEAR",
      "UNDER_18",
      "MANUAL_REVIEW_REJECTED",
    ],
  })
  @IsOptional()
  @IsIn([
    "NAME_MISMATCH",
    "INVALID_PAN",
    "PENNY_DROP_FAILED",
    "DOCUMENT_UNCLEAR",
    "UNDER_18",
    "MANUAL_REVIEW_REJECTED",
  ])
  reason_code?: string;
  @ApiProperty({ minimum: 1 })
  @IsInt()
  @Min(1)
  @Max(2147483647)
  revision!: number;
  @ApiProperty({ minimum: 1 })
  @IsInt()
  @Min(1)
  @Max(2147483647)
  method_version!: number;
  @ApiProperty({ enum: ["APPROVED", "REJECTED"] })
  @IsIn(["APPROVED", "REJECTED"])
  decision!: "APPROVED" | "REJECTED";
  @ApiProperty({ required: false, minLength: 64, maxLength: 64 })
  @IsOptional()
  @IsString()
  @MinLength(64)
  @MaxLength(64)
  manifest_token?: string;
  @ApiProperty({ required: false, type: [String], maxItems: 3 })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(3)
  @ArrayUnique()
  @IsUUID(undefined, { each: true })
  reviewed_document_ids?: string[];
}
class KycDocumentQuery {
  @ApiProperty({ minimum: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2147483647)
  revision!: number;
}
class SimulatePayoutRequest extends ReviewReasonRequest {
  @ApiProperty({
    enum: [
      "queued",
      "pending",
      "rejected",
      "processing",
      "processed",
      "cancelled",
      "reversed",
      "failed",
    ],
  })
  @IsIn([
    "queued",
    "pending",
    "rejected",
    "processing",
    "processed",
    "cancelled",
    "reversed",
    "failed",
  ])
  status!: string;
}
const objectResponse = {
  schema: { type: "object" as const, additionalProperties: true },
};

@AdminArea()
@UseGuards(AdminSessionGuard)
@ApiBearerAuth()
@ApiTags("admin-payouts")
@Controller("admin/v1/payouts")
export class PayoutReviewController {
  constructor(
    @Inject(PayoutReviewService) private readonly review: PayoutReviewService,
    @Inject(FinancialAdminService)
    private readonly financial: FinancialAdminService,
  ) {}

  @Get("summary")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminFinancialSummary" })
  @ApiOkResponse({ type: FinancialSummaryResponse })
  summary(@Req() req: AdminRequest) {
    return this.financial.summary(req.admin);
  }

  @Get("kyc")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminListFinancialKyc",
    description:
      "Requires kyc_review. Returns up to fifty pending manual TEST submissions.",
  })
  @ApiOkResponse({ type: FinancialKycListResponse })
  listKyc(@Req() req: AdminRequest, @Query() query: FinancialKycQuery) {
    return this.review.listKyc(req.admin, query);
  }

  @Get("kyc/:account/history")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminFinancialKycHistory" })
  @ApiOkResponse({ type: FinancialHistoryResponse })
  history(
    @Req() req: AdminRequest,
    @Param("account", new ParseUUIDPipe()) account: string,
    @Query() query: FinancialPageQuery,
  ) {
    return this.review.history(req.admin, account, query);
  }

  @Get("kyc/:account")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminGetFinancialKyc",
    description:
      "Requires kyc_review. Audits access to the current submitted revision and private identity.",
  })
  @ApiOkResponse({ type: FinancialKycDetailResponse })
  getKyc(
    @Req() req: AdminRequest,
    @Param("account", new ParseUUIDPipe()) account: string,
  ) {
    return this.review.getKyc(req.admin, account);
  }

  @Get("kyc/:account/documents/:document")
  @ApiOperation({
    operationId: "adminReadFinancialKycDocument",
    description:
      "Requires kyc_review and the current submitted revision. Returns private normalized document bytes; never a CDN or signed public URL.",
  })
  @ApiProduces("image/webp")
  @ApiOkResponse({ schema: { type: "string", format: "binary" } })
  async document(
    @Req() req: AdminRequest,
    @Param("account", new ParseUUIDPipe()) account: string,
    @Param("document", new ParseUUIDPipe()) document: string,
    @Query() query: KycDocumentQuery,
    @Res() reply: FastifyReply,
  ) {
    const media = await this.review.document(
      req.admin,
      account,
      document,
      query.revision,
    );
    return reply
      .header("Cache-Control", "private, no-store")
      .header("X-Content-Type-Options", "nosniff")
      .header("Content-Disposition", 'inline; filename="kyc-document.webp"')
      .header("Content-Length", media.bytes.length)
      .type(media.contentType)
      .send(media.bytes);
  }

  @Post("kyc/:account/decision")
  @HttpCode(200)
  @ApiOperation({
    operationId: "adminDecideFinancialKyc",
    description:
      "Requires kyc_review. Locks the account and frozen revision, records an immutable reason and marks only manual TEST verification.",
  })
  @ApiOkResponse({ type: FinancialKycDecisionResponse })
  decide(
    @Req() req: AdminRequest,
    @Param("account", new ParseUUIDPipe()) account: string,
    @Body() body: KycDecisionRequest,
  ) {
    return this.review.decideKyc(req.admin, account, body);
  }

  @Get("withdrawals")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminListPayoutWithdrawals",
    description:
      "Requires payout_review. Returns fifty TEST withdrawals with exact paise represented as decimal strings.",
  })
  @ApiOkResponse({ type: FinancialWithdrawalListResponse })
  listWithdrawals(
    @Req() req: AdminRequest,
    @Query() query: FinancialWithdrawalQuery,
  ) {
    return this.financial.list(req.admin, query);
  }

  @Get("withdrawals/operations/:operationId")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminGetPayoutReconciliationOperation" })
  @ApiOkResponse({ type: FinancialOperationResponse })
  getOperation(
    @Req() req: AdminRequest,
    @Param("operationId", new ParseUUIDPipe()) id: string,
  ) {
    return this.financial.operation(req.admin, id);
  }

  @Get("withdrawals/:id/reconcile-requests/by-key/:requestKey")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminFindPayoutReconciliationOperation" })
  @ApiOkResponse({ type: FinancialOperationResponse })
  findOperation(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Param("requestKey", new ParseUUIDPipe()) key: string,
  ) {
    return this.financial.operationByKey(req.admin, id, key);
  }

  @Post("withdrawals/:id/reconcile-requests")
  @HttpCode(202)
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminRequestPayoutReconciliation" })
  @ApiAcceptedResponse({ type: FinancialOperationResponse })
  requestReconciliation(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: ReconcileRequest,
  ) {
    return this.financial.request(req.admin, id, body);
  }

  @Get("withdrawals/:id/events")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminPayoutWithdrawalEvents" })
  @ApiOkResponse({ type: FinancialHistoryResponse })
  withdrawalEvents(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: FinancialPageQuery,
  ) {
    return this.financial.events(req.admin, id, query);
  }

  @Get("withdrawals/:id")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminGetPayoutWithdrawal" })
  @ApiOkResponse({ type: FinancialWithdrawalDetailResponse })
  withdrawal(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.financial.detail(req.admin, id);
  }

  @Post("withdrawals/:id/reconcile")
  @HttpCode(200)
  @ApiOperation({
    operationId: "adminReconcilePayoutWithdrawal",
    description:
      "Requires payout_review and a reason. Requests provider reconciliation through the normal worker service; cannot set a paid or failed state manually.",
  })
  @ApiOkResponse(objectResponse)
  reconcile(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: ReviewReasonRequest,
  ) {
    return this.review.reconcile(req.admin, id, body.reason);
  }

  @Post("withdrawals/:id/simulate")
  @HttpCode(200)
  @ApiOperation({
    operationId: "adminSimulatePayoutProviderState",
    description:
      "Requires payout_review, a reason and simulation mode. Changes only the matching simulated provider object, then runs normal reconciliation. Unavailable for RazorpayX test and live providers.",
  })
  @ApiOkResponse(objectResponse)
  simulate(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: SimulatePayoutRequest,
  ) {
    return this.review.simulate(req.admin, id, body.status, body.reason);
  }
}
