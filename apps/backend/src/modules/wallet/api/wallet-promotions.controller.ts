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
  ApiPropertyOptional,
  ApiTags,
} from "@nestjs/swagger";
import { IsOptional, IsUUID, isUUID } from "class-validator";
import { WalletService } from "../application/wallet.service.js";
import { PromotionService } from "../application/promotion.service.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import {
  SpinWheelResponse,
  SpinPrizeResponse,
  PromotionRewardsResponse,
  RechargeQuoteResponse,
} from "./dto/promotions.dto.js";

export class SpinRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() version!: string;
}
export class RechargeQuoteRequest {
  @ApiProperty({ format: "uuid" }) @IsUUID() bundle_id!: string;
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  reward_id?: string;
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  campaign_version?: string;
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  pricing_version?: string;
}
@ApiBearerAuth()
@ApiTags("wallet")
@Controller("wallet")
export class WalletPromotionsController {
  constructor(
    @Inject(WalletService) private readonly wallet: WalletService,
    @Inject(PromotionService) private readonly promos: PromotionService,
  ) {}
  @Get("spin")
  @ApiOperation({ operationId: "walletGetSpin" })
  @ApiOkResponse({ type: SpinWheelResponse })
  wheel(@Req() req: AuthenticatedRequest) {
    this.wallet.assertUser(req.principal.user);
    return this.promos.wheel(req.principal.user.id);
  }
  @Post("spin")
  @HttpCode(200)
  @ApiOperation({ operationId: "walletSpin" })
  @ApiHeader({name:'Idempotency-Key',required:true,schema:{type:'string',format:'uuid'}})
  @ApiOkResponse({ type: SpinPrizeResponse })
  spin(
    @Req() req: AuthenticatedRequest,
    @Body() body: SpinRequest,
    @Headers("idempotency-key") key: string,
  ) {
    this.wallet.assertUser(req.principal.user);
    if (!isUUID(key)) throw new ApiError("VALIDATION_FAILED");
    return this.promos.spin(req.principal.user.id, body.version, key);
  }
  @Get("rewards")
  @ApiOperation({ operationId: "walletGetRewards" })
  @ApiOkResponse({ type: PromotionRewardsResponse })
  rewards(@Req() req: AuthenticatedRequest) {
    this.wallet.assertUser(req.principal.user);
    return this.promos.rewards(req.principal.user.id);
  }
  @Post("recharge-quotes")
  @HttpCode(200)
  @ApiOperation({ operationId: "walletCreateRechargeQuote" })
  @ApiOkResponse({ type: RechargeQuoteResponse })
  quote(@Req() req: AuthenticatedRequest, @Body() body: RechargeQuoteRequest) {
    this.wallet.assertUser(req.principal.user);
    return this.promos.quote(
      req.principal.user.id,
      body.bundle_id,
      body.reward_id,
      body.campaign_version,
      body.pricing_version,
    );
  }
}
