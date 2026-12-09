import { CallRatingsService } from './application/call-ratings.service.js';
import { RelationshipsModule } from '../relationships/index.js';
import { Module } from "@nestjs/common";
import { HostCallHistoryService } from "./application/host-call-history.service.js";
import { QuickMatchService } from "./application/quick-match.service.js";
import { CallsController } from "./api/calls.controller.js";
import { CallsService } from "./application/calls.service.js";
import { CallRtc } from "./application/ports.js";
import { CallConfig } from "./infrastructure/call-config.js";
import { LivekitProvider } from "./infrastructure/livekit.provider.js";
import { PrismaCallsRepository } from "./infrastructure/prisma-calls.repository.js";
import { UploadsModule } from "../uploads/uploads.module.js";
import { BlocksModule } from "../blocks/index.js";
import {CallsWebhooksController} from './api/webhooks/webhooks-calls.controller.js';
@Module({
  imports: [UploadsModule, BlocksModule, RelationshipsModule],
  controllers: [CallsController,CallsWebhooksController],
  providers: [
    CallRatingsService,
    CallConfig,
    HostCallHistoryService,
    PrismaCallsRepository,
    CallsService,
    QuickMatchService,
    { provide: CallRtc, useClass: LivekitProvider },
  ],
  exports: [CallsService, CallConfig, HostCallHistoryService],
})
export class CallsModule {}
