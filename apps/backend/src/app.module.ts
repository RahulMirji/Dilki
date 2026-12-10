import { HelpModule } from "./modules/help/index.js";
import { RelationshipsModule } from "./modules/relationships/index.js";
import { type DynamicModule, Module } from "@nestjs/common";
import { PlatformModule } from "./platform/platform.module.js";
import { HealthController } from "./platform/health/api/health.controller.js";
import { GetLivenessUseCase } from "./platform/health/application/get-liveness.use-case.js";
import { GetReadinessUseCase } from "./platform/health/application/get-readiness.use-case.js";
import { AuthModule } from "./modules/auth/auth.module.js";
import { AccountModule } from "./modules/account/account.module.js";
import { AdminAccessModule } from "./modules/admin-access/index.js";
import { LegalModule } from "./modules/legal/legal.module.js";
import { UsersModule } from "./modules/users/users.module.js";
import { AdminUsersModule } from "./modules/users/admin/admin-users.module.js";
import {
  LocalUploadsModule,
  UploadsModule,
} from "./modules/uploads/uploads.module.js";
import { DiscoveryModule } from "./modules/discovery/discovery.module.js";
import { WalletModule } from "./modules/wallet/wallet.module.js";
import { VerificationModule } from "./modules/verification/verification.module.js";
import { HostsModule } from "./modules/hosts/hosts.module.js";
import { LeaderboardModule } from "./modules/leaderboard/leaderboard.module.js";
import { CallsModule } from "./modules/calls/index.js";
import { ChatModule } from "./modules/chat/chat.module.js";
import { BlocksModule } from "./modules/blocks/blocks.module.js";
import { NotificationsModule } from "./modules/notifications/notifications.module.js";
import { SafetyModule } from "./modules/safety/safety.module.js";
import { ConfigController } from "./modules/config/api/config.controller.js";
import { GetPublicConfigUseCase } from "./modules/config/application/get-public-config.use-case.js";
import { DevicesController } from "./modules/devices/api/devices.controller.js";
import { UpsertDeviceUseCase } from "./modules/devices/application/upsert-device.use-case.js";

@Module({
  imports: [
    PlatformModule,
    AuthModule,
    AccountModule,
    AdminAccessModule,
    LegalModule,
    UsersModule,
    AdminUsersModule,
    UploadsModule,
    DiscoveryModule,
    WalletModule,
    VerificationModule,
    HostsModule,
    LeaderboardModule,
    CallsModule,
    ChatModule,
    BlocksModule,
    SafetyModule,
    NotificationsModule,
    HelpModule,
    RelationshipsModule,
  ],
  controllers: [HealthController, ConfigController, DevicesController],
  providers: [
    GetLivenessUseCase,
    GetReadinessUseCase,
    GetPublicConfigUseCase,
    UpsertDeviceUseCase,
  ],
})
export class AppModule {
  static register(localMedia = false): DynamicModule {
    return {
      module: AppModule,
      imports: localMedia ? [LocalUploadsModule] : [],
    };
  }
}
