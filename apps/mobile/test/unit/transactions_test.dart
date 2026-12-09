import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/receipt_exports_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_controller.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_screen.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_sheets.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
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

const _recharge = {
  'id': 'TX-4',
  'kind': 'RECHARGE',
  'created_at': '2026-10-05T07:45:00Z',
  'diamonds': 100,
  'status': 'PENDING',
  'receipt_id': 'RCPT-88102',
};
const _call = {
  'id': 'TX-2',
  'kind': 'CALL',
  'created_at': '2026-10-08T16:11:00Z',
  'diamonds': -480,
  'counterpart_name': 'Priya',
  'call_mode': 'VIDEO',
  'duration_seconds': 760,
};

Transaction _tx(String id) => Transaction.fromJson(Json.of({..._call, 'id': id}));

class _FakeRepo implements TransactionsRepository {
  final pages = <String?, TxPage>{};
  final queries = <(TxQuery, String?)>[];
  AppFailure? failure;
  Completer<void>? gate;
  TransactionDetail? detailAnswer;
  var exports = 0;

  @override
  Future<TxPage> list(TxQuery query, {String? cursor}) async {
    queries.add((query, cursor));
    await gate?.future;
    if (failure != null) throw failure!;
    return pages[cursor] ?? const TxPage(items: [], nextCursor: null);
  }

  @override
  Future<TransactionDetail> detail(String id) async => detailAnswer!;

  @override
  Future<void> exportReceipts() async => exports++;
}

class _NoReceiptRequests implements ReceiptExportsRepository {
  @override
  String? get lastExportId => null;
  @override
  bool get hasPendingRequest => false;
  @override
  Future<ReceiptEmailChallenge> sendCode(String email) => throw StateError('No receipt request expected');
  @override
  Future<ReceiptExport> verifyAndQueue(String challengeId, String code, {DateTime? from, DateTime? to}) =>
      throw StateError('No receipt request expected');
  @override
  Future<ReceiptExport> queuePending() => throw StateError('No receipt request expected');
  @override
  Future<ReceiptExport> status(String exportId) => throw StateError('No receipt request expected');
}

ProviderContainer _container(_FakeRepo repo) {
  final c = ProviderContainer(overrides: [transactionsRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(transactionsControllerProvider(TxTab.all), (_, _) {});
  return c;
}

void main() {
  group('TransactionsRemote', () {
    test('lists with the tab and filter as query, and maps each kind', () async {
      final server = _Server(200, {
        'items': [
          _recharge,
          _call,
          {
            'id': 'TX-3',
            'kind': 'CHAT',
            'created_at': '2026-10-08T12:32:00Z',
            'diamonds': -9,
            'counterpart_name': 'Ananya',
            'message_count': 3,
          },
        ],
        'next_cursor': 'p2',
      });
      final page = await TransactionsRemote(_dio(server)).list(
        const TxQuery(tab: TxTab.purchases, status: TxStatus.pending),
        cursor: 'p1',
      );
      expect(server.last!.path, '/wallet/transactions');
      expect(server.last!.queryParameters, {'tab': 'purchases', 'status': 'PENDING', 'cursor': 'p1'});
      expect(page.nextCursor, 'p2');
      expect(page.items.map((t) => t.kind), [TxKind.recharge, TxKind.call, TxKind.chat]);
      expect(page.items[0].status, TxStatus.pending);
      expect(page.items[1].videoCall, isTrue);
      expect(page.items[1].diamonds, -480);
      expect(page.items[2].messageCount, 3);
    });

    test('the type filter only applies on the All tab', () {
      expect(const TxQuery(type: TxKind.call).toQuery(), {'tab': 'all', 'type': 'call'});
      expect(const TxQuery(tab: TxTab.purchases, type: TxKind.call).toQuery(), {'tab': 'purchases'});
    });

    test('unknown kind, status or call mode, or a missing field, is a ContractFailure', () async {
      for (final item in [
        {..._call, 'kind': 'GIFT'},
        {..._recharge, 'status': 'REFUNDED'},
        {..._call, 'call_mode': 'AUDIO'},
        {..._call}..remove('counterpart_name'),
        {..._recharge}..remove('created_at'),
      ]) {
        final server = _Server(200, {
          'items': [item],
          'next_cursor': null,
        });
        await expectLater(TransactionsRemote(_dio(server)).list(const TxQuery()), throwsA(isA<ContractFailure>()));
      }
    });

    test('detail maps a receipt; a zero bonus means no bonus', () async {
      final server = _Server(200, {
        'transaction': {
          ..._recharge,
          'bundle_diamonds': 100,
          'bonus_diamonds': 0,
          'amount_paid': {'amount_minor': 29900, 'currency': 'INR'},
          'payment_method': 'UPI',
          'order_id': 'ORD-88102',
        },
      });
      final d = await TransactionsRemote(_dio(server)).detail('TX-4');
      expect(server.last!.path, '/wallet/transactions/TX-4');
      expect(d.bonusDiamonds, isNull);
      expect(d.amountPaid!.amountMinor, 29900);
      expect(d.orderId, 'ORD-88102');
      expect(d.invoiceId, isNull);
    });
  });

  group('TransactionsController', () {
    test('loads, pages, and a filter starts over from the first page', () async {
      final repo = _FakeRepo()
        ..pages[null] = TxPage(items: [_tx('A')], nextCursor: 'p2')
        ..pages['p2'] = TxPage(items: [_tx('B')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(transactionsControllerProvider(TxTab.all).notifier);
      await ctrl.loadMore();
      var body = c.read(transactionsControllerProvider(TxTab.all)).body as TxLoaded;
      expect(body.items.map((t) => t.id), ['A', 'B']);
      expect(body.nextCursor, isNull);
      await ctrl.loadMore();
      expect(repo.queries.length, 2);

      await ctrl.setType(TxKind.recharge);
      body = c.read(transactionsControllerProvider(TxTab.all)).body as TxLoaded;
      expect(repo.queries.last.$1.type, TxKind.recharge);
      expect(repo.queries.last.$2, isNull);
      expect(body.items.map((t) => t.id), ['A']);
    });

    test('an answer for an older filter is dropped', () async {
      final repo = _FakeRepo()..pages[null] = TxPage(items: [_tx('A')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(transactionsControllerProvider(TxTab.all).notifier);
      repo.gate = Completer<void>();
      final slow = ctrl.setType(TxKind.call);
      repo.pages[null] = TxPage(items: [_tx('B')], nextCursor: null);
      final fast = ctrl.setType(TxKind.chat);
      repo.gate!.complete();
      await Future.wait([slow, fast]);
      final s = c.read(transactionsControllerProvider(TxTab.all));
      expect(s.query.type, TxKind.chat);
      expect((s.body as TxLoaded).items.single.id, 'B');
    });

    test('a failed first load can be retried; a failed refresh keeps the list', () async {
      final repo = _FakeRepo()..failure = const NetworkFailure();
      final c = _container(repo);
      await pumpEventQueue();
      expect(c.read(transactionsControllerProvider(TxTab.all)).body, isA<TxFailed>());
      repo
        ..failure = null
        ..pages[null] = TxPage(items: [_tx('A')], nextCursor: null);
      final ctrl = c.read(transactionsControllerProvider(TxTab.all).notifier);
      await ctrl.retry();
      expect(c.read(transactionsControllerProvider(TxTab.all)).body, isA<TxLoaded>());
      repo.failure = const NetworkFailure();
      await ctrl.refresh();
      expect((c.read(transactionsControllerProvider(TxTab.all)).body as TxLoaded).items.single.id, 'A');
    });
  });

  testWidgets('tab=purchases opens Purchases; a pending row opens 48 from its sheet', (t) async {
    await loadAppFonts();
    final pending = Transaction.fromJson(Json.of(_recharge));
    final repo = _FakeRepo()
      ..pages[null] = TxPage(items: [pending], nextCursor: null)
      ..detailAnswer = TransactionDetail(
        transaction: pending,
        bundleDiamonds: 100,
        amountPaid: const Money(amountMinor: 29900, currency: 'INR'),
        paymentMethod: 'UPI',
        orderId: 'ORD-88102',
      );
    final router = GoRouter(
      initialLocation: '/screen/30',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => switch (state.pathParameters['id']) {
            '31' => TransactionsScreen(params: state.uri.queryParameters),
            final id => Text('screen $id ${state.uri.queryParameters}'),
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('11111111-1111-4111-8111-111111111111'),
          receiptExportsRepositoryProvider.overrideWithValue(_NoReceiptRequests()),
          remoteConfigProvider.overrideWith(
            (ref) async => const RemoteConfig(
              minSupportedVersion: '1.0.0',
              maintenance: Maintenance(active: false),
              features: {},
              otpLength: 6,
              links: {},
            ),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      ),
    );
    unawaited(router.push('/screen/31?tab=purchases'));
    await t.pumpAndSettle();
    expect(repo.queries.single.$1.tab, TxTab.purchases);

    expect(find.bySemanticsLabel('Email my receipts'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Email my receipts'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(repo.exports, 0);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();

    await t.tap(find.text('Recharge'));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(TransactionSheet), matching: find.text('Payment pending')), findsOneWidget);
    expect(find.text('Download PDF'), findsNothing);
    await t.tap(find.text('Check status'));
    await t.pumpAndSettle();
    expect(find.text('screen 48 {order: ORD-88102, receipt: 1}'), findsOneWidget);
  });
}
