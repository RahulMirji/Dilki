import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/match/radar/radar_screen.dart';

/// UI Phase 2: 15 Matching Radar (13.1 is a sheet over 13).
final Map<String, ScreenBuilder> matchScreens = {'15': (p) => RadarScreen(params: p)};
