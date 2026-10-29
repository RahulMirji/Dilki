@Tags(['parity'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:frndu_mobile/features/payouts/data/payout_models.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_view.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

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
      fiatEstimate: FiatAmount(amountMinor: available * 7 ~/ 10, currency: 'USD'),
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
}
