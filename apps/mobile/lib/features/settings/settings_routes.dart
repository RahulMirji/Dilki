import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/settings/deletion/deletion_screen.dart';
import 'package:frndu_mobile/features/settings/edit/edit_profile_screen.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_screen.dart';

/// UI Phase 4: 40, 40.1, 42, 60, 63, 65. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> settingsScreens = {
  '40': (_) => const SettingsProfileScreen(),
  '40.1': (_) => const EditProfileScreen(),
  '42': (_) => const DeletionScreen(),
};
