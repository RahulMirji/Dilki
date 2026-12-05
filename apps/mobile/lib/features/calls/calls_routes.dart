import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_screen.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_screen.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_screen.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_screen.dart';

/// UI Phase 3: 17, 18, 19, 20, 22, 23, 38. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> callsScreens = {
  '17': (params) => RingingScreen(params: params),
  '18': (params) => IncomingScreen(params: params),
  // 19 Video Call and 20 Voice Call are one screen; the call's mode picks the view.
  '19': (params) => InCallScreen(params: params),
  '20': (params) => InCallScreen(params: params),
  '23': (params) => CallEndedScreen(params: params),
};
