import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/store_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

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

Map<String, Object?> _bundle(String id, int diamonds, {int bonus = 0, bool vip = false}) => {
  'id': id,
  'diamonds': diamonds,
  'bonus_percent': bonus,
  'price': {'amount_minor': diamonds * 100, 'currency': 'INR'},
  'vip': vip,
};

const _catalog = StoreCatalog(
  balance: 1250,
  bundles: [
    StoreBundle(
      id: 'B100',
      diamonds: 100,
      bonusPercent: 0,
      price: Money(amountMinor: 29900, currency: 'INR'),
      vip: false,
    ),
  ],
);

class _FakeStore implements StoreRepository {
  _FakeStore({this.failure, this.data = _catalog});

  AppFailure? failure;
  final StoreCatalog data;
  var calls = 0;

  @override
  Future<StoreCatalog> catalog({bool inCall = false}) async {
    calls++;
    if (failure != null) throw failure!;
    return data;
  }
}

class _FakePurchases implements StorePurchases {
  final completer = Completer<String>();
  final bought = <String>[];

  @override
  Future<String> purchase(String bundleId) {
    bought.add(bundleId);
    return completer.future;
  }
}

class _QuotedPurchases extends _FakePurchases implements QuotedStorePurchases {
  final quotes = <String>[];

  @override
  Future<String> purchaseQuote(String quoteId) {
    quotes.add(quoteId);
    return completer.future;
  }
}

class _Quotes implements RechargeQuotes {
  _Quotes({this.unavailable = false});
  final bool unavailable;

  @override
  Future<RechargeQuote> create(
    String bundleId, {
    String? rewardId,
    String? campaignVersion,
    String? pricingVersion,
  }) async {
    if (unavailable) throw const ApiFailure(status: 503, code: 'PROMOTIONS_UNAVAILABLE', message: 'Unavailable');
    return const RechargeQuote(
      id: 'Q100',
      bundleName: 'Basic',
      price: Money(amountMinor: 29900, currency: 'INR'),
      originalPrice: Money(amountMinor: 29900, currency: 'INR'),
      discountPaise: 0,
      diamonds: 100,
      denomination: 1,
    );
  }

  @override
  Future<List<({String id, int percent, String? resumeQuoteId})>> rewards() async => [];
}

class _ShellRepo implements ShellRepository {
  /// How many times the summary (balance, badge, drawer) was read.
  var reads = 0;

  /// The balance the next read answers with.
  var balance = 1250;

  @override
  Future<ShellSummary> summary() async {
    reads++;
    return ShellSummary(
      nickname: 'Priya',
      publicId: '4821930',
      avatarUrl: null,
      diamondBalance: balance,
      availableEarnings: 0,
      isApprovedHost: false,
      unreadChats: 0,
    );
  }
}

ProviderContainer _container(StoreRepository repo, StorePurchases purchases) {
  final c = ProviderContainer(
    overrides: [storeRepositoryProvider.overrideWithValue(repo), storePurchasesProvider.overrideWithValue(purchases)],
  );
  addTearDown(c.dispose);
  c.listen(storeControllerProvider, (_, _) {});
  return c;
}

void main() {
  group('StoreRemote', () {
    test('maps balance and bundles; in-call asks for the micro-bundles', () async {
      final server = _Server(200, {
        'balance': -120,
        'bundles': [_bundle('B100', 100), _bundle('B3000', 3000, bonus: 30, vip: true)],
      });
      final repo = StoreRemote(_dio(server));
      final c = await repo.catalog();
      expect(server.last!.path, '/wallet/store');
      expect(server.last!.queryParameters, isEmpty);
      expect(c.balance, -120);
      expect(c.bundles.map((b) => b.id), ['B100', 'B3000']);
      expect(c.bundles.last.vip, isTrue);
      expect(c.bundles.last.bonusPercent, 30);
      expect(c.bundles.last.price.amountMinor, 300000);

      await repo.catalog(inCall: true);
      expect(server.last!.queryParameters, {'context': 'in_call'});
    });

    test('a bundle without a price, a bad currency or no bundles list is a ContractFailure', () async {
      final noPrice = _bundle('B1', 1)..remove('price');
      final badCurrency = _bundle('B1', 1)..['price'] = {'amount_minor': 100, 'currency': 'RUPEES'};
      for (final body in [
        {
          'balance': 0,
          'bundles': [noPrice],
        },
        {
          'balance': 0,
          'bundles': [badCurrency],
        },
        {'balance': 0},
        {'bundles': <Object>[]},
      ]) {
        await expectLater(StoreRemote(_dio(_Server(200, body))).catalog(), throwsA(isA<ContractFailure>()));
      }
    });

    test('a server error becomes an ApiFailure', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'x'},
      });
      await expectLater(StoreRemote(_dio(server)).catalog(), throwsA(isA<ApiFailure>()));
    });
  });

  group('StoreController', () {
    test('loads, then a failed load can be retried', () async {
      final repo = _FakeStore(failure: const NetworkFailure());
      final c = _container(repo, _FakePurchases());
      await pumpEventQueue();
      expect(c.read(storeControllerProvider), isA<StoreFailed>());
      repo.failure = null;
      await c.read(storeControllerProvider.notifier).load();
      expect(c.read(storeControllerProvider), isA<StoreLoaded>());
      expect(repo.calls, 2);
    });

    test('buy marks the bundle, ignores a second tap, then returns the order', () async {
      final purchases = _FakePurchases();
      final c = _container(_FakeStore(), purchases);
      await pumpEventQueue();
      final ctrl = c.read(storeControllerProvider.notifier);
      final first = ctrl.buy('B100');
      expect((c.read(storeControllerProvider) as StoreLoaded).purchasing, 'B100');
      expect(await ctrl.buy('B100'), isNull);
      purchases.completer.complete('ORD-1');
      expect(await first, isA<PurchaseCompleted>().having((o) => o.orderId, 'orderId', 'ORD-1'));
      expect((c.read(storeControllerProvider) as StoreLoaded).purchasing, isNull);
      expect(purchases.bought, ['B100']);
    });

    test('a failed purchase clears the processing state', () async {
      final purchases = _FakePurchases();
      final c = _container(_FakeStore(), purchases);
      await pumpEventQueue();
      final pending = c.read(storeControllerProvider.notifier).buy('B100');
      purchases.completer.completeError(const UnexpectedFailure('cancelled'));
      expect(await pending, isA<PurchaseFailed>());
      expect((c.read(storeControllerProvider) as StoreLoaded).purchasing, isNull);
    });
  });

  for (final (failure, message) in <(AppFailure, String)>[
    (
      const ApiFailure(status: 429, code: 'PAYMENT_PROVIDER_RATE_LIMITED'),
      'Checkout is busy. Please wait a minute and try again. If money was deducted, check your purchase history first.',
    ),
    (
      const ApiFailure(status: 429, code: 'WALLET_CHECKOUT_LIMIT'),
      'You already have several payments in progress. Check transaction history before trying again.',
    ),
    (
      const ApiFailure(status: 429, code: 'WALLET_RECHARGE_LIMIT'),
      'You’ve reached the recharge limit for now. Try again later.',
    ),
    (
      const ApiFailure(status: 503, code: 'PAYMENT_TEST_CONFIGURATION_REQUIRED'),
      'Payments are temporarily unavailable. Please try again later.',
    ),
    (const NetworkFailure(), 'Couldn’t connect to payments. Check your connection and try again.'),
  ]) {
    testWidgets('checkout explains ${failure.runtimeType} ${failure is ApiFailure ? failure.code : ''}', (t) async {
      final purchases = _FakePurchases();
      await pumpFrame(
        t,
        const StoreScreen(params: {}),
        overrides: [
          storeRepositoryProvider.overrideWithValue(_FakeStore()),
          storePurchasesProvider.overrideWithValue(purchases),
          shellRepositoryProvider.overrideWithValue(_ShellRepo()),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('100 diamonds')));
      await t.pumpAndSettle();
      expect(purchases.bought, isEmpty);
      await t.tap(find.byKey(const ValueKey('package-pay')));
      purchases.completer.completeError(failure);
      await t.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final unavailable in [false, true]) {
    testWidgets('undiscounted checkout requires confirmation, promotions unavailable: $unavailable', (t) async {
      final purchases = _QuotedPurchases();
      await pumpFrame(
        t,
        const StoreScreen(params: {}),
        overrides: [
          storeRepositoryProvider.overrideWithValue(_FakeStore()),
          storePurchasesProvider.overrideWithValue(purchases),
          rechargeQuotesProvider.overrideWithValue(_Quotes(unavailable: unavailable)),
          shellRepositoryProvider.overrideWithValue(_ShellRepo()),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('100 diamonds')));
      await t.pumpAndSettle();
      expect(find.text('Pay ₹299'), findsOneWidget);
      expect(purchases.bought, isEmpty);
      expect(purchases.quotes, isEmpty);
      await t.tap(find.byKey(const ValueKey('package-close')));
      await t.pumpAndSettle();
      expect(purchases.bought, isEmpty);
      expect(purchases.quotes, isEmpty);
      await t.tap(find.bySemanticsLabel(RegExp('100 diamonds')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('package-pay')));
      await t.pump();
      expect(purchases.quotes, unavailable ? isEmpty : ['Q100']);
      expect(purchases.bought, unavailable ? ['B100'] : isEmpty);
      purchases.completer.completeError(const NetworkFailure());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('pushed store: back pops; a completed purchase opens 48 with the order', (t) async {
    await loadAppFonts();
    final purchases = _FakePurchases();
    final shell = _ShellRepo();
    final router = GoRouter(
      initialLocation: '/screen/13',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => switch (state.pathParameters['id']) {
            '30' => StoreScreen(params: state.uri.queryParameters),
            final id => Text('screen $id ${state.uri.queryParameters}'),
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_FakeStore()),
          storePurchasesProvider.overrideWithValue(purchases),
          shellRepositoryProvider.overrideWithValue(shell),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      ),
    );
    unawaited(router.push('/screen/30?from=22'));
    await t.pumpAndSettle();
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.byType(DilkiBottomNav), findsNothing);
    expect(find.text('1,250'), findsOneWidget);

    await t.tap(find.bySemanticsLabel(RegExp('100 diamonds')));
    await t.pumpAndSettle();
    expect(purchases.bought, isEmpty);
    await t.tap(find.byKey(const ValueKey('package-pay')));
    await t.pump();
    purchases.completer.complete('ORD-9');
    await t.pumpAndSettle();
    expect(find.text('screen 48 {order: ORD-9, celebrate: 1}'), findsOneWidget);

    // Back from 48 after the purchase: the prices and the shell's balance are read again, so the
    // header and the side drawer show the new balance and not the old one.
    final readsBefore = shell.reads;
    shell.balance = 1800;
    router.pop();
    await t.pumpAndSettle();
    expect(shell.reads, greaterThan(readsBefore), reason: 'the shell summary must be refreshed after a purchase');
    router.go('/screen/30');
    await t.pumpAndSettle();
    expect(find.byType(DilkiBottomNav), findsOneWidget);
    expect(t.widget<DilkiBottomNav>(find.byType(DilkiBottomNav)).active, 2);
  });

  testWidgets('store passes each tapped card icon and popular badge dynamically to the modal', (t) async {
    final multiCatalog = StoreCatalog(
      balance: 1250,
      subunitsPerDiamond: 300,
      bundles: [
        for (final (id, name, diamonds, paise) in const [
          ('uuid-0', 'Basic', 60000, 4900),
          ('uuid-1', 'Starter', 150000, 11900),
          ('uuid-2', 'Mini', 240000, 18300),
          ('uuid-3', 'Bronze', 360000, 26300),
          ('uuid-4', 'Silver', 450000, 31500),
        ])
          StoreBundle(
            id: id,
            name: name,
            diamonds: diamonds,
            subunitsPerDiamond: 300,
            price: Money(amountMinor: paise, currency: 'INR'),
            bonusPercent: 0,
            vip: false,
          ),
      ],
    );
    await pumpFrame(
      t,
      const StoreScreen(params: {}),
      overrides: [
        storeRepositoryProvider.overrideWithValue(_FakeStore(data: multiCatalog)),
        storePurchasesProvider.overrideWithValue(_FakePurchases()),
        shellRepositoryProvider.overrideWithValue(_ShellRepo()),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('wallet-bundle-uuid-0')));
    await t.pumpAndSettle();
    expect((t.widget<Image>(find.byKey(const ValueKey('package-icon'))).image as AssetImage).assetName, DiamondArt.gem);
    expect(find.byKey(const ValueKey('package-popular-badge')), findsNothing);
    await t.tap(find.byKey(const ValueKey('package-close')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('wallet-bundle-uuid-4')));
    await t.pumpAndSettle();
    expect(
      (t.widget<Image>(find.byKey(const ValueKey('package-icon'))).image as AssetImage).assetName,
      DiamondArt.popularCrystals,
    );
    expect(find.byKey(const ValueKey('package-popular-badge')), findsOneWidget);
    expect(find.text('POPULAR'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
