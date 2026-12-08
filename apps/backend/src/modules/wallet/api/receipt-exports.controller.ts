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
  Req,
} from "@nestjs/common";
import {
  ApiAcceptedResponse,
  ApiBearerAuth,
  ApiHeader,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import { isUUID } from "class-validator";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { ReceiptExportsService } from "../application/receipt-exports.service.js";
import {
  ReceiptEmailChallengeRequest,
  ReceiptEmailVerifyRequest,
  ReceiptExportRequest,
  ReceiptEmailChallengeResponse,
  ReceiptEmailVerifyResponse,
  ReceiptExportStatusResponse,
} from "./dto/receipt-export.dto.js";
@ApiTags("wallet")
@ApiBearerAuth()
@Controller("wallet/receipts")
export class ReceiptExportsController {
  constructor(
    @Inject(ReceiptExportsService)
    private readonly exports: ReceiptExportsService,
  ) {}
  @Post("email-challenges")
  @HttpCode(200)
  @ApiOperation({ operationId: "walletReceiptEmailChallenge" })
  @ApiOkResponse({ type: ReceiptEmailChallengeResponse })
  challenge(
    @Req() req: AuthenticatedRequest,
    @Body() body: ReceiptEmailChallengeRequest,
  ) {
    return this.exports.challenge(req.principal, body.email);
  }
  @Post("email-challenges/:id/verify")
  @HttpCode(200)
  @ApiOperation({ operationId: "walletReceiptEmailVerify" })
  @ApiOkResponse({ type: ReceiptEmailVerifyResponse })
  verify(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: ReceiptEmailVerifyRequest,
  ) {
    return this.exports.verify(req.principal, id, body.code);
  }
  @Post("export")
  @HttpCode(202)
  @ApiOperation({ operationId: "walletExportReceipts" })
  @ApiHeader({
    name: "Idempotency-Key",
    required: true,
    schema: { type: "string", format: "uuid" },
  })
  @ApiAcceptedResponse({ type: ReceiptExportStatusResponse })
  export(
    @Req() req: AuthenticatedRequest,
    @Body() body: ReceiptExportRequest,
    @Headers("idempotency-key") key?: string,
  ) {
    if (!key || !isUUID(key)) throw new ApiError("VALIDATION_FAILED", 422);
    return this.exports.create(req.principal, body, key);
  }
  @Get("exports/:id")
  @ApiOperation({ operationId: "walletGetReceiptExport" })
  @ApiOkResponse({ type: ReceiptExportStatusResponse })
  status(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.exports.status(req.principal.user, id);
  }
}
