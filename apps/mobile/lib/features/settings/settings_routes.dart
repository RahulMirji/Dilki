import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/settings/about/about_screen.dart';
import 'package:frndu_mobile/features/settings/help/help_screen.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_screen.dart';

/// UI Phase 4: 40, 40.1, 42, 60, 63, 65. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> settingsScreens = {
  '60': (_) => const NotificationPrefsScreen(),
  '63': (_) => const AboutScreen(),
  '65': (_) => const HelpScreen(),
};
