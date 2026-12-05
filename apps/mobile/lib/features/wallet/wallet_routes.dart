import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_screen.dart';
import 'package:dilki_mobile/features/wallet/store/store_screen.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_screen.dart';

/// UI Phase 3: 30, 31, 48. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> walletScreens = {
  '30': (params) => StoreScreen(params: params),
  '31': (params) => TransactionsScreen(params: params),
  '48': (params) => PaymentResultScreen(params: params),
};
