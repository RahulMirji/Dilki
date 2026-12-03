import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

Future<void> sheet(
  WidgetTester t,
  String frame, {
  MatchMode selected = MatchMode.video,
  bool offline = false,
  bool loading = false,
  AppFailure? failure,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: AppColors.scrim),
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              child: QuickMatchSheetView(
                selected: selected,
                loading: loading,
                failure: failure,
                onRetry: () {},
                offline: offline,
                matchLanguages: true,
                onSelect: (_) {},
                onMatchLanguages: (_) {},
                onStart: () {},
              ),
            ),
          ),
        ],
      ),
    ),
  );
  final top = t.getTopLeft(find.byType(QuickMatchSheetView)).dy;
  await expectParity(t, frame, masks: [Rect.fromLTWH(0, 0, 390, top)]);
}

void main() {
  testWidgets('Quick Match Video-Selected', (t) => sheet(t, '13.1_Quick-Match-Picker_Video-Selected'));
  testWidgets(
    'Quick Match Voice-Selected',
    (t) => sheet(t, '13.1_Quick-Match-Picker_Voice-Selected', selected: MatchMode.voice),
  );
  testWidgets(
    'Quick Match Loading-Preferences',
    (t) => sheet(t, '13.1_Quick-Match-Picker_Loading-Preferences', loading: true),
  );
  testWidgets('Quick Match Offline', (t) => sheet(t, '13.1_Quick-Match-Picker_Offline', offline: true));
  testWidgets(
    'Quick Match Unavailable',
    (t) => sheet(
      t,
      '13.1_Quick-Match-Picker_Unavailable',
      failure: const ApiFailure(status: 403, code: 'CALL_FEATURE_UNAVAILABLE'),
    ),
  );
}
