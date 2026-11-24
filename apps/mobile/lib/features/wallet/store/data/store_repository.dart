import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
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
  });

  factory StoreBundle.fromJson(Json j) => StoreBundle(
    id: j.str('id'),
    diamonds: j.integer('diamonds'),
    bonusPercent: j.integer('bonus_percent'),
    price: Money.fromJson(j.obj('price')),
    vip: j.boolean('vip'),
  );

  final String id;
  final int diamonds;

  /// 0: no bonus ("Starter").
  final int bonusPercent;
  final Money price;
  final bool vip;
}

/// `GET /v1/wallet/store`: the balance (negative after a refund reversal) and the bundles.
class StoreCatalog {
  const StoreCatalog({required this.balance, required this.bundles});

  factory StoreCatalog.fromJson(Json j) {
    final raw = j.raw['bundles'];
    if (raw is! List) throw const ContractFailure('"bundles" must be a list');
    return StoreCatalog(
      balance: j.integer('balance'),
      bundles: [for (final (i, b) in raw.indexed) StoreBundle.fromJson(Json.of(b, '"bundles[$i]"'))],
    );
  }

  final int balance;
  final List<StoreBundle> bundles;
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

/// Used until the store plugin is wired in: every purchase fails, so the UI shows its error.
class StorePurchasesUnavailable implements StorePurchases {
  const StorePurchasesUnavailable();

  @override
  Future<String> purchase(String bundleId) => Future.error(const UnexpectedFailure('Store purchases are not set up'));
}

final storePurchasesProvider = Provider<StorePurchases>((ref) => const StorePurchasesUnavailable());
