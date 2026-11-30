import { Module } from '@nestjs/common';
import { NotificationsController } from './api/notifications.controller.js';
import { NotificationPreferencesService } from './application/notification-preferences.service.js';

@Module({
  controllers: [NotificationsController],
  providers: [NotificationPreferencesService],
  exports: [NotificationPreferencesService],
})
export class NotificationsModule {}
