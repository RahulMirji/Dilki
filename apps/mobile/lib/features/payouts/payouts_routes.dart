import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_screen.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_screen.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_screen.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_screen.dart';

/// UI Phase 4: 32, 33, 34, 34.1, 35, 51. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> payoutsScreens = {
  '32': (_) => const HostWalletScreen(),
  '33': (params) => PayoutSetupScreen(params: params),
  '34': (params) => WithdrawScreen(params: params),
  // The step-up is a sheet over 34; its route lands on 34, which runs the KYC check first.
  '34.1': (params) => WithdrawScreen(params: params),
  '35': (params) => WithdrawalHistoryScreen(params: params),
  '51': (_) => const KycScreen(),
};
