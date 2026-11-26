import { Module } from '@nestjs/common';
import { UploadsModule } from './uploads.module.js';
import { MediaScanner } from './infrastructure/media-scanner.js';
import { ProcessMediaJob } from './jobs/process-media.job.js';
import { CleanOrphanedMediaJob } from './jobs/clean-orphaned-media.job.js';
@Module({
  imports: [UploadsModule],
  providers: [MediaScanner, ProcessMediaJob, CleanOrphanedMediaJob],
})
export class MediaWorkerModule {}
