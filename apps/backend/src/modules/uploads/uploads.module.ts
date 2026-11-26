import { Module } from '@nestjs/common';
import { UploadsController } from './api/uploads.controller.js';
import { PublicMediaController } from './api/public-media.controller.js';
import { LocalUploadsController } from './api/local-uploads.controller.js';
import { AvatarUploadsService } from './application/avatar-uploads.service.js';
import { StorageProvider } from './infrastructure/storage.provider.js';
import { MediaConfig } from './infrastructure/media-config.js';
@Module({
  controllers: [UploadsController, PublicMediaController],
  providers: [MediaConfig, StorageProvider, AvatarUploadsService],
  exports: [MediaConfig, StorageProvider, AvatarUploadsService],
})
export class UploadsModule {}

@Module({
  imports: [UploadsModule],
  controllers: [LocalUploadsController],
})
export class LocalUploadsModule {}
