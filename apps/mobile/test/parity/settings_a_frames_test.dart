@Tags(['parity'])
library;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_view.dart';
import 'package:dilki_mobile/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void _noop() {}

final _en = AppLocalizationsEn();

// Screens 40/40.1 follow the approved redesign. Their original SVGs are retired;
// settings_a_test, profile_design_test and side_drawer_design_test cover current UI.

/// A modal over its screen, as the route draws it: scrim, then the sheet at the bottom.
Widget _sheetOverlay(Widget sheet) => Stack(
  fit: StackFit.expand,
  children: [
    ColoredBox(color: AppColors.scrim),
    Align(alignment: Alignment.bottomCenter, child: sheet),
  ],
);

Future<void> _s42(WidgetTester t, String frame, {bool checked = false, bool payout = false, Widget? overlay}) async {
  final view = DeletionView(
    body: DeletionBody.form,
    online: true,
    form: DeletionForm(
      diamondBalance: 1250,
      checked: checked,
      canDelete: checked && !payout,
      sendingCode: false,
      payoutBanner: payout ? _en.deletionPayoutPending('10,000 diamonds') : null,
    ),
    onBack: _noop,
    onRetry: _noop,
    onChecked: (_) {},
    onDelete: _noop,
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(fit: StackFit.expand, children: [view, ?overlay]),
    ),
  );
  await expectParity(t, frame);
}

Widget _otpSheet({required bool deleting}) {
  final controller = TextEditingController(text: '482913');
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  return _sheetOverlay(
    DeletionOtpSheet(
      phone: '+91 98765 43210',
      length: 6,
      controller: controller,
      focusNode: focus,
      resend: const DeletionResendIn(Duration(seconds: 42)),
      deleting: deleting,
      onChanged: (_) {},
      onConfirm: _noop,
      onResend: _noop,
      onClose: _noop,
    ),
  );
}

void main() {
  group('42 Account Deletion parity', () {
    testWidgets('Default', (t) => _s42(t, '42_Account-Deletion_Default'));
    testWidgets('Checked', (t) => _s42(t, '42_Account-Deletion_Checked', checked: true));
    testWidgets('Pending-Payout', (t) => _s42(t, '42_Account-Deletion_Pending-Payout', checked: true, payout: true));
    testWidgets(
      'OTP-Reauth',
      (t) => _s42(t, '42_Account-Deletion_OTP-Reauth', checked: true, overlay: _otpSheet(deleting: false)),
    );
    testWidgets(
      'Deleting',
      (t) => _s42(t, '42_Account-Deletion_Deleting', checked: true, overlay: _otpSheet(deleting: true)),
    );
    testWidgets('Deleted', (t) async {
      await pumpFrame(
        t,
        Scaffold(
          resizeToAvoidBottomInset: false,
          body: DeletionDoneView(deleteAt: DateTime(2026, 10, 24), busy: false, onOk: _noop),
        ),
      );
      await expectParity(t, '42_Account-Deletion_Deleted');
    });
  });
}
