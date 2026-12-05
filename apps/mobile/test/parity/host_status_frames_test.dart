import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

Future<void> _frame(
  WidgetTester t,
  String frame,
  Widget view, {
  Locale locale = const Locale('en'),
  List<Rect> masks = const [],
}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: view), locale: locale);
  await expectParity(t, frame, masks: masks);
}

void main() {
  group('10 Verification Pending', () {
    // Waiting, taking-longer and offline layouts were redesigned on 28 Nov 2026.
    // Responsive layout and behavior are covered by unit/host_completion_test.dart.
    // The component frame places the banner under the T2 top bar of 13; the rest of the frame is
    // a placeholder for 13 (annotation, masked).
    testWidgets(
      'Persistent-Banner-Component',
      (t) => _frame(
        t,
        '10_Verification-Pending_Persistent-Banner-Component',
        ColoredBox(
          color: AppColors.cream,
          child: Stack(
            children: [
              Positioned(
                left: 24,
                top: 86 - AppText.h2.baselineInLine,
                child: FText('Home', style: AppText.h2),
              ),
              const Positioned(left: 24, right: 24, top: 119, child: PendingBanner()),
            ],
          ),
        ),
        masks: const [Rect.fromLTWH(0, 175, 390, 264)],
      ),
    );
  });

  // 11 Approved and Rejected use the requested status redesign, documented in README.md.
  // Responsive layout, reason delivery and actions are covered by host_completion_test.dart
  // and host_rejection_test.dart instead of the obsolete result frames.
}
