import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { VerificationController } from './api/verification.controller.js';
import { VerificationService } from './application/verification.service.js';
@Module({
  imports: [AuthModule],
  controllers: [VerificationController],
  providers: [VerificationService],
})
export class VerificationModule {}
