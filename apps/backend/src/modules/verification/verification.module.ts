import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { VerificationController } from './api/verification.controller.js';
import { VerificationService } from './application/verification.service.js';
import { AdminAccessModule } from '../admin-access/index.js';
import { UploadsModule } from '../uploads/uploads.module.js';
import { AdminVerificationService } from './application/admin/admin-verification.service.js';
import { AdminVerificationController } from './api/admin/admin-verification.controller.js';
@Module({
  imports: [AuthModule, AdminAccessModule, UploadsModule],
  controllers: [VerificationController, AdminVerificationController],
  providers: [VerificationService, AdminVerificationService],
})
export class VerificationModule {}
