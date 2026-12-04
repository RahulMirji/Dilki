import { Module } from "@nestjs/common";
import { PlatformModule } from "./platform/platform.module.js";
import { PurgeExpiredSessionsJob } from "./modules/auth/jobs/purge-expired-sessions.job.js";
import { MediaWorkerModule } from "./modules/uploads/media-worker.module.js";
import { VerificationWorkerModule } from "./modules/verification/verification-worker.module.js";
import { CallsWorkerModule } from "./modules/calls/calls-worker.module.js";
import { ChatWorkerModule } from "./modules/chat/chat-worker.module.js";

@Module({
  imports: [
    PlatformModule,
    MediaWorkerModule,
    VerificationWorkerModule,
    CallsWorkerModule,
    ChatWorkerModule,
  ],
  providers: [PurgeExpiredSessionsJob],
})
export class WorkerModule {}
