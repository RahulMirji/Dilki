@Tags(['parity'])
library;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_view.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_view.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// 32 Host Earnings Wallet, 33 Withdrawal Method Setup, 51 KYC Status. Views pumped with fixture state.

void _noop() {}

// The generator's s32(): 12,400 available ($86.80 at 10,000 = $70), 86,950 lifetime, 5,000 pending, 30 %.
HostWallet _wallet({int available = 12400, WalletKycStatus kyc = WalletKycStatus.verified, bool method = true}) =>
    HostWallet(
      available: available,
      lifetimeEarned: 86950,
      pending: 5000,
      commissionPercent: 30,
      minWithdrawal: 5000,
      fiatEstimate: Money(amountMinor: available * 7 ~/ 10, currency: 'USD'),
      kycStatus: kyc,
      payoutMethod: method ? const PayoutMethodSummary(type: PayoutMethodType.upi, last4: '1234') : null,
    );

Future<void> _wallet32(WidgetTester t, String frame, HostWalletState s, {bool online = true, Widget? sheet}) async {
  final view = HostWalletView(
    state: s,
    deviceOnline: online,
    onCommission: _noop,
    onHistory: _noop,
    onMethod: _noop,
    onKyc: _noop,
    onCashOut: _noop,
    onRetry: _noop,
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppShellView(
        tab: ShellTab.hostEarnings,
        unreadChats: 3,
        onTab: (_) {},
        overlay: sheet == null
            ? null
            : Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: AppColors.scrim),
                  Align(alignment: Alignment.bottomCenter, child: sheet),
                ],
              ),
        child: view,
      ),
    ),
  );
  await expectParity(t, frame);
}

Future<void> _setup33(
  WidgetTester t,
  String frame, {
  PayoutSetupBody body = PayoutSetupBody.list,
  PayoutMethodType? selected,
  PayoutCooldown? cooldown,
  Map<PayoutField, String> values = const {},
  Set<PayoutField> errors = const {},
  bool canSubmit = false,
  bool submitting = false,
}) async {
  final fields = <PayoutField, PayoutFieldUi>{};
  if (body == PayoutSetupBody.form) {
    final order = selected == PayoutMethodType.bank
        ? const [PayoutField.name, PayoutField.account, PayoutField.ifsc, PayoutField.pan]
        : const [PayoutField.name, PayoutField.upi, PayoutField.pan];
    for (final f in order) {
      final c = TextEditingController(text: values[f] ?? '');
      final n = FocusNode();
      addTearDown(c.dispose);
      addTearDown(n.dispose);
      fields[f] = PayoutFieldUi(controller: c, focusNode: n, error: errors.contains(f));
    }
  }
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: PayoutSetupView(
        body: body,
        deviceOnline: true,
        selected: selected,
        cooldown: cooldown,
        fields: fields,
        canSubmit: canSubmit,
        submitting: submitting,
        onBack: _noop,
        onSelect: (_) {},
        onContinue: _noop,
        onSubmit: _noop,
        onRetry: _noop,
        onEdited: (_) {},
      ),
    ),
  );
  await expectParity(t, frame);
}

const _upiFilled = {PayoutField.name: 'Priya Sharma', PayoutField.upi: 'priya@okhdfc', PayoutField.pan: 'ABCDE1234F'};

// The generator's s51(): times as drawn (local), details XXXXX1234X / Priya Sharma / UPI 1234.
KycEvent _ev(KycEventKind kind, KycEventState state, DateTime? at) => KycEvent(kind: kind, state: state, at: at);
final _submitted = _ev(KycEventKind.submitted, KycEventState.done, DateTime(2026, 10, 8, 16, 10));
final _panOk = _ev(KycEventKind.panVerified, KycEventState.done, DateTime(2026, 10, 8, 16, 12));
final _panFail = _ev(KycEventKind.panVerified, KycEventState.failed, DateTime(2026, 10, 8, 16, 12));
final _bankOk = _ev(KycEventKind.bankCheck, KycEventState.done, DateTime(2026, 10, 8, 16, 20));
final _bankFail = _ev(KycEventKind.bankCheck, KycEventState.failed, DateTime(2026, 10, 8, 16, 20));
final _approved = _ev(KycEventKind.approved, KycEventState.done, DateTime(2026, 10, 9, 10, 2));
final _review = _ev(KycEventKind.inReview, KycEventState.current, null);

KycInfo _kyc(KycStatus status, List<KycStepState> steps, List<KycEvent> timeline, {KycReason? reason}) => KycInfo(
  status: status,
  reason: reason,
  identity: steps[0],
  payout: steps[1],
  review: steps[2],
  panMasked: 'XXXXX1234X',
  name: 'Priya Sharma',
  payoutMethod: const PayoutMethodSummary(type: PayoutMethodType.upi, last4: '1234'),
  timeline: timeline,
);

const _d = KycStepState.done;
const _c = KycStepState.current;
const _f = KycStepState.failed;
const _t = KycStepState.todo;

Future<void> _kyc51(WidgetTester t, String frame, KycInfo info) async {
  await pumpFrame(
    t,
    Scaffold(
      body: KycView(
        state: KycLoaded(info),
        deviceOnline: true,
        onBack: _noop,
        onAct: _noop,
        onEarnings: _noop,
        onSupport: _noop,
        onRetry: _noop,
      ),
    ),
  );
  await expectParity(t, frame);
}

void main() {
  group('32 Host Earnings Wallet parity', () {
    testWidgets('Default', (t) => _wallet32(t, '32_Host-Wallet_Default', HostWalletLoaded(_wallet())));
    testWidgets(
      'Below-Minimum',
      (t) => _wallet32(t, '32_Host-Wallet_Below-Minimum', HostWalletLoaded(_wallet(available: 3200))),
    );
    testWidgets(
      'KYC-Pending',
      (t) => _wallet32(t, '32_Host-Wallet_KYC-Pending', HostWalletLoaded(_wallet(kyc: WalletKycStatus.pending))),
    );
    testWidgets(
      'KYC-Action-Needed',
      (t) => _wallet32(
        t,
        '32_Host-Wallet_KYC-Action-Needed',
        HostWalletLoaded(_wallet(kyc: WalletKycStatus.actionNeeded)),
      ),
    );
    testWidgets(
      'No-Payout-Method',
      (t) => _wallet32(
        t,
        '32_Host-Wallet_No-Payout-Method',
        HostWalletLoaded(_wallet(kyc: WalletKycStatus.actionNeeded, method: false)),
      ),
    );
    testWidgets(
      'Commission-Sheet',
      (t) => _wallet32(
        t,
        '32_Host-Wallet_Commission-Sheet',
        HostWalletLoaded(_wallet()),
        sheet: const CommissionSheet(commissionPercent: 30),
      ),
    );
    testWidgets('Loading', (t) => _wallet32(t, '32_Host-Wallet_Loading', const HostWalletLoading()));
    testWidgets('Offline', (t) => _wallet32(t, '32_Host-Wallet_Offline', HostWalletLoaded(_wallet()), online: false));
  });

  group('33 Withdrawal Method Setup parity', () {
    testWidgets('Select-Method', (t) => _setup33(t, '33_Withdrawal-Setup_Select-Method'));
    testWidgets(
      'Method-Selected',
      (t) => _setup33(t, '33_Withdrawal-Setup_Method-Selected', selected: PayoutMethodType.upi),
    );
    testWidgets(
      'Edit-Cooldown',
      (t) => _setup33(
        t,
        '33_Withdrawal-Setup_Edit-Cooldown',
        selected: PayoutMethodType.upi,
        cooldown: PayoutCooldown(
          changedAt: DateTime.utc(2026, 10, 8, 10),
          withdrawAfter: DateTime.utc(2026, 10, 15, 10),
        ),
      ),
    );
    testWidgets(
      'UPI-Empty',
      (t) => _setup33(t, '33_Withdrawal-Setup_UPI-Empty', body: PayoutSetupBody.form, selected: PayoutMethodType.upi),
    );
    testWidgets(
      'UPI-Filled',
      (t) => _setup33(
        t,
        '33_Withdrawal-Setup_UPI-Filled',
        body: PayoutSetupBody.form,
        selected: PayoutMethodType.upi,
        values: _upiFilled,
        canSubmit: true,
      ),
    );
    testWidgets(
      'PAN-Error',
      (t) => _setup33(
        t,
        '33_Withdrawal-Setup_PAN-Error',
        body: PayoutSetupBody.form,
        selected: PayoutMethodType.upi,
        values: {..._upiFilled, PayoutField.pan: 'ABCD1234'},
        errors: {PayoutField.pan},
      ),
    );
    testWidgets(
      'Bank-Filled',
      (t) => _setup33(
        t,
        '33_Withdrawal-Setup_Bank-Filled',
        body: PayoutSetupBody.form,
        selected: PayoutMethodType.bank,
        values: {
          PayoutField.name: 'Priya Sharma',
          PayoutField.account: '50100234564521',
          PayoutField.ifsc: 'HDFC0001234',
          PayoutField.pan: 'ABCDE1234F',
        },
        canSubmit: true,
      ),
    );
    testWidgets(
      'Submitting',
      (t) => _setup33(
        t,
        '33_Withdrawal-Setup_Submitting',
        body: PayoutSetupBody.form,
        selected: PayoutMethodType.upi,
        values: _upiFilled,
        canSubmit: true,
        submitting: true,
      ),
    );
  });

  group('51 KYC Status parity', () {
    testWidgets(
      'Not-Started',
      (t) => _kyc51(t, '51_KYC-Status_Not-Started', _kyc(KycStatus.notStarted, const [_t, _t, _t], const [])),
    );
    testWidgets(
      'In-Review',
      (t) => _kyc51(
        t,
        '51_KYC-Status_In-Review',
        _kyc(KycStatus.inReview, const [_d, _d, _c], [_submitted, _panOk, _bankOk, _review]),
      ),
    );
    testWidgets(
      'Verified',
      (t) => _kyc51(
        t,
        '51_KYC-Status_Verified',
        _kyc(KycStatus.verified, const [_d, _d, _d], [_submitted, _panOk, _bankOk, _approved]),
      ),
    );
    testWidgets(
      'Rejected-Name-Mismatch',
      (t) => _kyc51(
        t,
        '51_KYC-Status_Rejected-Name-Mismatch',
        _kyc(KycStatus.rejected, const [_d, _f, _t], [_submitted, _panOk, _bankFail], reason: KycReason.nameMismatch),
      ),
    );
    testWidgets(
      'Rejected-Invalid-PAN',
      (t) => _kyc51(
        t,
        '51_KYC-Status_Rejected-Invalid-PAN',
        _kyc(KycStatus.rejected, const [_f, _t, _t], [_submitted, _panFail], reason: KycReason.invalidPan),
      ),
    );
    testWidgets(
      'Manual-Review',
      (t) => _kyc51(
        t,
        '51_KYC-Status_Manual-Review',
        _kyc(KycStatus.manualReview, const [_d, _f, _c], [_submitted, _panOk, _bankFail, _review]),
      ),
    );
  });
}
