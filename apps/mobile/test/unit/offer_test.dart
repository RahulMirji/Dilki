import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_controller.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_popup.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

final _now = DateTime.utc(2026, 10, 31, 12);

Map<String, Object?> _offerJson({String? expiresAt, int? was = 49900, Object? kind = 'FIRST_RECHARGE'}) => {
  'id': 'OFF-1',
  'kind': kind,
  'bundle_id': 'B1200',
  'diamonds': 1200,
  'price': {'amount_minor': 29900, 'currency': 'INR'},
  if (was != null) 'original_price': {'amount_minor': was, 'currency': 'INR'},
  'expires_at': ?expiresAt,
};

class _FakeOffers implements OfferRepository {
  _FakeOffers(this.answer);

  WalletOffer? answer;
  AppFailure? failure;
  var calls = 0;

  @override
  Future<WalletOffer?> current() async {
    calls++;
    if (failure != null) throw failure!;
    return answer;
  }
}

WalletOffer _offer({Duration? left = const Duration(hours: 23, minutes: 59, seconds: 46)}) => WalletOffer(
  id: 'OFF-1',
  kind: OfferKind.firstRecharge,
  bundleId: 'B1200',
  diamonds: 1200,
  price: const Money(amountMinor: 29900, currency: 'INR'),
  originalPrice: const Money(amountMinor: 49900, currency: 'INR'),
  expiresAt: left == null ? null : _now.add(left),
);

void main() {
  group('OfferRemote', () {
    test('reads the offer; null when there is none', () async {
      final server = _Server(200, {'offer': _offerJson(expiresAt: '2026-11-01T12:00:00Z')});
      final offer = await OfferRemote(_dio(server)).current();
      expect(server.last!.path, '/wallet/offer');
      expect(offer!.kind, OfferKind.firstRecharge);
      expect(offer.bundleId, 'B1200');
      expect(offer.discountPercent, 40);
      expect(offer.expiresAt, DateTime.utc(2026, 11, 1, 12));
      expect(await OfferRemote(_dio(_Server(200, {'offer': null}))).current(), isNull);
    });

    test('an unknown kind is a promo; a lower or other-currency original price is no discount', () {
      expect(WalletOffer.fromJson(Json(_offerJson(kind: 'DIWALI'))).kind, OfferKind.promo);
      expect(WalletOffer.fromJson(Json(_offerJson(was: 100))).originalPrice, isNull);
      final other = _offerJson()..['original_price'] = {'amount_minor': 99900, 'currency': 'USD'};
      expect(WalletOffer.fromJson(Json(other)).discountPercent, isNull);
    });

    test('no price, no diamonds or a bad date is a ContractFailure', () async {
      for (final body in [
        _offerJson()..remove('price'),
        _offerJson()..['diamonds'] = 0,
        _offerJson(expiresAt: 'tomorrow'),
      ]) {
        await expectLater(OfferRemote(_dio(_Server(200, {'offer': body}))).current(), throwsA(isA<ContractFailure>()));
      }
    });
  });

  group('OfferPopupController', () {
    ProviderContainer container(_FakeOffers repo) {
      final c = ProviderContainer(
        overrides: [offerRepositoryProvider.overrideWithValue(repo), clockProvider.overrideWithValue(() => _now)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('asks once per launch', () async {
      final repo = _FakeOffers(_offer());
      final c = container(repo);
      expect(await c.read(offerPopupProvider.notifier).take(), isNotNull);
      expect(await c.read(offerPopupProvider.notifier).take(), isNull);
      expect(repo.calls, 1);
    });

    test('an expired offer or a failed request shows nothing', () async {
      final expired = _FakeOffers(_offer(left: const Duration(seconds: -1)));
      expect(await container(expired).read(offerPopupProvider.notifier).take(), isNull);
      final failing = _FakeOffers(_offer())..failure = const NetworkFailure();
      expect(await container(failing).read(offerPopupProvider.notifier).take(), isNull);
    });
  });

  group('OfferPopup', () {
    Future<void> pump(WidgetTester t, Widget child, {DateTime Function()? clock}) async {
      await loadAppFonts();
      await t.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(clock ?? () => _now)],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Scaffold(body: child),
          ),
        ),
      );
    }

    testWidgets('shows backend prices and actual savings; Pay buys and a failure says so', (t) async {
      var buys = 0;
      var ok = false;
      var closed = 0;
      await pump(
        t,
        OfferPopup(
          offer: _offer(),
          balance: '1,250',
          onBuy: () async {
            buys++;
            return ok;
          },
          onClose: () => closed++,
        ),
      );
      expect(find.byKey(const ValueKey('home-offer-art')), findsOneWidget);
      expect(find.text('1,200 DIAMONDS'), findsNothing);
      expect(find.text('23:59:46'), findsNothing);
      expect(find.text('₹299'), findsOneWidget);
      expect(find.text('₹499'), findsOneWidget);
      expect(find.text('Save ₹200 · 40.1% off'), findsOneWidget);
      expect(find.text('1,250'), findsNothing);
      expect(find.text('A Little More.'), findsNothing);
      expect(find.text('A Lot More Fun.'), findsNothing);
      expect(find.byIcon(Icons.card_giftcard_rounded), findsNothing);

      await t.tap(find.text('Pay ₹299'));
      await t.pump();
      expect(buys, 1);
      expect(find.text("That purchase didn't go through. Try again."), findsOneWidget);

      ok = true;
      await t.tap(find.text('Pay ₹299'));
      await t.pump();
      expect(buys, 2);
      expect(find.text("That purchase didn't go through. Try again."), findsNothing);

      await t.tap(find.bySemanticsLabel('Close offer'));
      expect(closed, 1);
    });

    testWidgets('a capped discount displays actual savings instead of its nominal percentage', (t) async {
      await pump(
        t,
        OfferPopup(
          offer: const WalletOffer(
            id: 'capped',
            kind: OfferKind.promo,
            bundleId: 'bundle',
            diamonds: 500,
            price: Money(amountMinor: 12900, currency: 'INR'),
            originalPrice: Money(amountMinor: 14900, currency: 'INR'),
            nominalPercent: 20,
          ),
          balance: null,
          onBuy: () async => false,
          onClose: () {},
        ),
      );
      expect(find.text('Pay ₹129'), findsOneWidget);
      expect(find.text('Save ₹20 · 13.4% off'), findsOneWidget);
      expect(find.textContaining('20%'), findsNothing);
    });

    testWidgets('an offer expiring during purchase keeps its route until the purchase finishes', (t) async {
      var now = _now, closed = 0;
      final purchase = Completer<bool>();
      await pump(
        t,
        OfferPopup(
          offer: _offer(left: const Duration(seconds: 1)),
          balance: null,
          onBuy: () => purchase.future,
          onClose: () => closed++,
        ),
        clock: () => now,
      );
      await t.tap(find.text('Pay ₹299'));
      await t.pump();
      now = now.add(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 2));
      expect(closed, 0);
      purchase.complete(true);
      await t.pump();
      expect(closed, 1);
    });

    testWidgets('closes itself when the countdown reaches zero', (t) async {
      var now = _now;
      var closed = 0;
      await pump(
        t,
        OfferPopup(
          offer: _offer(left: const Duration(seconds: 2)),
          balance: null,
          onBuy: () async => true,
          onClose: () => closed++,
        ),
        clock: () => now,
      );
      expect(find.text('00:00:02'), findsNothing);
      now = now.add(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('00:00:01'), findsNothing);
      now = now.add(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(closed, 1);
      await t.pump(const Duration(seconds: 2));
      expect(closed, 1);
    });

    testWidgets('showOfferPopup opens over the screen and the scrim closes it', (t) async {
      await loadAppFonts();
      await t.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(() => _now)],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Builder(
              builder: (context) => Center(
                child: GestureDetector(
                  onTap: () =>
                      unawaited(showOfferPopup(context, offer: _offer(), balance: null, onBuy: () async => true)),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Pay ₹299'), findsOneWidget);
      await t.tapAt(const Offset(5, 400));
      await t.pumpAndSettle();
      expect(find.text('Pay ₹299'), findsNothing);
    });
  });
}
