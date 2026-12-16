import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module.js";
import { UploadsModule } from "../uploads/uploads.module.js";
import { AdminAccessModule } from "../admin-access/admin-access.module.js";
import {
  PayoutsController,
  RazorpayXWebhookController,
} from "./api/payouts.controller.js";
import { PayoutAccess } from "./application/payout-access.js";
import { PayoutCrypto } from "./infrastructure/payout-crypto.js";
import { RazorpayXGateway } from "./infrastructure/razorpayx-gateway.js";
import { FinancialKycService } from "./application/financial-kyc.service.js";
import { PayoutStepUpService } from "./application/payout-step-up.service.js";
import { WithdrawalsService } from "./application/withdrawals.service.js";
import { PayoutReviewService } from "./application/payout-review.service.js";
import { FinancialAdminService } from "./application/financial-admin.service.js";
import { PayoutReviewController } from "./api/payout-review.controller.js";
@Module({
  imports: [AuthModule, UploadsModule, AdminAccessModule],
  controllers: [
    PayoutsController,
    RazorpayXWebhookController,
    PayoutReviewController,
  ],
  providers: [
    PayoutAccess,
    PayoutCrypto,
    RazorpayXGateway,
    FinancialKycService,
    PayoutStepUpService,
    WithdrawalsService,
    PayoutReviewService,
    FinancialAdminService,
  ],
  exports: [
    PayoutStepUpService,
    FinancialKycService,
    WithdrawalsService,
    FinancialAdminService,
  ],
})
export class PayoutsModule {}
