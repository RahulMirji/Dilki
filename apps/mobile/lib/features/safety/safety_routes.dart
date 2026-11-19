import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/safety/blocked/blocked_screen.dart';
import 'package:frndu_mobile/features/safety/center/safety_screen.dart';
import 'package:frndu_mobile/features/safety/report/report_screen.dart';

/// UI Phase 4: 39, 41, 59. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> safetyScreens = {
  '39': (params) => ReportScreen(params: params),
  '41': (params) => const BlockedScreen(),
  '59': (params) => const SafetyScreen(),
};
