import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module.js";
import { WalletModule } from "../wallet/wallet.module.js";
import {
  AccountController,
  AccountStepUpController,
} from "./account.controller.js";
import { AccountService } from "./account.service.js";

@Module({
  imports: [AuthModule, WalletModule],
  controllers: [AccountController, AccountStepUpController],
  providers: [AccountService],
})
export class AccountModule {}
