import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_usage.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RechargeQuote {
  const RechargeQuote({
    required this.id,
    required this.price,
    required this.originalPrice,
    required this.discountPaise,
    required this.diamonds,
    required this.denomination,
    this.bundleName,
    this.usageRates,
  });
  factory RechargeQuote.fromJson(Json j) => RechargeQuote(
    id: j.str('id'),
    price: Money.fromJson(j.obj('price')),
    originalPrice: Money.fromJson(j.obj('original_price')),
    discountPaise: j.integer('discount_paise'),
    diamonds: j.integer('diamonds'),
    denomination: j.integer('subunits_per_diamond'),
    bundleName: j.strOrNull('bundle_name'),
    usageRates: switch (j.objOrNull('usage_rates')) {
      final rates? => RechargeUsageRates.fromJson(rates),
      null => null,
    },
  );
  final String id;
  final Money price, originalPrice;
  final int discountPaise, diamonds, denomination;
  final String? bundleName;
  final RechargeUsageRates? usageRates;
}

abstract interface class RechargeQuotes {
  Future<RechargeQuote> create(String bundleId, {String? rewardId, String? campaignVersion, String? pricingVersion});
  Future<List<({String id, int percent, String? resumeQuoteId})>> rewards();
}

class RechargeQuotesRemote implements RechargeQuotes {
  RechargeQuotesRemote(this.dio, {this.expectedAccountId});
  final String? expectedAccountId;
  Options get _options => Options(extra: {if (expectedAccountId != null) 'expectedAccountId': expectedAccountId});
  final Dio dio;
  @override
  Future<RechargeQuote> create(
    String bundleId, {
    String? rewardId,
    String? campaignVersion,
    String? pricingVersion,
  }) async {
    try {
      final r = await dio.post<Object?>(
        '/wallet/recharge-quotes',
        options: _options,
        data: {
          'bundle_id': bundleId,
          'reward_id': ?rewardId,
          'campaign_version': ?campaignVersion,
          'pricing_version': ?pricingVersion,
        },
      );
      return RechargeQuote.fromJson(Json.of(r.data).obj('quote'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<List<({String id, int percent, String? resumeQuoteId})>> rewards() async {
    try {
      final r = await dio.get<Object?>('/wallet/rewards', options: _options);
      final raw = Json.of(r.data).raw['items'];
      if (raw is! List) throw const ContractFailure('rewards must be a list');
      return [
        for (final value in raw)
          (
            id: Json.of(value).str('id'),
            percent: Json.of(value).integer('discount_percent'),
            resumeQuoteId: Json.of(value).strOrNull('resume_quote_id'),
          ),
      ];
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final rechargeQuotesProvider = Provider<RechargeQuotes>(
  (ref) => RechargeQuotesRemote(ref.watch(dioProvider), expectedAccountId: ref.watch(chatAccountProvider)),
);
