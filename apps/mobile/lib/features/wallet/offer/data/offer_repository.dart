import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why the user gets the offer. Unknown server values are [promo], so a new kind never breaks
/// the app.
enum OfferKind {
  /// No successful recharge yet (PRD 30 first-recharge offer).
  firstRecharge,

  /// A promotion that is running now.
  promo,
  reminder;

  static OfferKind parse(Object? value) => switch (value) {
    'FIRST_RECHARGE' => OfferKind.firstRecharge,
    'RECHARGE_REMINDER' => OfferKind.reminder,
    _ => OfferKind.promo,
  };
}

/// The diamond offer of the Explore popup (`GET /v1/wallet/offer`). The server decides who gets
/// one: users with no recharge yet, or everyone a running promotion targets.
class WalletOffer {
  const WalletOffer({
    required this.id,
    required this.kind,
    required this.bundleId,
    required this.diamonds,
    required this.price,
    this.bonusDiamonds = 0,
    this.originalPrice,
    this.expiresAt,
    this.serverOffset = Duration.zero,
    this.subunitsPerDiamond = 1,
    this.maxDiscountPaise = 0,
    this.minRechargePaise = 0,
    this.nominalPercent,
    this.rewardId,
    this.campaignVersion,
    this.pricingVersion,
    this.resumeQuoteId,
  });

  factory WalletOffer.fromJson(Json j) {
    final diamonds = j.integer('diamonds');
    if (diamonds <= 0) throw const ContractFailure('"diamonds" must be positive');
    final bonus = j.raw['bonus_diamonds'];
    final original = j.objOrNull('original_price');
    final price = Money.fromJson(j.obj('price'));
    final was = original == null ? null : Money.fromJson(original);
    return WalletOffer(
      id: j.str('id'),
      serverOffset: j.dateTimeOrNull('server_time')?.difference(DateTime.now().toUtc()) ?? Duration.zero,
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
      maxDiscountPaise: j.raw['max_discount_paise'] is int ? j.integer('max_discount_paise') : 0,
      minRechargePaise: j.raw['min_recharge_paise'] is int ? j.integer('min_recharge_paise') : 0,
      nominalPercent: j.raw['discount_percent'] is int ? j.integer('discount_percent') : null,
      rewardId: j.strOrNull('reward_id'),
      campaignVersion: j.strOrNull('campaign_version'),
      pricingVersion: j.strOrNull('pricing_version'),
      resumeQuoteId: j.strOrNull('resume_quote_id'),
      kind: OfferKind.parse(j.raw['kind']),
      bundleId: j.str('bundle_id'),
      diamonds: diamonds,
      bonusDiamonds: bonus is int && bonus > 0 ? bonus : 0,
      price: price,
      // Only a higher price in the same currency is a discount.
      originalPrice: was != null && was.currency == price.currency && was.amountMinor > price.amountMinor ? was : null,
      expiresAt: j.dateTimeOrNull('expires_at'),
    );
  }

  final Duration serverOffset;
  final int subunitsPerDiamond, maxDiscountPaise, minRechargePaise;
  final int? nominalPercent;
  final String? rewardId, campaignVersion, pricingVersion, resumeQuoteId;
  final String id;
  final OfferKind kind;

  /// The store product Buy Now purchases.
  final String bundleId;
  final int diamonds;

  /// Extra diamonds on top of [diamonds]; 0 hides the line.
  final int bonusDiamonds;
  final Money price;

  /// The price before the discount (struck through); null when there is none.
  final Money? originalPrice;

  /// When the offer ends (the countdown); null shows none.
  final DateTime? expiresAt;

  /// The discount in whole percent, or null without [originalPrice].
  int? get discountPercent {
    if (nominalPercent != null && nominalPercent! > 0) return nominalPercent;
    final was = originalPrice;
    if (was == null) return null;
    return ((was.amountMinor - price.amountMinor) * 100 / was.amountMinor).round();
  }

  bool expired(DateTime now) => expiresAt != null && !expiresAt!.isAfter(now.add(serverOffset));
}

abstract interface class OfferRepository {
  /// The offer for this user now, or null when there is none.
  Future<WalletOffer?> current();
}

class OfferRemote implements OfferRepository {
  OfferRemote(this._dio);

  final Dio _dio;

  @override
  Future<WalletOffer?> current() async {
    try {
      final res = await _dio.get<Object?>('/wallet/offer', queryParameters: {'version': '2'});
      final offer = Json.of(res.data).objOrNull('offer');
      return offer == null ? null : WalletOffer.fromJson(offer);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final offerRepositoryProvider = Provider<OfferRepository>((ref) => OfferRemote(ref.watch(dioProvider)));
