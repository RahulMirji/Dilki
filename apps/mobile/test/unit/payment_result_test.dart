import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/config_repository.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_controller.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class FakePaymentRepo extends Mock implements PaymentOrderRepository {}

class FakeConfigRepo extends Mock implements ConfigRepository {}

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server server) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = server;

void main() {
  group('PaymentOrderRepository', () {
    test('maps valid JSON response for success', () async {
      final json = {
        'order': {'id': 'ORD-88415', 'status': 'SUCCEEDED', 'diamonds': 550, 'bonus_diamonds': 50, 'new_balance': 1800},
      };
      final server = _Server(200, json);
      final repo = PaymentOrderRemote(_dio(server));
      final order = await repo.getOrder('ORD-88415');

      expect(server.last?.path, '/wallet/orders/ORD-88415');
      expect(order.id, 'ORD-88415');
      expect(order.status, PaymentOrderStatus.succeeded);
      expect(order.diamonds, 550);
      expect(order.bonusDiamonds, 50);
      expect(order.newBalance, 1800);
      expect(order.failureReason, isNull);
    });

    test('closed checkout maps to failure and older responses stay compatible', () async {
      final server = _Server(200, {
        'order': {
          'id': 'closed',
          'status': 'FAILED',
          'diamonds': 6200,
          'failure_reason': 'TIMEOUT',
          'checkout_incomplete': true,
        },
      });
      final order = await PaymentOrderRemote(_dio(server)).getOrder('closed');
      expect(order.status, PaymentOrderStatus.failed);
      expect(order.checkoutIncomplete, isTrue);
      expect(order.failureReason, PaymentFailureReason.timeout);
      final legacy = await PaymentOrderRemote(
        _dio(
          _Server(200, {
            'order': {'id': 'old', 'status': 'FAILED', 'diamonds': 6200, 'failure_reason': 'TIMEOUT'},
          }),
        ),
      ).getOrder('old');
      expect(legacy.checkoutIncomplete, isFalse);
    });

    test('missing required field -> ContractFailure', () async {
      final json = {
        'order': {
          'id': 'ORD-88415',
          'status': 'SUCCEEDED',
          // diamonds missing
          'new_balance': 1800,
        },
      };
      final server = _Server(200, json);
      final repo = PaymentOrderRemote(_dio(server));
      await expectLater(repo.getOrder('ORD-88415'), throwsA(isA<ContractFailure>()));
    });

    test('unknown status -> ContractFailure', () async {
      final json = {
        'order': {'id': 'ORD-88415', 'status': 'UNKNOWN_STATUS', 'diamonds': 500},
      };
      final server = _Server(200, json);
      final repo = PaymentOrderRemote(_dio(server));
      await expectLater(repo.getOrder('ORD-88415'), throwsA(isA<ContractFailure>()));
    });

    test('failed order maps failure reason', () async {
      final json = {
        'order': {'id': 'ORD-88415', 'status': 'FAILED', 'diamonds': 500, 'failure_reason': 'DECLINED'},
      };
      final server = _Server(200, json);
      final repo = PaymentOrderRemote(_dio(server));
      final order = await repo.getOrder('ORD-88415');
      expect(order.status, PaymentOrderStatus.failed);
      expect(order.failureReason, PaymentFailureReason.declined);
    });
  });

  group('PaymentResultController', () {
    late FakePaymentRepo repo;

    setUp(() {
      repo = FakePaymentRepo();
    });

    test('loads order and updates state', () async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.succeeded,
        diamonds: 550,
        newBalance: 1800,
      );
      when(() => repo.getOrder('ORD-88415')).thenAnswer((_) async => order);

      final container = ProviderContainer(overrides: [paymentOrderRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);

      container.listen(paymentResultControllerProvider('ORD-88415'), (_, _) {});
      await pumpEventQueue();

      final state = container.read(paymentResultControllerProvider('ORD-88415'));
      expect(state, isA<PaymentResultLoaded>());
      expect((state as PaymentResultLoaded).order.id, 'ORD-88415');
    });

    test('manual checkStatus toggles isChecking', () async {
      const pendingOrder = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.pending, diamonds: 550);
      when(() => repo.getOrder('ORD-88415')).thenAnswer((_) async => pendingOrder);

      final container = ProviderContainer(overrides: [paymentOrderRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);

      // Listen to keep provider alive
      container.listen(paymentResultControllerProvider('ORD-88415'), (_, _) {});
      await pumpEventQueue();

      final ctrl = container.read(paymentResultControllerProvider('ORD-88415').notifier);
      await ctrl.checkStatus();
      final state = container.read(paymentResultControllerProvider('ORD-88415'));
      expect(state, isA<PaymentResultLoaded>());
      expect((state as PaymentResultLoaded).isChecking, isFalse);
    });

    test('a failed load shows the error, and retry loads again', () async {
      const order = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.failed, diamonds: 550);
      var calls = 0;
      when(() => repo.getOrder('ORD-88415')).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const ContractFailure('boom');
        return order;
      });

      final container = ProviderContainer(overrides: [paymentOrderRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      container.listen(paymentResultControllerProvider('ORD-88415'), (_, _) {});
      await pumpEventQueue();
      expect(container.read(paymentResultControllerProvider('ORD-88415')), isA<PaymentResultError>());

      await container.read(paymentResultControllerProvider('ORD-88415').notifier).retry();
      expect(container.read(paymentResultControllerProvider('ORD-88415')), isA<PaymentResultLoaded>());
      expect(calls, 2);
    });
  });

  group('PaymentResultScreen Widget', () {
    late FakePaymentRepo repo;
    late FakeConfigRepo configRepo;

    setUp(() {
      repo = FakePaymentRepo();
      configRepo = FakeConfigRepo();
      when(() => configRepo.getConfig()).thenAnswer(
        (_) async => const RemoteConfig(
          maintenance: Maintenance(active: false),
          minSupportedVersion: '1.0.0',
          features: {},
          otpLength: 6,
          links: {'support': 'https://support.test'},
        ),
      );
    });

    testWidgets('renders loaded order with continue button', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.succeeded,
        diamonds: 550,
        bonusDiamonds: 50,
        newBalance: 1800,
      );
      when(() => repo.getOrder('ORD-88415')).thenAnswer((_) async => order);

      final container = ProviderContainer(
        overrides: [
          paymentOrderRepositoryProvider.overrideWithValue(repo),
          configRepositoryProvider.overrideWithValue(configRepo),
        ],
      );
      addTearDown(container.dispose);

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: PaymentResultScreen(params: {'order': 'ORD-88415'}),
          ),
        ),
      );

      await t.pumpAndSettle();
      expect(find.text('Payment successful'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
    for (final directLink in [false, true]) {
      testWidgets(
        'cancelled payment shows failure; ${directLink ? 'direct-link retry opens wallet' : 'Android back returns to wallet'}',
        (t) async {
          when(() => repo.getOrder('closed')).thenAnswer(
            (_) async => const PaymentOrder(
              id: 'closed',
              status: PaymentOrderStatus.failed,
              diamonds: 6200,
              failureReason: PaymentFailureReason.timeout,
              checkoutIncomplete: true,
            ),
          );
          final container = ProviderContainer(
            overrides: [
              paymentOrderRepositoryProvider.overrideWithValue(repo),
              configRepositoryProvider.overrideWithValue(configRepo),
            ],
          );
          addTearDown(container.dispose);
          final router = GoRouter(
            initialLocation: directLink ? '/result' : '/screen/30',
            routes: [
              GoRoute(
                path: '/screen/30',
                builder: (_, _) => const Scaffold(body: Text('Wallet destination')),
              ),
              GoRoute(
                path: '/result',
                builder: (_, _) => const PaymentResultScreen(params: {'order': 'closed'}),
              ),
            ],
          );
          addTearDown(router.dispose);
          await t.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(
                locale: const Locale('en'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                routerConfig: router,
              ),
            ),
          );
          await t.pumpAndSettle();
          if (!directLink) {
            unawaited(router.push<void>('/result'));
            await t.pumpAndSettle();
          }
          expect(find.text('Payment not\ncompleted'), findsOneWidget);
          expect(find.text('Payment processing...'), findsNothing);
          expect(find.text('Payment recovery'), findsOneWidget);
          expect(find.text('Check status'), findsNothing);
          if (directLink) {
            await t.ensureVisible(find.text('Try again'));
            await t.pumpAndSettle();
            await t.tap(find.text('Try again'));
          } else {
            await t.binding.handlePopRoute();
          }
          await t.pumpAndSettle();
          expect(find.text('Wallet destination'), findsOneWidget);
          expect(t.takeException(), isNull);
        },
      );
    }

    testWidgets('celebrates a newly confirmed credit once, never a pending order', (t) async {
      var paid = false;
      when(() => repo.getOrder('ORD-CREDIT')).thenAnswer(
        (_) async => PaymentOrder(
          id: 'ORD-CREDIT',
          status: paid ? PaymentOrderStatus.succeeded : PaymentOrderStatus.pending,
          diamonds: 14900,
          newBalance: 21100,
          subunitsPerDiamond: 300,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          paymentOrderRepositoryProvider.overrideWithValue(repo),
          configRepositoryProvider.overrideWithValue(configRepo),
          chatAccountProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            builder: (context, child) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
            home: const PaymentResultScreen(params: {'order': 'ORD-CREDIT', 'celebrate': '1'}),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Congratulations!'), findsNothing);
      expect(find.text('ORD-CREDIT'), findsNothing);
      paid = true;
      await container.read(paymentResultControllerProvider('ORD-CREDIT').notifier).checkStatus();
      await t.pumpAndSettle();
      expect(find.text('Congratulations!'), findsOneWidget);
      await t.tap(find.text('Let’s go'));
      await t.pumpAndSettle();
      await container.read(paymentResultControllerProvider('ORD-CREDIT').notifier).checkStatus();
      await t.pumpAndSettle();
      expect(find.text('Congratulations!'), findsNothing);
      expect(find.text('ORD-CREDIT'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    for (final mode in ['ordinary', 'celebrate', 'receipt']) {
      final celebrate = mode == 'celebrate';
      final receipt = mode == 'receipt';
      testWidgets('successful result timing: $mode', (t) async {
        when(() => repo.getOrder('paid')).thenAnswer(
          (_) async => const PaymentOrder(
            id: 'paid',
            status: PaymentOrderStatus.succeeded,
            diamonds: 14900,
            newBalance: 19855,
            subunitsPerDiamond: 300,
          ),
        );
        final container = ProviderContainer(
          overrides: [
            paymentOrderRepositoryProvider.overrideWithValue(repo),
            configRepositoryProvider.overrideWithValue(configRepo),
            chatAccountProvider.overrideWithValue(null),
          ],
        );
        addTearDown(container.dispose);
        final router = GoRouter(
          initialLocation: '/screen/30',
          routes: [
            GoRoute(
              path: '/screen/30',
              builder: (_, _) => const Scaffold(body: Text('Wallet destination')),
            ),
            GoRoute(
              path: '/result',
              pageBuilder: (_, _) => NoTransitionPage(
                child: PaymentResultScreen(params: {'order': 'paid', if (celebrate) 'celebrate': '1', if (receipt) 'receipt': '1'}),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              routerConfig: router,
              builder: (context, child) =>
                  MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
            ),
          ),
        );
        await t.pumpAndSettle();
        unawaited(router.push<void>('/result'));
        await t.pump();
        await t.pump();
        await t.pump();
        if (celebrate) {
          expect(find.text('Congratulations!'), findsOneWidget);
          await t.pump(const Duration(seconds: 1));
          expect(find.text('Congratulations!'), findsOneWidget);
          await t.tap(find.text('Let’s go'));
          await t.pump();
          await t.pump();
        }
        expect(find.text('Payment successful'), findsOneWidget);
        if (receipt) {
          await t.pump(const Duration(seconds: 2));
          expect(find.text('Payment successful'), findsOneWidget);
          expect(find.text('View receipt'), findsOneWidget);
          return;
        }
        await t.pump(const Duration(milliseconds: 499));
        expect(find.text('Payment successful'), findsOneWidget);
        await t.pump(const Duration(milliseconds: 1));
        await t.pumpAndSettle();
        expect(find.text('Wallet destination'), findsOneWidget);
        expect(find.text('Payment successful'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  });
}
