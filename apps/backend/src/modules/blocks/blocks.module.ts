import { Module } from '@nestjs/common';
import { UploadsModule } from '../uploads/uploads.module.js';
import { BlocksController } from './api/blocks.controller.js';
import { BlockEvents } from './application/block-events.js';
import { BlocksService } from './application/blocks.service.js';
import { InteractionGuard } from './application/interaction-guard.js';

@Module({
  imports: [UploadsModule],
  controllers: [BlocksController],
  providers: [BlocksService, BlockEvents, InteractionGuard],
  exports: [BlocksService, BlockEvents, InteractionGuard],
})
export class BlocksModule {}
