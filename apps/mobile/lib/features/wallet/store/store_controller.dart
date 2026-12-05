import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class StoreState {
  const StoreState();
}

class StoreLoading extends StoreState {
  const StoreLoading();
}

class StoreFailed extends StoreState {
  const StoreFailed(this.failure);

  final AppFailure failure;
}

class StoreLoaded extends StoreState {
  const StoreLoaded({required this.catalog, this.purchasing});

  final StoreCatalog catalog;

  /// The bundle whose store purchase is running; the others are dimmed.
  final String? purchasing;
}

/// What a purchase ended with, for the screen to act on.
sealed class PurchaseOutcome {
  const PurchaseOutcome();
}

class PurchaseCompleted extends PurchaseOutcome {
  const PurchaseCompleted(this.orderId);

  final String orderId;
}

class PurchaseFailed extends PurchaseOutcome {
  const PurchaseFailed([this.failure]);
  final AppFailure? failure;
}

class StoreController extends Notifier<StoreState> {
  @override
  StoreState build() {
    final purchases = ref.read(storePurchasesProvider);
    if (purchases is PreparedStorePurchases) unawaited((purchases as PreparedStorePurchases).prepare());
    unawaited(Future.microtask(load));
    return const StoreLoading();
  }

  Future<void> load() async {
    state = const StoreLoading();
    try {
      final catalog = await ref.read(storeRepositoryProvider).catalog();
      if (ref.mounted) state = StoreLoaded(catalog: catalog);
    } on Object catch (e) {
      if (ref.mounted) state = StoreFailed(AppFailure.from(e));
    }
  }

  /// Runs the store purchase of [bundleId]. Null while another purchase runs or before the
  /// catalog loaded.
  Future<PurchaseOutcome?> buy(String bundleId) => _buy(bundleId, null);
  Future<PurchaseOutcome?> buyQuote(String bundleId, String quoteId) => _buy(bundleId, quoteId);
  Future<PurchaseOutcome?> _buy(String bundleId, String? quoteId) async {
    final s = state;
    if (s is! StoreLoaded || s.purchasing != null) return null;
    state = StoreLoaded(catalog: s.catalog, purchasing: bundleId);
    try {
      final purchases = ref.read(storePurchasesProvider);
      final orderId = quoteId != null && purchases is QuotedStorePurchases
          ? await (purchases as QuotedStorePurchases).purchaseQuote(quoteId)
          : await purchases.purchase(bundleId);
      return PurchaseCompleted(orderId);
    } on Object catch (error) {
      return PurchaseFailed(AppFailure.from(error));
    } finally {
      if (ref.mounted) state = StoreLoaded(catalog: s.catalog);
    }
  }
}

final storeControllerProvider = NotifierProvider.autoDispose<StoreController, StoreState>(StoreController.new);
