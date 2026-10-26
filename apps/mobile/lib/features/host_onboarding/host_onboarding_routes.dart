import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/host_onboarding/status/host_status_screen.dart';
import 'package:frndu_mobile/features/host_onboarding/tutorial/host_tutorial_screen.dart';

/// UI Phase 2: 10 Verification Pending, 11 Verification Result, 11A Host Tutorial & Terms.
/// Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> hostOnboardingScreens = {
  '10': (_) => const HostStatusScreen(id: '10'),
  '11': (_) => const HostStatusScreen(id: '11'),
  '11A': (_) => const HostTutorialScreen(),
};
