import { OutboundDelivery } from "./infrastructure/outbound-delivery.js";
import { NoticesController } from "./api/notices.controller.js";
import { Module } from "@nestjs/common";
import { NotificationsController } from "./api/notifications.controller.js";
import { NotificationPreferencesService } from "./application/notification-preferences.service.js";

@Module({
  controllers: [NotificationsController, NoticesController],
  providers: [NotificationPreferencesService, OutboundDelivery],
  exports: [NotificationPreferencesService, OutboundDelivery],
})
export class NotificationsModule {}
