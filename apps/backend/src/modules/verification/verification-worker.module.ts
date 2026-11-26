import { Module } from '@nestjs/common';
import { UploadsModule } from '../uploads/uploads.module.js';
import { MediaScanner } from '../uploads/infrastructure/media-scanner.js';
import { ProcessVerificationMediaJob } from './jobs/process-verification-media.job.js';
import { VerificationMaintenanceJob } from './jobs/verification-maintenance.job.js';
@Module({
  imports: [UploadsModule],
  providers: [MediaScanner, ProcessVerificationMediaJob, VerificationMaintenanceJob],
})
export class VerificationWorkerModule {}
