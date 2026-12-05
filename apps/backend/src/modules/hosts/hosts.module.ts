import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { LegalModule } from '../legal/legal.module.js';
import { CallsModule } from '../calls/calls.module.js';
import { HostsController } from './api/hosts.controller.js';
import { HostOnboardingService } from './application/host-onboarding.service.js';
@Module({
  imports: [AuthModule, LegalModule, CallsModule],
  controllers: [HostsController],
  providers: [HostOnboardingService],
})
export class HostsModule {}
