import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_view.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_sheet.dart';
import 'package:dilki_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_view.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// The generator's 34 data: 12,400 available, 5,000 minimum, UPI ••• 1234; 10,000 diamonds
// quote $70.00 with a $1.00 fee.
// The implemented TEST contract below uses INR paise, ₹100 minimum and zero fees.
const _method = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const _upi = PayoutDestination(type: PayoutMethodType.upi, maskedAccount: '••• 1234', methodId: _method, version: 1);
final _options = WithdrawOptions(
  availablePaise: 12400,
  minimumPaise: 10000,
  destination: _upi,
  serverTime: DateTime.utc(2026, 12, 10),
);
final _quote = WithdrawQuote(
  id: 'quote-10000',
  amountPaise: 10000,
  feePaise: 0,
  withholdingPaise: 0,
  netPaise: 10000,
  expiresAt: DateTime.utc(2030),
  payoutMethodId: _method,
  payoutMethodVersion: 1,
);

WithdrawReady _ready(int? amount, {QuoteState quote = const QuoteNone()}) =>
    WithdrawReady(options: _options, amount: amount, quote: quote);

Future<void> _withdraw(
  WidgetTester t,
  String frame,
  WithdrawState s, {
  String text = '',
  bool focus = false,
  List<Rect> masks = const [],
}) async {
  final controller = TextEditingController(text: text);
  final focusNode = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focusNode.dispose);
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Builder(
        builder: (context) => WithdrawView(
          state: s,
          deviceOnline: true,
          keyboardOpen: focus,
          amountController: controller,
          amountFocus: focusNode,
          onAmountChanged: (_) {},
          onMax: () {},
          onRetryQuote: () {},
          onConfirm: () {},
          onRetry: () {},
          onBack: () {},
          onBackToWallet: () {},
          onGoToKyc: () {},
          onViewWithdrawal: () {},
        ),
      ),
    ),
    keyboard: focus ? 291 : 0,
  );
  if (focus) {
    focusNode.requestFocus();
    await t.pump();
  }
  await expectParity(t, frame, masks: [if (focus) keyboardMask, ...masks]);
}

/// A step-up sheet over the scrim, as the transactions sheets are tested.
Future<void> _sheet(
  WidgetTester t,
  String frame,
  Widget sheet, {
  double keyboard = 0,
  List<Rect> masks = const [],
}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          WithdrawView(
            state: _ready(10000, quote: QuoteLoaded(_quote)),
            deviceOnline: true,
            keyboardOpen: false,
            amountController: TextEditingController(text: '100.00'),
            amountFocus: FocusNode(),
            onAmountChanged: (_) {},
            onMax: () {},
            onRetryQuote: () {},
            onConfirm: () {},
            onRetry: () {},
            onBack: () {},
            onBackToWallet: () {},
            onGoToKyc: () {},
            onViewWithdrawal: () {},
          ),
          Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
          Align(alignment: Alignment.bottomCenter, child: sheet),
        ],
      ),
    ),
    keyboard: keyboard,
  );
  await expectParity(t, frame, masks: [if (keyboard > 0) keyboardMask, ...masks]);
}

Widget _code(
  String text, {
  StepUpProblem? problem,
  int? attemptsLeft,
  bool confirming = false,
  Duration resendIn = const Duration(seconds: 42),
}) {
  final controller = TextEditingController(text: text);
  return StepUpCodeView(
    destination: '+91 98765 43210',
    codeLength: 6,
    controller: controller,
    focusNode: FocusNode(),
    problem: problem,
    attemptsLeft: attemptsLeft,
    confirming: confirming,
    resendIn: resendIn,
    onChanged: (_) {},
    onResend: () {},
    onConfirm: () {},
    onClose: () {},
    autofocus: false,
  );
}

// The generator's 35 rows. Noon UTC keeps the dates the same in any test time zone.
Withdrawal _wd(
  String ref,
  int paise,
  String day,
  WithdrawalStatus status,
  int cents, {
  String? reason,
  String? receipt,
}) => Withdrawal(
  id: ref,
  reference: ref,
  amountPaise: paise,
  createdAt: DateTime.parse('${day}T12:00:00Z'),
  status: status,
  fundsStatus: status == WithdrawalStatus.completed
      ? WithdrawalFundsStatus.debited
      : status == WithdrawalStatus.failed
      ? WithdrawalFundsStatus.released
      : WithdrawalFundsStatus.reserved,
  payout: Money(amountMinor: cents, currency: 'INR'),
  destination: _upi,
  failureReason: reason,
  receiptUrl: receipt,
);

final _rows = [
  _wd('WD-30215', 10000, '2026-10-09', WithdrawalStatus.requested, 10000),
  _wd('WD-30102', 8000, '2026-10-01', WithdrawalStatus.processing, 8000),
  _wd('WD-29870', 12500, '2026-09-15', WithdrawalStatus.completed, 12500, receipt: 'https://dilki.in/r/WD-29870.pdf'),
  _wd('WD-29711', 6000, '2026-09-02', WithdrawalStatus.failed, 6000, reason: 'The bank rejected this payout.'),
];

Widget _historyView(WdHistoryState s) => WithdrawalHistoryView(
  state: s,
  deviceOnline: true,
  onBack: () {},
  onRow: (_) {},
  onRetry: () {},
  onRefresh: () async {},
  onNearEnd: () {},
);

Future<void> _history(WidgetTester t, String frame, WdHistoryState s, {Withdrawal? sheet}) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          _historyView(s),
          if (sheet != null) ...[
            Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
            Align(
              alignment: Alignment.bottomCenter,
              child: WithdrawalSheet(withdrawal: sheet, onReceipt: () {}),
            ),
          ],
        ],
      ),
    ),
  );
  await expectParity(t, frame);
}

void main() {
  group('34 Withdrawal Confirm parity', () {
    testWidgets(
      'Default',
      (t) => _withdraw(t, '34_Withdrawal-Confirm_Default', _ready(10000, quote: QuoteLoaded(_quote)), text: '100.00'),
    );
    testWidgets('Empty', (t) => _withdraw(t, '34_Withdrawal-Confirm_Empty', _ready(null)));
    testWidgets(
      'Typing',
      (t) => _withdraw(
        t,
        '34_Withdrawal-Confirm_Typing',
        _ready(10000, quote: QuoteLoaded(_quote)),
        text: '100.00',
        focus: true,
      ),
    );
    testWidgets(
      'Below-Minimum',
      (t) => _withdraw(t, '34_Withdrawal-Confirm_Below-Minimum', _ready(2000), text: '20.00'),
    );
    testWidgets(
      'Above-Available',
      (t) => _withdraw(t, '34_Withdrawal-Confirm_Above-Available', _ready(15000), text: '150.00'),
    );
    testWidgets('KYC-Blocked', (t) => _withdraw(t, '34_Withdrawal-Confirm_KYC-Blocked', const WithdrawBlocked()));
  });

  group('34.1 Withdrawal Reauth parity', () {
    testWidgets('OTP-Empty', (t) => _sheet(t, '34.1_Withdrawal-Reauth_OTP-Empty', _code('')));
    testWidgets('OTP-Filled', (t) => _sheet(t, '34.1_Withdrawal-Reauth_OTP-Filled', _code('482915')));
    testWidgets(
      'OTP-Wrong',
      (t) =>
          _sheet(t, '34.1_Withdrawal-Reauth_OTP-Wrong', _code('482915', problem: StepUpProblem.wrong, attemptsLeft: 2)),
    );
    testWidgets('Confirming', (t) => _sheet(t, '34.1_Withdrawal-Reauth_Confirming', _code('482915', confirming: true)));
    testWidgets(
      'Biometric',
      (t) => _sheet(t, '34.1_Withdrawal-Reauth_Biometric', StepUpBiometricView(onSensor: () {}, onUseCode: () {})),
    );
    testWidgets(
      'Requested',
      (t) => _withdraw(
        t,
        '34.1_Withdrawal-Reauth_Requested',
        const WithdrawRequested(
          RequestedWithdrawal(
            id: 'WD-30215',
            net: Money(amountMinor: 10000, currency: 'INR'),
            destination: _upi,
            status: 'REQUESTED',
          ),
        ),
      ),
    );
  });

  group('35 Withdrawal History parity', () {
    final loaded = WdHistoryLoaded(items: _rows, nextCursor: null);
    testWidgets('Default', (t) => _history(t, '35_Withdrawal-History_Default', loaded));
    testWidgets('Loading', (t) => _history(t, '35_Withdrawal-History_Loading', const WdHistoryLoading()));
    testWidgets(
      'Empty',
      (t) => _history(t, '35_Withdrawal-History_Empty', const WdHistoryLoaded(items: [], nextCursor: null)),
    );
    testWidgets(
      'Detail-Completed',
      (t) => _history(t, '35_Withdrawal-History_Detail-Completed', loaded, sheet: _rows[2]),
    );
    testWidgets('Detail-Failed', (t) => _history(t, '35_Withdrawal-History_Detail-Failed', loaded, sheet: _rows[3]));
  });
}
