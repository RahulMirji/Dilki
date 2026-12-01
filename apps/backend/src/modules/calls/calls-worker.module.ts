import { Module } from "@nestjs/common";
import { CallsModule } from "./calls.module.js";
import { ReapCallsJob } from "./jobs/reap-calls.job.js";
import { SendCallPushJob } from "./jobs/send-call-push.job.js";
import { FcmCallSender } from "./infrastructure/fcm-call-sender.js";
@Module({ imports: [CallsModule], providers: [ReapCallsJob, FcmCallSender, SendCallPushJob] })
export class CallsWorkerModule {}
