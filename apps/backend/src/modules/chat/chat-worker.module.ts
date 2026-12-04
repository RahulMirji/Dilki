import { Module } from "@nestjs/common";
import { BlocksModule } from "../blocks/blocks.module.js";
import { NotificationsModule } from "../notifications/notifications.module.js";
import { FcmCallSender } from "../calls/infrastructure/fcm-call-sender.js";
import { ChatConfig } from "./domain/chat-config.js";
import { ChatMaintenanceJob } from "./jobs/chat-maintenance.job.js";

@Module({
  imports: [BlocksModule, NotificationsModule],
  providers: [ChatConfig, FcmCallSender, ChatMaintenanceJob],
})
export class ChatWorkerModule {}
