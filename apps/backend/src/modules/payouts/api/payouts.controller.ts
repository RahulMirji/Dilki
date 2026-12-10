import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiHeader,
  ApiOkResponse,
  ApiOperation,
  ApiProperty,
  ApiPropertyOptional,
  ApiTags,
} from "@nestjs/swagger";
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  isUUID,
} from "class-validator";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import {
  Public,
  RestrictedAllowed,
} from "../../../platform/auth/public-routes.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import {
  FinancialKycService,
  type MethodDraft,
} from "../application/financial-kyc.service.js";
import { WithdrawalsService } from "../application/withdrawals.service.js";
import {
  AttachKycDocumentResponse,
  FinancialKycActionResponse,
  FinancialKycInfoResponse,
  GetWithdrawalResponse,
  PayoutIntentResponse,
  PayoutMethodByRequestResponse,
  PayoutMethodInfoResponse,
  PayoutWebhookResponse,
  QuoteWithdrawalResponse,
  SavePayoutMethodResponse,
  WithdrawalByRequestResponse,
  WithdrawalOptionsResponse,
  WithdrawalPageResponse,
} from "./dto/payouts.response.js";

class KycAction {
  @ApiProperty({ enum: ["START", "SUBMIT", "RESUBMIT"] })
  @IsIn(["START", "SUBMIT", "RESUBMIT"])
  action!: string;
  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(2147483647)
  revision?: number;
}
class DocumentBody {
  @ApiProperty({ format: "uuid" }) @IsUUID() upload_id!: string;
  @ApiPropertyOptional()
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(2147483647)
  revision?: number;
}
class BeneficiaryBody implements MethodDraft {
  @ApiProperty({ enum: ["BANK", "UPI"] }) @IsIn(["BANK", "UPI"]) type!:
    | "BANK"
    | "UPI";
  @ApiProperty() @IsString() @MaxLength(100) holder_name!: string;
  @ApiProperty() @IsString() @MaxLength(10) pan!: string;
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(18)
  account_number?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(11) ifsc?: string;
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(321)
  upi_id?: string;
  @ApiProperty() @IsInt() @Min(0) @Max(2147483647) expected_version!: number;
  @ApiProperty({ format: "uuid" }) @IsUUID() request_key!: string;
}
class SaveBeneficiary {
  @ApiProperty({ format: "uuid" }) @IsUUID() intent_id!: string;
}
class QuoteBody {
  @ApiPropertyOptional({ enum: ["IMPS", "NEFT", "RTGS", "UPI"] })
  @IsOptional()
  @IsIn(["IMPS", "NEFT", "RTGS", "UPI"])
  payout_mode?: "IMPS" | "NEFT" | "RTGS" | "UPI";
  @ApiProperty({ type: "integer", minimum: 10000 })
  @IsInt()
  @Min(10000)
  @Max(1000000)
  amount_paise!: number;
  @ApiProperty({ enum: ["INR"] }) @IsIn(["INR"]) currency!: "INR";
  @ApiProperty({ format: "uuid" }) @IsUUID() payout_method_id!: string;
  @ApiProperty({ type: "integer" })
  @IsInt()
  @Min(1)
  @Max(2147483647)
  payout_method_version!: number;
}
class CreateBody {
  @ApiProperty({ format: "uuid" }) @IsUUID() quote_id!: string;
}
class IntentBody extends CreateBody {
  @ApiProperty({ format: "uuid" }) @IsUUID() request_key!: string;
}
const key = (v: string | undefined) => {
  if (!v || !isUUID(v)) throw new ApiError("VALIDATION_FAILED", 422);
  return v;
};
const token = (v: string | undefined) => {
  if (!v || v.length > 512) throw new ApiError("STEP_UP_REQUIRED", 401);
  return v;
};
@ApiTags("payouts")
@ApiBearerAuth()
@Controller("host")
export class PayoutsController {
  constructor(
    @Inject(FinancialKycService) readonly kyc: FinancialKycService,
    @Inject(WithdrawalsService) readonly withdrawals: WithdrawalsService,
  ) {}
  @Get("kyc")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostGetFinancialKyc" })
  @ApiOkResponse({ type: FinancialKycInfoResponse })
  info(@Req() r: AuthenticatedRequest) {
    return this.kyc.info(r.principal.user);
  }
  @Post("kyc")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostSubmitFinancialKyc" })
  @ApiOkResponse({ type: FinancialKycActionResponse })
  act(@Req() r: AuthenticatedRequest, @Body() b: KycAction) {
    return this.kyc.act(r.principal, b.action, b.revision);
  }
  @Post("kyc/documents")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostAttachKycDocument" })
  @ApiOkResponse({ type: AttachKycDocumentResponse })
  async attach(@Req() r: AuthenticatedRequest, @Body() b: DocumentBody) {
    await this.kyc.attach(r.principal, b.upload_id, b.revision);
    return { attached: true };
  }
  @Get("payout-method")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostGetPayoutMethod" })
  @ApiOkResponse({ type: PayoutMethodInfoResponse })
  method(@Req() r: AuthenticatedRequest) {
    return this.kyc.methodInfo(r.principal.user);
  }
  @Get("payout-method/by-request/:key")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostFindPayoutMethodByRequest" })
  @ApiOkResponse({ type: PayoutMethodByRequestResponse })
  methodByKey(
    @Req() r: AuthenticatedRequest,
    @Param("key", new ParseUUIDPipe()) k: string,
  ) {
    return this.kyc.methodByKey(r.principal.user, k);
  }
  @Post("payout-method/intents")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostPreparePayoutMethod" })
  @ApiOkResponse({ type: PayoutIntentResponse })
  methodIntent(@Req() r: AuthenticatedRequest, @Body() b: BeneficiaryBody) {
    return this.kyc.methodIntent(r.principal, b);
  }
  @Post("payout-method")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostSavePayoutMethod" })
  @ApiOkResponse({ type: SavePayoutMethodResponse })
  @ApiHeader({ name: "Idempotency-Key", required: true })
  @ApiHeader({ name: "X-Step-Up-Token", required: true })
  save(
    @Req() r: AuthenticatedRequest,
    @Body() b: SaveBeneficiary,
    @Headers("idempotency-key") k: string,
    @Headers("x-step-up-token") t: string,
  ) {
    return this.kyc.saveMethod(r.principal, b.intent_id, key(k), token(t));
  }
  @Get("withdrawals/options")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostGetWithdrawalOptions" })
  @ApiOkResponse({ type: WithdrawalOptionsResponse })
  options(@Req() r: AuthenticatedRequest) {
    return this.withdrawals.options(r.principal.user);
  }
  @Post("withdrawals/quote")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostQuoteWithdrawal" })
  @ApiOkResponse({ type: QuoteWithdrawalResponse })
  quote(@Req() r: AuthenticatedRequest, @Body() b: QuoteBody) {
    return this.withdrawals.quote(
      r.principal,
      b.amount_paise,
      b.payout_method_id,
      b.payout_method_version,
      b.payout_mode,
    );
  }
  @Post("withdrawals/intents")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostPrepareWithdrawal" })
  @ApiOkResponse({ type: PayoutIntentResponse })
  intent(@Req() r: AuthenticatedRequest, @Body() b: IntentBody) {
    return this.withdrawals.intent(r.principal, b.quote_id, b.request_key);
  }
  @Post("withdrawals")
  @HttpCode(200)
  @ApiOperation({ operationId: "hostCreateWithdrawal" })
  @ApiOkResponse({ type: GetWithdrawalResponse })
  @ApiHeader({ name: "Idempotency-Key", required: true })
  @ApiHeader({ name: "X-Step-Up-Token", required: true })
  create(
    @Req() r: AuthenticatedRequest,
    @Body() b: CreateBody,
    @Headers("idempotency-key") k: string,
    @Headers("x-step-up-token") t: string,
  ) {
    return this.withdrawals.create(r.principal, b.quote_id, key(k), token(t));
  }
  @Get("withdrawals/by-request/:key")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostFindWithdrawalByRequest" })
  @ApiOkResponse({ type: WithdrawalByRequestResponse })
  byKey(
    @Req() r: AuthenticatedRequest,
    @Param("key", new ParseUUIDPipe()) k: string,
  ) {
    return this.withdrawals.byKey(r.principal.user, k);
  }
  @Get("withdrawals")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostListWithdrawals" })
  @ApiOkResponse({ type: WithdrawalPageResponse })
  list(@Req() r: AuthenticatedRequest, @Query("cursor") c?: string) {
    return this.withdrawals.list(r.principal.user, c);
  }
  @Get("withdrawals/:id")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "hostGetWithdrawal" })
  @ApiOkResponse({ type: GetWithdrawalResponse })
  get(
    @Req() r: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.withdrawals.get(r.principal.user, id);
  }
}
@ApiTags("payouts")
@Controller("webhooks")
export class RazorpayXWebhookController {
  constructor(
    @Inject(WithdrawalsService) readonly withdrawals: WithdrawalsService,
  ) {}
  @Post("razorpayx")
  @Public()
  @HttpCode(200)
  @ApiOperation({ operationId: "razorpayXPayoutWebhook" })
  @ApiOkResponse({ type: PayoutWebhookResponse })
  async webhook(
    @Req() r: AuthenticatedRequest & { rawBody?: Buffer },
    @Headers("x-razorpay-signature") signature: string,
    @Headers("x-razorpay-event-id") id: string,
  ) {
    if (!r.rawBody) throw new ApiError("PAYOUT_SIGNATURE_INVALID", 400);
    await this.withdrawals.webhook(r.rawBody, signature ?? "", id ?? "");
    return { received: true };
  }
}
