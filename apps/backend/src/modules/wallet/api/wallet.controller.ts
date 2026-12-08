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
  Query,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiHeader,
  ApiOkResponse,
  ApiOperation,
  ApiQuery,
  ApiTags,
} from "@nestjs/swagger";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { GetWalletOfferResponse } from "./dto/get-wallet-offer.response.js";
import { WalletService } from "../application/wallet.service.js";
import {
  CreateWalletOrderRequest,
  VerifyWalletOrderRequest,
  WalletBalanceResponse,
  WalletCatalogResponse,
  WalletPricingResponse,
  WalletCreateOrderResponse,
  WalletOrderResponse,
  WalletOrdersResponse,
  WalletTransactionsResponse,
  WalletTransactionResponse,
} from "./dto/wallet-commerce.dto.js";
import { RestrictedAllowed } from "../../../platform/auth/public-routes.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { isUUID } from "class-validator";

@ApiTags("wallet")
@ApiBearerAuth()
@Controller("wallet")
export class WalletController {
  constructor(@Inject(WalletService) private readonly wallet: WalletService) {}
  @Get("pricing")
  @ApiOperation({ operationId: "walletGetPricing" })
  @ApiQuery({name:"mode",required:false,enum:["voice","video"]})
  @ApiOkResponse({ type: WalletPricingResponse })
  async pricing(@Req() req: AuthenticatedRequest,@Query("mode") mode?:string) {
    if (!this.wallet.admits(req.principal.user.id))
      return { enabled: false, pricing_version: null };
    if(mode!==undefined&&mode!=="voice"&&mode!=="video")throw new ApiError("VALIDATION_FAILED",422);
    const p = await this.wallet.pricingForService(req.principal.user.id,mode??"voice");
    const video=await this.wallet.pricingForService(req.principal.user.id,"video");
    return {
      enabled: true,
      pricing_version: p.id,
      subunits_per_diamond: Number(p.subunits_per_diamond),
      voice_rate: Number(p.voice_subunits_per_minute / p.subunits_per_diamond),
      video_rate: Number(video.video_subunits_per_minute / video.subunits_per_diamond),
    };
  }
  @Get("store")
  @ApiOperation({ operationId: "walletGetStore" })
  @ApiOkResponse({ type: WalletCatalogResponse })
  catalog(@Req() req: AuthenticatedRequest) {
    return this.wallet.catalog(req.principal.user);
  }
  @Get()
  @ApiOperation({ operationId: "walletGetBalance" })
  @ApiOkResponse({ type: WalletBalanceResponse })
  balance(@Req() req: AuthenticatedRequest) {
    this.wallet.assertUser(req.principal.user);
    return this.wallet.balance(req.principal.user.id);
  }
  @Post("orders")
  @HttpCode(200)
  @ApiOperation({ operationId: "walletCreateOrder" })
  @ApiHeader({name:'Idempotency-Key',required:true,schema:{type:'string',format:'uuid'}})
  @ApiOkResponse({ type: WalletCreateOrderResponse })
  create(
    @Req() req: AuthenticatedRequest,
    @Body() body: CreateWalletOrderRequest,
    @Headers("idempotency-key") key: string,
  ) {
    if (!isUUID(key) || Boolean(body.bundle_id) === Boolean(body.quote_id))
      throw new ApiError("VALIDATION_FAILED");
    return this.wallet.createOrder(
      req.principal.user,
      body.bundle_id ?? "",
      key,
      body.quote_id,
    );
  }
  @Post("orders/:id/checkout/close")
  @HttpCode(200)
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletCloseCheckout" })
  @ApiOkResponse({ type: WalletOrderResponse })
  closeCheckout(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.wallet.closeCheckout(req.principal.user, id);
  }
  @Post("orders/:id/verify")
  @HttpCode(200)
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletVerifyOrder" })
  @ApiOkResponse({ type: WalletOrderResponse })
  verify(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: VerifyWalletOrderRequest,
  ) {
    return this.wallet.verifyOrder(
      req.principal.user,
      id,
      body.razorpay_payment_id,
      body.razorpay_signature,
    );
  }
  @Get("orders/:id")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletGetOrder" })
  @ApiOkResponse({ type: WalletOrderResponse })
  order(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.wallet.getOrder(req.principal.user, id);
  }
  @Get("orders")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletListOrders" })
  @ApiOkResponse({ type: WalletOrdersResponse })
  orders(@Req() req: AuthenticatedRequest) {
    return this.wallet.listOrders(req.principal.user);
  }
  @Get("transactions")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletListTransactions" })
  @ApiOkResponse({ type: WalletTransactionsResponse })
  transactions(
    @Req() req: AuthenticatedRequest,
    @Query("tab") tab?: string,
    @Query("type") type?: string,
    @Query("status") status?: string,
    @Query("cursor") cursor?: string,
  ) {
    assertPostOnboardingAccess(req.principal.user);
    return this.wallet.listTransactions(req.principal.user, {
      tab,
      type,
      status,
      cursor,
    });
  }
  @Get("transactions/:id")
  @RestrictedAllowed()
  @ApiOperation({ operationId: "walletGetTransaction" })
  @ApiOkResponse({ type: WalletTransactionResponse })
  transaction(
    @Req() req: AuthenticatedRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    assertPostOnboardingAccess(req.principal.user);
    return this.wallet.transactionDetail(req.principal.user, id);
  }
  @Get("offer")
  @ApiOperation({ operationId: "walletGetOffer" })
  @ApiQuery({ name: "version", required: false, enum: ["2"] })
  @ApiOkResponse({ type: GetWalletOfferResponse })
  async offer(
    @Req() request: AuthenticatedRequest,
    @Query("version") version?: string,
  ) {
    assertPostOnboardingAccess(request.principal.user);
    if (
      version !== "2" ||
      !this.wallet.admits(request.principal.user.id) ||
      request.principal.user.role !== "USER"
    )
      return { offer: null };
    return this.wallet.promotions.offer(request.principal.user.id);
  }
}
