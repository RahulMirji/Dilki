import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/payouts/history/withdrawal_history_screen.dart';
import 'package:frndu_mobile/features/payouts/withdraw/withdraw_screen.dart';

/// UI Phase 4: 32, 33, 34, 34.1, 35, 51. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> payoutsScreens = {
  '34': (p) => WithdrawScreen(params: p),
  // The step-up is a sheet over 34; its route lands on 34, which runs the KYC check first.
  '34.1': (p) => WithdrawScreen(params: p),
  '35': (p) => WithdrawalHistoryScreen(params: p),
};
