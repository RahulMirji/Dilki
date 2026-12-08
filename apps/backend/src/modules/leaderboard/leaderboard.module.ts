import { Module } from "@nestjs/common";
import { WalletModule } from "../wallet/wallet.module.js";
import { LeaderboardController } from "./api/leaderboard.controller.js";
import { GetHostLeaderboardUseCase } from "./application/get-host-leaderboard.use-case.js";
@Module({
  imports: [WalletModule],
  controllers: [LeaderboardController],
  providers: [GetHostLeaderboardUseCase],
})
export class LeaderboardModule {}
