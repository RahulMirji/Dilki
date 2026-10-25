import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/match/data/match_repository.dart';
import 'package:frndu_mobile/features/match/quick_match/quick_match_view.dart';

import '../support/frame_harness.dart';

const _quote = MatchQuote(
  voice: ModeQuote(fromPrice: 30, coversMinutes: 41, fewOnline: false),
  video: ModeQuote(fromPrice: 60, coversMinutes: 12, fewOnline: false),
  lastMode: MatchMode.video,
  matchLanguages: true,
);

Future<void> _sheet(
  WidgetTester t,
  String frame, {
  MatchMode? selected = MatchMode.video,
  MatchQuote? quote = _quote,
  bool offline = false,
  bool maskQuoteRows = false,
}) async {
  await pumpFrame(
    t,
    Scaffold(
      backgroundColor: AppColors.cream,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: AppColors.scrim),
          Align(
            alignment: Alignment.bottomCenter,
            child: QuickMatchSheetView(
              selected: selected,
              quote: quote,
              offline: offline,
              matchLanguages: quote?.matchLanguages,
              onSelect: (_) {},
              onMatchLanguages: (_) {},
              onStart: () {},
              onRecharge: () {},
            ),
          ),
        ],
      ),
    ),
  );
  // Behind the scrim the frames draw 13 Home (its own goldens): masked down to the sheet.
  final top = t.getTopLeft(find.byType(QuickMatchSheetView)).dy;
  await expectParity(
    t,
    frame,
    masks: [
      Rect.fromLTWH(0, 0, 390, top),
      // Loading-Prices: the frame still draws the coverage line and the switch on; the app has
      // neither until GET /match/quote answers (no invented values).
      if (maskQuoteRows) Rect.fromLTWH(0, top + 212, 390, 90),
    ],
  );
}

void main() {
  group('13.1 Quick Match Picker', () {
    testWidgets('Video-Selected', (t) => _sheet(t, '13.1_Quick-Match-Picker_Video-Selected'));
    testWidgets(
      'Voice-Selected',
      (t) => _sheet(t, '13.1_Quick-Match-Picker_Voice-Selected', selected: MatchMode.voice),
    );
    testWidgets(
      'Balance-Too-Low',
      (t) => _sheet(
        t,
        '13.1_Quick-Match-Picker_Balance-Too-Low',
        quote: const MatchQuote(
          voice: ModeQuote(fromPrice: 30, coversMinutes: 0, fewOnline: false),
          video: ModeQuote(fromPrice: 60, coversMinutes: 0, fewOnline: false),
          lastMode: MatchMode.video,
          matchLanguages: true,
        ),
      ),
    );
    testWidgets(
      'Few-Hosts-Online',
      (t) => _sheet(
        t,
        '13.1_Quick-Match-Picker_Few-Hosts-Online',
        selected: MatchMode.voice,
        quote: const MatchQuote(
          voice: ModeQuote(fromPrice: 30, coversMinutes: 41, fewOnline: true),
          video: ModeQuote(fromPrice: 60, coversMinutes: 12, fewOnline: false),
          lastMode: MatchMode.video,
          matchLanguages: true,
        ),
      ),
    );
    testWidgets(
      'Loading-Prices',
      (t) => _sheet(t, '13.1_Quick-Match-Picker_Loading-Prices', quote: null, maskQuoteRows: true),
    );
    testWidgets('Offline', (t) => _sheet(t, '13.1_Quick-Match-Picker_Offline', offline: true));
  });
}
