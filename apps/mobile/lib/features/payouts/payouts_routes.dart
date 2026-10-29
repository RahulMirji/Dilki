import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/payouts/kyc/kyc_screen.dart';
import 'package:frndu_mobile/features/payouts/setup/payout_setup_screen.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_screen.dart';

/// UI Phase 4: 32, 33, 34, 34.1, 35, 51. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> payoutsScreens = {
  '32': (_) => const HostWalletScreen(),
  '33': (params) => PayoutSetupScreen(params: params),
  '51': (_) => const KycScreen(),
};
