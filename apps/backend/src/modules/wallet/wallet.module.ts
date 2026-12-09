import { ReceiptExportsService } from './application/receipt-exports.service.js';
import { ReceiptExportsController } from './api/receipt-exports.controller.js';
import { NotificationsModule } from '../notifications/index.js';
import { PromotionsAdminController } from "./api/admin/promotions.controller.js";
import { PromotionService } from "./application/promotion.service.js";
import { WalletPromotionsController } from "./api/wallet-promotions.controller.js";
import { Global, Module } from "@nestjs/common";
import { WalletController } from "./api/wallet.controller.js";
import { WalletService } from "./application/wallet.service.js";
import { RazorpayGateway } from "./infrastructure/razorpay-gateway.js";
import { WalletWebhooksController } from "./api/webhooks/webhooks-wallet.controller.js";
import { UsageBilling } from "./application/usage-billing.service.js";
import { AdminAccessModule } from "../admin-access/admin-access.module.js";
import { CommerceController } from "./api/admin/commerce.controller.js";
import { HostEarningsController } from "./api/host-earnings.controller.js";
import { HostEarningsService } from "./application/host-earnings.service.js";

@Global()
@Module({
  imports: [AdminAccessModule, NotificationsModule],
  controllers: [
    PromotionsAdminController,
    WalletPromotionsController,
    WalletController,
    ReceiptExportsController,
    WalletWebhooksController,
    CommerceController,
    HostEarningsController,
  ],
  providers: [
    ReceiptExportsService,
    PromotionService,
    WalletService,
    RazorpayGateway,
    UsageBilling,
    HostEarningsService,
  ],
  exports: [ReceiptExportsService, PromotionService, WalletService, UsageBilling],
})
export class WalletModule {}
