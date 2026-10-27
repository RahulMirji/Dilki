import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/features/wallet/store/store_controller.dart';
import 'package:frndu_mobile/features/wallet/store/store_screen.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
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
  _FakeStore({this.failure});

  AppFailure? failure;
  var calls = 0;

  @override
  Future<StoreCatalog> catalog({bool inCall = false}) async {
    calls++;
    if (failure != null) throw failure!;
    return _catalog;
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

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Priya',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 1250,
    availableEarnings: 0,
    isApprovedHost: false,
    unreadChats: 0,
  );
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

  testWidgets('pushed store: back pops; a completed purchase opens 48 with the order', (t) async {
    await loadAppFonts();
    final purchases = _FakePurchases();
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
          shellRepositoryProvider.overrideWithValue(_ShellRepo()),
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
    expect(find.text('Recharge'), findsOneWidget);
    expect(find.text('1,250'), findsOneWidget);

    await t.tap(find.bySemanticsLabel(RegExp('100 diamonds')));
    await t.pump();
    purchases.completer.complete('ORD-9');
    await t.pumpAndSettle();
    expect(find.text('screen 48 {order: ORD-9}'), findsOneWidget);
  });
}
