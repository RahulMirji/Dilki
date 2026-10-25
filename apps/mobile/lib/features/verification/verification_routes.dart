import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/verification/languages/languages_screen.dart';
import 'package:frndu_mobile/features/verification/method/method_screen.dart';
import 'package:frndu_mobile/features/verification/video/video_screen.dart';

/// UI Phase 2: 07 Verification Method, 08 Video Verification, 09A Host Languages. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> verificationScreens = {
  '07': (_) => const MethodScreen(),
  '08': (_) => const VideoScreen(),
  '09A': (params) => LanguagesScreen(asSheet: params['as'] == 'sheet'),
};
