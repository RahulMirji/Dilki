import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void _noop() {}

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
    testWidgets(
      'Waiting',
      (t) => _frame(
        t,
        '10_Verification-Pending_Waiting',
        PendingView(takingLonger: false, offline: false, onExplore: _noop),
      ),
    );
    testWidgets(
      'Taking-Longer',
      (t) => _frame(
        t,
        '10_Verification-Pending_Taking-Longer',
        PendingView(takingLonger: true, offline: false, onExplore: _noop),
      ),
    );
    testWidgets(
      'Offline',
      (t) => _frame(
        t,
        '10_Verification-Pending_Offline',
        PendingView(takingLonger: false, offline: true, onExplore: _noop),
      ),
    );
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

  group('11 Verification Result', () {
    testWidgets('A-Approved', (t) => _frame(t, '11_Verification-Result_A-Approved', ApprovedView(onLaunch: _noop)));
    for (final (name, reason) in [
      ('Poor-Lighting', RejectReason.poorLighting),
      ('Script-Mismatch', RejectReason.scriptMismatch),
      ('Liveness-Failed', RejectReason.livenessFailed),
      ('Face-Not-Visible', RejectReason.faceNotVisible),
      ('Suspected-Minor', RejectReason.suspectedMinor),
      ('Duplicate-Account', RejectReason.duplicateAccount),
    ]) {
      testWidgets(
        'B-Rejected-$name',
        (t) => _frame(
          t,
          '11_Verification-Result_B-Rejected-$name',
          RejectedView(reason: reason, onReapply: _noop, onContactSupport: _noop),
        ),
      );
    }
    testWidgets(
      'C-Permanent-Rejection',
      (t) => _frame(
        t,
        '11_Verification-Result_C-Permanent-Rejection',
        RejectedView(reason: null, onReapply: _noop, onContactSupport: _noop),
      ),
    );
    testWidgets(
      'B-Rejected-Hindi',
      (t) => _frame(
        t,
        '11_Verification-Result_B-Rejected-Hindi',
        RejectedView(reason: RejectReason.poorLighting, onReapply: _noop, onContactSupport: _noop),
        locale: const Locale('hi'),
      ),
    );
  });
}
