import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class LowBalanceState {
  const LowBalanceState();
}

class LowBalanceLoading extends LowBalanceState {
  const LowBalanceLoading();
}

class LowBalanceUnavailable extends LowBalanceState {
  const LowBalanceUnavailable(this.failure);

  final AppFailure failure;
}

class LowBalanceReady extends LowBalanceState {
  const LowBalanceReady({required this.bundles, this.purchasing, this.failed = false});

  /// The in-call micro-bundles (`GET /wallet/store?context=in_call`).
  final List<StoreBundle> bundles;
  final String? purchasing;

  /// The last purchase failed; the sheet shows the inline error until the next attempt.
  final bool failed;
}

/// What a top-up ended with: the diamonds added, or nothing (failed, or another purchase ran).
typedef TopUp = ({String orderId, int diamonds});

/// 22 Low Balance sheet: loads the in-call micro-bundles once and runs one store purchase at a time.
class LowBalanceController extends Notifier<LowBalanceState> {
  @override
  LowBalanceState build() {
    final purchases = ref.read(storePurchasesProvider);
    if (purchases is PreparedStorePurchases) unawaited((purchases as PreparedStorePurchases).prepare());
    unawaited(Future.microtask(load));
    return const LowBalanceLoading();
  }

  Future<void> load() async {
    state = const LowBalanceLoading();
    try {
      final c = await ref.read(storeRepositoryProvider).catalog(inCall: true);
      if (ref.mounted) state = LowBalanceReady(bundles: c.bundles);
    } on Object catch (e) {
      if (ref.mounted) state = LowBalanceUnavailable(AppFailure.from(e));
    }
  }

  Future<TopUp?> buy(StoreBundle bundle) async {
    final s = state;
    if (s is! LowBalanceReady || s.purchasing != null) return null;
    state = LowBalanceReady(bundles: s.bundles, purchasing: bundle.id);
    try {
      final orderId = await ref.read(storePurchasesProvider).purchase(bundle.id);
      // Once an order exists, keep its recovery route even when this optional read fails.
      var diamonds = 0;
      try {
        final order = await ref.read(paymentOrderRepositoryProvider).getOrder(orderId);
        if (order.status == PaymentOrderStatus.succeeded) diamonds = order.diamonds;
      } on Object {
        /* The payment result owns bounded confirmation retries. */
      }
      if (ref.mounted) state = LowBalanceReady(bundles: s.bundles);
      return (orderId: orderId, diamonds: diamonds);
    } on Object catch (_) {
      if (ref.mounted) state = LowBalanceReady(bundles: s.bundles, failed: true);
      return null;
    }
  }
}

final lowBalanceControllerProvider = NotifierProvider.autoDispose<LowBalanceController, LowBalanceState>(
  LowBalanceController.new,
);
