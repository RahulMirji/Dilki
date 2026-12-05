import {
  Controller,
  Headers,
  HttpCode,
  Inject,
  Post,
  Req,
  type RawBodyRequest,
} from "@nestjs/common";
import { ApiOperation } from "@nestjs/swagger";
import type { FastifyRequest } from "fastify";
import { Public } from "../../../../platform/auth/public-routes.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
import { WalletService } from "../../application/wallet.service.js";
@Controller("webhooks")
export class WalletWebhooksController {
  constructor(@Inject(WalletService) private readonly wallet: WalletService) {}
  @Post("razorpay")
  @Public()
  @HttpCode(200)
  @ApiOperation({ operationId: "walletRazorpayWebhook" })
  async receive(
    @Req() req: RawBodyRequest<FastifyRequest>,
    @Headers("x-razorpay-signature") signature: string,
    @Headers("x-razorpay-event-id") event: string,
  ) {
    if (
      !req.rawBody ||
      typeof signature !== "string" ||
      typeof event !== "string"
    )
      throw new ApiError("PAYMENT_SIGNATURE_INVALID");
    await this.wallet.webhook(req.rawBody, signature, event);
    return { received: true };
  }
}
