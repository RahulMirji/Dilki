import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_screen.dart';
import 'package:dilki_mobile/features/host_ops/history/history_screen.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_screen.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_screen.dart';

/// UI Phase 3: 24, 25, 26; 69 Host Leaderboard. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> hostOpsScreens = {
  '24': (_) => const DashboardScreen(),
  '25': (_) => const HistoryScreen(),
  '26': (_) => const SettingsProfileScreen(hostTabRoot: true),
  '69': (_) => const LeaderboardScreen(),
};
