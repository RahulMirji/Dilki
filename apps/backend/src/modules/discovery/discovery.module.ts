import { Module } from '@nestjs/common';
import { DiscoveryController } from './api/discovery.controller.js';
import { ListHostsUseCase } from './application/list-hosts.use-case.js';

@Module({
  controllers: [DiscoveryController],
  providers: [ListHostsUseCase],
})
export class DiscoveryModule {}
