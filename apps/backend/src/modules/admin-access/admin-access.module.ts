import { Module } from "@nestjs/common";
import { AdminAccessController } from "./api/admin-access.controller.js";
import { AdminSessionGuard } from "./api/admin-session.guard.js";
import { AdminAuthService } from "./application/admin-auth.service.js";
import { AdminDatabase } from "./infrastructure/admin-database.js";
import { AdminEmail } from "./infrastructure/admin-email.js";
import { AdminOtpStore } from "./infrastructure/admin-otp.store.js";

@Module({
  controllers: [AdminAccessController],
  providers: [
    AdminDatabase,
    AdminEmail,
    AdminOtpStore,
    AdminAuthService,
    AdminSessionGuard,
  ],
  exports: [AdminDatabase, AdminAuthService, AdminSessionGuard],
})
export class AdminAccessModule {}
