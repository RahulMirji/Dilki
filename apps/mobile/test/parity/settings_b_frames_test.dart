import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_view.dart';
import 'package:frndu_mobile/features/settings/notifications/quiet_hours_sheet.dart';

import '../support/frame_harness.dart';

// ------------------------------------------------------------------ 60 Notification Preferences

NotifCategory _c(NotifCategoryKey key, bool on, [NotifLock? lock]) => NotifCategory(key: key, enabled: on, lock: lock);

NotificationPrefs _userPrefs({bool presence = true}) => NotificationPrefs(
  groups: [
    NotifGroup(kind: NotifGroupKind.favouriteHosts, categories: [_c(NotifCategoryKey.presence, presence)]),
    NotifGroup(
      kind: NotifGroupKind.other,
      categories: [
        _c(NotifCategoryKey.chatMessages, true),
        _c(NotifCategoryKey.offers, false),
        _c(NotifCategoryKey.payments, true),
        _c(NotifCategoryKey.accountSafety, true, NotifLock.security),
      ],
    ),
  ],
  presenceFrequency: PresenceFrequency.all,
  quietHours: const QuietHours(from: '22:00', to: '08:00'),
);

final _hostPrefs = NotificationPrefs(
  groups: [
    NotifGroup(
      kind: NotifGroupKind.hostAlerts,
      categories: [
        _c(NotifCategoryKey.incomingCalls, true, NotifLock.online),
        _c(NotifCategoryKey.chatMessages, true),
        _c(NotifCategoryKey.chatRequests, true),
        _c(NotifCategoryKey.payoutsKyc, true, NotifLock.security),
      ],
    ),
    NotifGroup(
      kind: NotifGroupKind.other,
      categories: [_c(NotifCategoryKey.offers, false), _c(NotifCategoryKey.accountSafety, true, NotifLock.security)],
    ),
  ],
  presenceFrequency: null,
  quietHours: const QuietHours(from: '22:00', to: '08:00'),
);

Widget _notif(NotificationPrefs prefs, {bool osOff = false, String? toast}) => NotificationPrefsView(
  state: NotifPrefsLoaded(prefs: prefs),
  osNotificationsOff: osOff,
  online: true,
  toast: toast,
  onBack: () {},
  onOpenSettings: () {},
  onToggle: (_, _) {},
  onFrequency: (_) {},
  onQuietHours: () {},
  onRetry: () {},
);

Future<void> _frame(WidgetTester t, String frame, Widget body, {List<Rect> masks = const []}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: body));
  await expectParity(t, frame, masks: masks);
}

void main() {
  group('60 Notification Preferences parity', () {
    testWidgets('Default', (t) => _frame(t, '60_Notification-Preferences_Default', _notif(_userPrefs())));
    testWidgets(
      'Presence-Off',
      (t) => _frame(t, '60_Notification-Preferences_Presence-Off', _notif(_userPrefs(presence: false))),
    );
    testWidgets(
      'OS-Notifications-Off',
      (t) => _frame(t, '60_Notification-Preferences_OS-Notifications-Off', _notif(_userPrefs(), osOff: true)),
    );
    testWidgets('Host', (t) => _frame(t, '60_Notification-Preferences_Host', _notif(_hostPrefs)));
    testWidgets(
      'Save-Failed-Toast',
      (t) => _frame(
        t,
        '60_Notification-Preferences_Save-Failed-Toast',
        _notif(_userPrefs(), toast: "Couldn't save. Try again."),
      ),
    );
    testWidgets(
      'Quiet-Hours-Sheet',
      (t) => _frame(
        t,
        '60_Notification-Preferences_Quiet-Hours-Sheet',
        Stack(
          fit: StackFit.expand,
          children: [
            _notif(_userPrefs()),
            ColoredBox(color: AppColors.scrim),
            Align(
              alignment: Alignment.bottomCenter,
              child: QuietHoursSheet(
                initial: const QuietHours(from: '22:00', to: '08:00'),
                onSave: (_) async => true,
              ),
            ),
          ],
        ),
      ),
    );
  });
}
