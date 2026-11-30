import { Module } from "@nestjs/common";
import { CallsModule } from "./calls.module.js";
import { ReapCallsJob } from "./jobs/reap-calls.job.js";
@Module({ imports: [CallsModule], providers: [ReapCallsJob] })
export class CallsWorkerModule {}
