import { Module } from '@nestjs/common';
import { PlatformModule } from './platform/platform.module.js';
import { PurgeExpiredSessionsJob } from './modules/auth/jobs/purge-expired-sessions.job.js';

@Module({ imports: [PlatformModule], providers: [PurgeExpiredSessionsJob] })
export class WorkerModule {}
