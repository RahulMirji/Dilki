import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module.js";
import { BlocksModule } from "../blocks/blocks.module.js";
import { UploadsModule } from "../uploads/uploads.module.js";
import { ChatConfig } from "./domain/chat-config.js";
import { ChatService } from "./application/chat.service.js";
import {
  ChatController,
  ChatPreferencesController,
  ChatRequestsController,
} from "./api/chat.controller.js";
import { ChatRealtime } from "./api/chat-realtime.js";

@Module({
  imports: [AuthModule, BlocksModule, UploadsModule],
  controllers: [
    ChatController,
    ChatPreferencesController,
    ChatRequestsController,
  ],
  providers: [ChatConfig, ChatService, ChatRealtime],
  exports: [ChatConfig, ChatService],
})
export class ChatModule {}
