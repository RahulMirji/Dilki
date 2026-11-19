import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/safety/blocked/blocked_controller.dart';
import 'package:frndu_mobile/features/safety/blocked/blocked_view.dart';
import 'package:frndu_mobile/features/safety/center/safety_controller.dart';
import 'package:frndu_mobile/features/safety/center/safety_view.dart';
import 'package:frndu_mobile/features/safety/data/blocks_repository.dart';
import 'package:frndu_mobile/features/safety/data/safety_repository.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

import '../support/frame_harness.dart';

// The generator's BLOCKED list (local noon, so the date does not depend on the machine's zone).
final _rohan = BlockedUser(userId: 'U-1', displayName: 'Rohan_K', blockedAt: DateTime(2026, 10, 2, 12));
final _vikram = BlockedUser(userId: 'U-2', displayName: 'Vikram', blockedAt: DateTime(2026, 9, 18, 12));
final _kabir = BlockedUser(userId: 'U-3', displayName: 'Kabir_07', blockedAt: DateTime(2026, 9, 1, 12));

Widget _blocked(BlockedState s, {BlockedToast? toast, Widget? overlay}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: Stack(
    fit: StackFit.expand,
    children: [
      BlockedView(state: s, toast: toast, onBack: () {}, onUnblock: (_) {}, onRetry: () {}),
      ?overlay,
    ],
  ),
);

/// What `showFrnduDialog` draws over the screen: the scrim and the dialog.
Widget _scrimmed(Widget dialog) => Stack(
  fit: StackFit.expand,
  children: [
    ColoredBox(color: AppColors.scrim),
    dialog,
  ],
);

// The mock's `india` body.
final _india = SafetyLoaded(
  SafetyResources.fromJson({
    'region': 'India',
    'helplines': [
      {'kind': 'EMERGENCY', 'label': 'Emergency', 'number': '112'},
      {'kind': 'HELPLINE', 'label': 'Cyber crime helpline', 'number': '1930'},
    ],
    'note': 'Numbers to be confirmed by Legal before launch.',
  }),
);

Widget _safety({ScrollController? scroll, Widget? overlay}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: Stack(
    fit: StackFit.expand,
    children: [
      SafetyView(
        state: _india,
        scrollController: scroll,
        onBack: () {},
        onHowToReport: () {},
        onBlockedUsers: () {},
        onGuidelines: () {},
        onCall: (_) {},
        onRetry: () {},
        onEmergency: () {},
      ),
      ?overlay,
    ],
  ),
);

Future<void> _frame(WidgetTester t, String frame, Widget child) async {
  await pumpFrame(t, child);
  await expectParity(t, frame);
}

void main() {
  final all = BlockedLoaded(items: [_rohan, _vikram, _kabir]);

  group('41 Blocked Users parity', () {
    testWidgets('Default', (t) => _frame(t, '41_Blocked-Users_Default', _blocked(all)));
    testWidgets(
      'Unblock-Dialog',
      (t) => _frame(
        t,
        '41_Blocked-Users_Unblock-Dialog',
        _blocked(
          all,
          overlay: _scrimmed(UnblockDialog(name: 'Rohan_K', onConfirm: () {}, onCancel: () {})),
        ),
      ),
    );
    testWidgets(
      'Unblocked-Toast',
      (t) => _frame(
        t,
        '41_Blocked-Users_Unblocked-Toast',
        _blocked(
          BlockedLoaded(items: [_vikram, _kabir]),
          toast: (message: 'Rohan_K unblocked', glyph: LucideGlyph.checkCircle),
        ),
      ),
    );
    testWidgets('Empty', (t) => _frame(t, '41_Blocked-Users_Empty', _blocked(const BlockedLoaded(items: []))));
    testWidgets('Loading', (t) => _frame(t, '41_Blocked-Users_Loading', _blocked(const BlockedLoading())));
    testWidgets('Error', (t) => _frame(t, '41_Blocked-Users_Error', _blocked(const BlockedFailed(offline: false))));
  });
  group('59 Safety Center parity', () {
    testWidgets('Default', (t) => _frame(t, '59_Safety-Center_Default', _safety()));
    for (final (state, offset) in [('Scrolled-Protections', 560.0), ('Scrolled-Emergency', 1040.0)]) {
      testWidgets(state, (t) async {
        final scroll = ScrollController();
        await pumpFrame(t, _safety(scroll: scroll));
        // The generator's 1040 lies past the list's end (752 here); jumpTo keeps the offset as drawn.
        scroll.jumpTo(offset);
        await t.pump();
        await expectParity(t, '59_Safety-Center_$state');
      });
    }
    testWidgets(
      'Emergency-Dialog',
      (t) => _frame(
        t,
        '59_Safety-Center_Emergency-Dialog',
        _safety(
          overlay: _scrimmed(
            EmergencyDialog(emergency: _india.resources.emergency, onCall: () {}, onReport: () {}, onCancel: () {}),
          ),
        ),
      ),
    );
  });
}
