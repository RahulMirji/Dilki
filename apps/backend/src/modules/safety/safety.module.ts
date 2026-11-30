import { Module } from '@nestjs/common';
import { BlocksModule } from '../blocks/blocks.module.js';
import { SafetyController } from './api/safety.controller.js';
import { ReportsService } from './application/reports.service.js';

@Module({
  imports: [BlocksModule],
  controllers: [SafetyController],
  providers: [ReportsService],
})
export class SafetyModule {}
