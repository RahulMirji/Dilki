export * from './notifications.module.js';
// Future push senders read the effective choice through this service; see the preferences doc.
export { NotificationPreferencesService } from './application/notification-preferences.service.js';

export { OutboundDelivery, OutboundFailure } from './infrastructure/outbound-delivery.js';
