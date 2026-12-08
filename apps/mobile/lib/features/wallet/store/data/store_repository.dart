import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/store/data/razorpay_purchases.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_usage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A store price in minor units (paise for INR).
class Money {
  const Money({required this.amountMinor, required this.currency});

  factory Money.fromJson(Json j) {
    final amount = j.integer('amount_minor');
    if (amount < 0) throw const ContractFailure('"amount_minor" must not be negative');
    final currency = j.str('currency');
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      throw ContractFailure('"currency" must be an ISO 4217 code, got $currency');
    }
    return Money(amountMinor: amount, currency: currency);
  }

  final int amountMinor;
  final String currency;
}

/// A diamond bundle of 30 Recharge Store (and the in-call micro-bundles of 22).
class StoreBundle {
  const StoreBundle({
    required this.id,
    required this.diamonds,
    required this.bonusPercent,
    required this.price,
    required this.vip,
    this.popular = false,
    this.subunitsPerDiamond = 1,
    this.name,
  });

  factory StoreBundle.fromJson(Json j) => StoreBundle(
    id: j.str('id'),
    diamonds: j.integer('diamonds'),
    bonusPercent: j.integer('bonus_percent'),
    price: Money.fromJson(j.obj('price')),
    vip: j.boolean('vip'),
    popular: j.raw['popular'] == true,
    subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
    name: j.strOrNull('name'),
  );

  final String id;
  final int diamonds;

  /// 0: no bonus ("Starter").
  final int bonusPercent;
  final Money price;
  final bool vip;
  final bool popular;
  final int subunitsPerDiamond;
  final String? name;
}

/// `GET /v1/wallet/store`: the balance (negative after a refund reversal) and the bundles.
class StoreCatalog {
  const StoreCatalog({
    required this.balance,
    required this.bundles,
    this.subunitsPerDiamond = 1,
    this.wholeDiamondBilling = false,
    this.legacyBalance = 0,
    this.newBalance,
    this.usageRates,
  });

  factory StoreCatalog.fromJson(Json j) {
    final raw = j.raw['bundles'];
    if (raw is! List) throw const ContractFailure('"bundles" must be a list');
    return StoreCatalog(
      balance: j.integer('balance'),
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
      wholeDiamondBilling: j.strOrNull('billing_policy') == 'WHOLE_DIAMOND_SECONDS',
      legacyBalance: j.raw['legacy_balance_subunits'] == null ? 0 : j.integer('legacy_balance_subunits'),
      newBalance: j.raw['new_balance_subunits'] == null ? null : j.integer('new_balance_subunits'),
      usageRates: switch (j.objOrNull('usage_rates')) {
        final rates? => RechargeUsageRates.fromJson(rates),
        null => null,
      },
      bundles: [for (final (i, b) in raw.indexed) StoreBundle.fromJson(Json.of(b, '"bundles[$i]"'))],
    );
  }

  final int balance;
  final int subunitsPerDiamond;
  final List<StoreBundle> bundles;
  final bool wholeDiamondBilling;
  final int legacyBalance;
  final int? newBalance;
  final RechargeUsageRates? usageRates;
}

abstract interface class StoreRepository {
  /// [inCall] asks for the in-call micro-bundles (22 Low Balance).
  Future<StoreCatalog> catalog({bool inCall = false});
}

class StoreRemote implements StoreRepository {
  StoreRemote(this._dio);

  final Dio _dio;

  @override
  Future<StoreCatalog> catalog({bool inCall = false}) async {
    try {
      final res = await _dio.get<Object?>(
        '/wallet/store',
        queryParameters: inCall ? const {'context': 'in_call'} : null,
      );
      return StoreCatalog.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final storeRepositoryProvider = Provider<StoreRepository>((ref) => StoreRemote(ref.watch(dioProvider)));

/// The platform store (App Store / Google Play). [purchase] runs the store sheet and returns the
/// Dilki order id to follow on 48 Payment Result.
abstract interface class StorePurchases {
  Future<String> purchase(String bundleId);
}

/// Quote-aware Checkout retains the same captured-payment recovery contract.
abstract interface class QuotedStorePurchases {
  Future<String> purchaseQuote(String quoteId);
}

/// Optional warm-up. It never creates a payment order or opens Checkout.
abstract interface class PreparedStorePurchases {
  Future<void> prepare();
}

/// Used until the store plugin is wired in: every purchase fails, so the UI shows its error.
class StorePurchasesUnavailable implements StorePurchases {
  const StorePurchasesUnavailable();

  @override
  Future<String> purchase(String bundleId) => Future.error(const UnexpectedFailure('Store purchases are not set up'));
}

final storePurchasesProvider = Provider<StorePurchases>((ref) {
  final account = ref.watch(chatAccountProvider);
  final purchases = RazorpayPurchases(ref.watch(dioProvider), expectedAccountId: account);
  ref.onDispose(purchases.dispose);
  return purchases;
});
