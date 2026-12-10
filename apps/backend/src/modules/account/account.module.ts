import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module.js";
import { WalletModule } from "../wallet/wallet.module.js";
import {
  AccountController,
  AccountStepUpController,
} from "./account.controller.js";
import { AccountService } from "./account.service.js";
import { PayoutsModule } from '../payouts/payouts.module.js';

@Module({
  imports: [AuthModule, WalletModule, PayoutsModule],
  controllers: [AccountController, AccountStepUpController],
  providers: [AccountService],
})
export class AccountModule {}
