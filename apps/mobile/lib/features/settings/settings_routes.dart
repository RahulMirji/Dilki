import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/settings/about/about_screen.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_screen.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_screen.dart';
import 'package:dilki_mobile/features/settings/help/help_screen.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_screen.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_screen.dart';

/// UI Phase 4: 40, 40.1, 42, 60, 63, 65. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> settingsScreens = {
  '40': (_) => const SettingsProfileScreen(),
  '40.1': (_) => const EditProfileScreen(),
  '42': (_) => const DeletionScreen(),
  '60': (_) => const NotificationPrefsScreen(),
  '63': (_) => const AboutScreen(),
  '65': (_) => const HelpScreen(),
};
