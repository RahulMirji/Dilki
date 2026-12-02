import { Module } from '@nestjs/common';
import { DiscoveryController } from './api/discovery.controller.js';
import { ListHostsUseCase } from './application/list-hosts.use-case.js';
import { UploadsModule } from '../uploads/uploads.module.js';
import { CallsModule } from '../calls/index.js';

@Module({
  imports: [UploadsModule, CallsModule],
  controllers: [DiscoveryController],
  providers: [ListHostsUseCase],
})
export class DiscoveryModule {}
