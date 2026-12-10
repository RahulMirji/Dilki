import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Inject,
  Post,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiHeader,
  ApiOkResponse,
  ApiOperation,
  ApiProperty,
  ApiTags,
} from "@nestjs/swagger";
import { IsIn, IsString, IsUUID, Matches, ValidateIf } from "class-validator";
import {
  PayoutStepUpService,
  type PayoutStepUpPurpose,
} from "../payouts/application/payout-step-up.service.js";
import { RestrictedAllowed } from "../../platform/auth/public-routes.js";
import {
  clientContext,
  type AuthenticatedRequest,
} from "../../platform/http/client-context.js";
import { SessionStateResponse } from "../auth/api/dto/session.response.js";
import { AccountService } from "./account.service.js";

class StepUpPurpose {
  @ApiProperty({
    enum: ["ACCOUNT_DELETION", "WITHDRAWAL", "PAYOUT_METHOD_CHANGE"],
  })
  @IsIn(["ACCOUNT_DELETION", "WITHDRAWAL", "PAYOUT_METHOD_CHANGE"])
  purpose!: string;
  @ApiProperty({ format: "uuid", required: false })
  @ValidateIf(
    (b: StepUpPurpose) =>
      b.purpose !== "ACCOUNT_DELETION" || b.intent_id !== undefined,
  )
  @IsUUID()
  intent_id?: string;
}
class VerifyStepUp extends StepUpPurpose {
  @ApiProperty({ format: "uuid" }) @IsUUID() challenge_id!: string;
  @ApiProperty({ pattern: "^\\d{6}$" })
  @IsString()
  @Matches(/^\d{6}$/)
  code!: string;
}
class PendingWithdrawal {
  @ApiProperty() display!: string;
}
export class AccountDeletionResponse {
  @ApiProperty() deletion_scheduled!: boolean;
  @ApiProperty() erasure_pending!: boolean;
  @ApiProperty() financial_reference!: string;
  @ApiProperty({ format: "date-time" }) delete_at!: string;
  @ApiProperty({ type: "integer", minimum: 1 }) days_left!: number;
  @ApiProperty({ type: "integer", minimum: 0 }) diamond_balance!: number;
  @ApiProperty() approved_host!: boolean;
  @ApiProperty({ type: PendingWithdrawal, nullable: true })
  pending_withdrawals!: PendingWithdrawal | null;
  @ApiProperty({ type: PendingWithdrawal, nullable: true })
  unpaid_host_earnings!: PendingWithdrawal | null;
  @ApiProperty() can_restore!: boolean;
  @ApiProperty({
    type: String,
    enum: ["ADMIN_ONLY", "RESTORE_LIMIT"],
    nullable: true,
  })
  restore_block_reason!: "ADMIN_ONLY" | "RESTORE_LIMIT" | null;
}
class DeleteResponse {
  @ApiProperty({ format: "date-time" }) delete_at!: string;
}
class RestoreResponse {
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
class Challenge {
  @ApiProperty({ format: "uuid" }) challenge_id!: string;
  @ApiProperty() masked_destination!: string;
  @ApiProperty({ type: "integer", enum: [6] }) code_length!: number;
  @ApiProperty({ type: "integer" }) resend_after_seconds!: number;
}
class SendStepUpResponse {
  @ApiProperty({ type: Challenge }) challenge!: Challenge;
  @ApiProperty({ format: "uuid", required: false }) intent_id?: string;
}
class VerifyStepUpResponse {
  @ApiProperty() step_up_token!: string;
}

@ApiTags("account")
@ApiBearerAuth()
@Controller("account")
export class AccountController {
  constructor(
    @Inject(AccountService) private readonly accounts: AccountService,
  ) {}
  @Get("deletion")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "accountGetDeletion" })
  @ApiOkResponse({ type: AccountDeletionResponse })
  details(@Req() r: AuthenticatedRequest) {
    return this.accounts.details(r.principal.user.id, r.principal.session.id);
  }
  @Post("delete")
  @HttpCode(200)
  @ApiHeader({ name: "X-Step-Up-Token", required: true })
  @ApiOperation({ operationId: "accountDelete" })
  @ApiOkResponse({ type: DeleteResponse })
  delete(
    @Headers("x-step-up-token") token: string | undefined,
    @Req() r: AuthenticatedRequest,
  ) {
    return this.accounts.delete(
      r.principal.user.id,
      r.principal.session.id,
      token,
      clientContext(r),
    );
  }
  @Post("restore")
  @HttpCode(200)
  @RestrictedAllowed()
  @ApiOperation({ operationId: "accountRestore" })
  @ApiOkResponse({ type: RestoreResponse })
  restore(@Req() r: AuthenticatedRequest) {
    return this.accounts.restore(
      r.principal.user.id,
      r.principal.session.id,
      clientContext(r),
    );
  }
}
@ApiTags("auth")
@ApiBearerAuth()
@Controller("auth/step-up")
export class AccountStepUpController {
  constructor(
    @Inject(AccountService) private readonly accounts: AccountService,
    @Inject(PayoutStepUpService) private readonly payouts: PayoutStepUpService,
  ) {}
  @Post("send")
  @HttpCode(200)
  @ApiOperation({ operationId: "authSendAccountStepUp" })
  @ApiOkResponse({ type: SendStepUpResponse })
  send(@Body() body: StepUpPurpose, @Req() r: AuthenticatedRequest) {
    if (body.purpose !== "ACCOUNT_DELETION")
      return this.payouts.send(
        r.principal.user.id,
        r.principal.session.id,
        clientContext(r),
        body.purpose as PayoutStepUpPurpose,
        body.intent_id!,
      );
    return this.accounts.send(
      r.principal.user.id,
      r.principal.session.id,
      clientContext(r),
    );
  }
  @Post("verify")
  @HttpCode(200)
  @ApiOperation({ operationId: "authVerifyAccountStepUp" })
  @ApiOkResponse({ type: VerifyStepUpResponse })
  verify(@Body() body: VerifyStepUp, @Req() r: AuthenticatedRequest) {
    if (body.purpose !== "ACCOUNT_DELETION")
      return this.payouts.verify(
        r.principal.user.id,
        r.principal.session.id,
        clientContext(r),
        body.purpose as PayoutStepUpPurpose,
        body.intent_id!,
        body.challenge_id,
        body.code,
      );
    return this.accounts.verify(
      r.principal.user.id,
      r.principal.session.id,
      clientContext(r),
      body.challenge_id,
      body.code,
    );
  }
}
