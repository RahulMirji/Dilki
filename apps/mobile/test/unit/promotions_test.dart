import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_popup.dart';
import 'package:dilki_mobile/features/wallet/spin/data/spin_repository.dart';
import 'package:dilki_mobile/features/wallet/spin/spin_congrats.dart';
import 'package:dilki_mobile/features/wallet/spin/spin_wheel_popup.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/recharge_quote_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

class _Promotions implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  bool failSpin = true;
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? r, Future<void>? c) async {
    requests.add(o);
    if (o.method == 'POST' && o.path.endsWith('/spin') && failSpin) {
      failSpin = false;
      throw DioException(requestOptions: o, type: DioExceptionType.connectionError);
    }
    final body = o.path.endsWith('/recharge-quotes')
        ? {
            'quote': {
              'id': 'quote',
              'price': {'currency': 'INR', 'amount_minor': 13410},
              'original_price': {'currency': 'INR', 'amount_minor': 14900},
              'discount_paise': 1490,
              'diamonds': 14900,
              'subunits_per_diamond': 300,
            },
          }
        : o.method == 'GET'
        ? {
            'wheel': {
              'version': 'wheel-version',
              'segments': [2, 3, 4, 5, 7, 10],
              'spins_left': 1,
            },
          }
        : {
            'prize': {
              'id': 'reward',
              'segment_id': '10',
              'discount_percent': 10,
              'expires_at': null,
              'spins_left': 0,
              'max_discount_paise': 2000,
              'min_recharge_paise': 6200,
            },
          };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Wheel implements SpinRepository {
  @override
  Future<SpinWheel> wheel() async => const SpinWheel(
    segments: [2, 3, 4, 5, 7, 10],
    spinsLeft: 1,
    maxDiscountPaise: 2000,
    minRechargePaise: 6200,
    version: 'v',
  );
  @override
  Future<SpinPrize> spin() async => const SpinPrize(
    id: 'r',
    discountPercent: 10,
    expiresAt: null,
    spinsLeft: 0,
    maxDiscountPaise: 2000,
    minRechargePaise: 6200,
    segmentId: '10',
  );
}

void main() {
  test('a failed spin retry retains its key and displayed campaign version', () async {
    final adapter = _Promotions(),
        dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))..httpClientAdapter = _Promotions();
    dio.httpClientAdapter = adapter;
    addTearDown(dio.close);
    var n = 0;
    final spin = SpinRemote(dio, idempotencyKey: () => 'key-${n++}');
    await spin.wheel();
    await expectLater(spin.spin(), throwsA(isA<NetworkFailure>()));
    final prize = await spin.spin();
    final posts = adapter.requests.where((r) => r.method == 'POST').toList();
    expect(posts[0].headers['Idempotency-Key'], posts[1].headers['Idempotency-Key']);
    expect((posts[1].data as Map)['version'], 'wheel-version');
    expect(prize.segmentId, '10');
    expect(prize.maxDiscountPaise, 2000);
  });
  test('quote transport preserves exact discounted paise and package subunits', () async {
    final adapter = _Promotions(), dio = Dio(BaseOptions(baseUrl: 'https://mock.test'));
    dio.httpClientAdapter = adapter;
    addTearDown(dio.close);
    final quote = await RechargeQuotesRemote(dio).create('mini', rewardId: 'earned-reward');
    expect((adapter.requests.single.data as Map)['reward_id'], 'earned-reward');
    expect(quote.price.amountMinor, 13410);
    expect(quote.diamonds, 14900);
    expect(quote.denomination, 300);
    expect(rupeeAmount(quote.price.amountMinor, locale: 'en_IN'), '₹134.10');
    expect(diamondAmount(quote.diamonds, denomination: quote.denomination, locale: 'en'), '≈49.67');
  });
  testWidgets('ordinary recharge reminder has no invented promotion or countdown', (t) async {
    final offer = WalletOffer.fromJson(
      Json({
        'id': 'mini',
        'kind': 'RECHARGE_REMINDER',
        'bundle_id': 'mini',
        'diamonds': 14900,
        'subunits_per_diamond': 300,
        'price': {'currency': 'INR', 'amount_minor': 14900},
      }),
    );
    await pumpFrame(t, OfferPopup(offer: offer, balance: '66', onBuy: () async => false, onClose: () {}));
    expect(find.byKey(const ValueKey('home-offer-art')), findsOneWidget);
    expect(find.text('Pay ₹149'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-offer-original-price')), findsNothing);
    expect(find.text('Limited time'), findsNothing);
    expect(find.text('LIMITED-TIME OFFER'), findsNothing);
    expect(find.text('DIAMOND OFFER'), findsNothing);
    expect(find.text('SPECIAL\nDEAL'), findsNothing);
    expect(find.text('Discount offer'), findsNothing);
    expect(find.text('≈49.67 DIAMONDS'), findsNothing);
    expect(find.text('14,900'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('discount quote requires confirmation before returning to Checkout', (t) async {
    const quote = RechargeQuote(
      id: 'q',
      price: Money(amountMinor: 13410, currency: 'INR'),
      originalPrice: Money(amountMinor: 14900, currency: 'INR'),
      discountPaise: 1490,
      diamonds: 14900,
      denomination: 300,
    );
    bool? accepted;
    await pumpFrame(
      t,
      Builder(
        builder: (context) => GestureDetector(
          onTap: () async {
            accepted = await showRechargeQuote(context, quote);
          },
          child: const Text('open'),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(accepted, isNull);
    expect(find.text('Pay ₹134.10'), findsOneWidget);
    await t.tap(find.text('Pay ₹134.10'));
    await t.pumpAndSettle();
    expect(accepted, isTrue);
  });
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('promotion terms fit enlarged ${locale.languageCode} text on a small screen', (t) async {
      const offer = WalletOffer(
        id: 'offer',
        kind: OfferKind.firstRecharge,
        bundleId: 'mini',
        diamonds: 14900,
        subunitsPerDiamond: 300,
        price: Money(amountMinor: 14155, currency: 'INR'),
        originalPrice: Money(amountMinor: 14900, currency: 'INR'),
        maxDiscountPaise: 2000,
        minRechargePaise: 6200,
        nominalPercent: 5,
      );
      await pumpFrame(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: OfferPopup(offer: offer, balance: '66', onBuy: () async => false, onClose: () {}),
          ),
        ),
        size: const Size(320, 568),
        locale: locale,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await pumpFrame(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: SpinCongrats(
              prize: SpinPrize(
                id: 'real-prize',
                discountPercent: 10,
                expiresAt: DateTime.utc(2026, 12, 6, 18, 30),
                spinsLeft: 0,
                maxDiscountPaise: 2000,
                minRechargePaise: 6200,
                segmentId: '10',
              ),
              onRecharge: () {},
              onClose: () {},
            ),
          ),
        ),
        size: const Size(320, 568),
        locale: locale,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await pumpFrame(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: SpinWheelPopup(onRecharge: () {}),
          ),
        ),
        size: const Size(320, 568),
        locale: locale,
        overrides: [spinRepositoryProvider.overrideWithValue(_Wheel())],
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
