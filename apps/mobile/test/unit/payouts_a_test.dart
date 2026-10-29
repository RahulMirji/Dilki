import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:frndu_mobile/features/payouts/data/payout_models.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  int status;
  Object? body;
  RequestOptions? last;
  Object? lastBody;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    lastBody = options.data;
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

Map<String, Object?> _walletJson() => {
  'available': 12400,
  'lifetime_earned': 86950,
  'pending': 5000,
  'commission_percent': 30,
  'min_withdrawal': 5000,
  'fiat_estimate': {'amount_minor': 8680, 'currency': 'USD'},
  'kyc_status': 'VERIFIED',
  'payout_method': {'type': 'UPI', 'last4': '1234'},
};

HostWallet _wallet({
  int available = 12400,
  WalletKycStatus kyc = WalletKycStatus.verified,
  PayoutMethodSummary? method = const PayoutMethodSummary(type: PayoutMethodType.upi, last4: '1234'),
}) => HostWallet(
  available: available,
  lifetimeEarned: 86950,
  pending: 5000,
  commissionPercent: 30,
  minWithdrawal: 5000,
  fiatEstimate: const FiatAmount(amountMinor: 8680, currency: 'USD'),
  kycStatus: kyc,
  payoutMethod: method,
);

class _FakeWallet implements HostWalletRepository {
  _FakeWallet({this.failure, HostWallet? wallet}) : value = wallet ?? _wallet();

  AppFailure? failure;
  HostWallet value;
  var calls = 0;
  Completer<void>? gate;

  @override
  Future<HostWallet> wallet() async {
    calls++;
    final g = gate;
    if (g != null) await g.future;
    if (failure != null) throw failure!;
    return value;
  }
}

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Priya',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: 12400,
    isApprovedHost: true,
    unreadChats: 0,
  );
}

ProviderContainer _walletContainer(HostWalletRepository repo) {
  final c = ProviderContainer(overrides: [hostWalletRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(hostWalletControllerProvider, (_, _) {});
  return c;
}

/// Pumps [home] at phone size in a router whose other screens are text stubs.
Future<GoRouter> _pumpApp(
  WidgetTester t, {
  required String initial,
  required Widget Function(String id, Map<String, String> params) builder,
  required List<Override> overrides,
  Stream<bool>? online,
}) async {
  await loadAppFonts();
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) => builder(state.pathParameters['id']!, state.uri.queryParameters),
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...overrides,
        shellRepositoryProvider.overrideWithValue(_ShellRepo()),
        onlineProvider.overrideWith((ref) => online ?? Stream.value(true)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
  return router;
}

void main() {
  group('HostWalletRemote', () {
    test('maps every field from GET /host/wallet', () async {
      final server = _Server(200, _walletJson());
      final w = await HostWalletRemote(_dio(server)).wallet();
      expect(server.last!.path, '/host/wallet');
      expect(server.last!.method, 'GET');
      expect(
        [w.available, w.lifetimeEarned, w.pending, w.commissionPercent, w.minWithdrawal],
        [12400, 86950, 5000, 30, 5000],
      );
      expect(w.fiatEstimate!.amountMinor, 8680);
      expect(w.fiatEstimate!.currency, 'USD');
      expect(w.kycStatus, WalletKycStatus.verified);
      expect(w.payoutMethod!.type, PayoutMethodType.upi);
      expect(w.payoutMethod!.last4, '1234');
    });

    test('a null payout method and an absent estimate are allowed', () async {
      final body = _walletJson()
        ..['payout_method'] = null
        ..remove('fiat_estimate');
      final w = await HostWalletRemote(_dio(_Server(200, body))).wallet();
      expect(w.payoutMethod, isNull);
      expect(w.fiatEstimate, isNull);
    });

    test('missing or invalid required fields are a ContractFailure', () async {
      final bodies = <Map<String, Object?>>[
        _walletJson()..remove('available'),
        _walletJson()..remove('kyc_status'),
        _walletJson()..['kyc_status'] = 'MAYBE',
        _walletJson()..['available'] = -1,
        _walletJson()..['commission_percent'] = 130,
        _walletJson()..['min_withdrawal'] = 0,
        _walletJson()..['payout_method'] = {'type': 'CASH', 'last4': '1234'},
        _walletJson()..['payout_method'] = {'type': 'UPI', 'last4': '123456'},
        _walletJson()..['fiat_estimate'] = {'amount_minor': 1, 'currency': 'usd'},
        _walletJson()..remove('payout_method'),
      ];
      for (final body in bodies) {
        await expectLater(HostWalletRemote(_dio(_Server(200, body))).wallet(), throwsA(isA<ContractFailure>()));
      }
    });

    test('a server error becomes an ApiFailure', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'x'},
      });
      await expectLater(HostWalletRemote(_dio(server)).wallet(), throwsA(isA<ApiFailure>()));
    });
  });

  group('walletActionOf', () {
    test('no method first, then KYC, then the minimum', () {
      expect(walletActionOf(_wallet(method: null, kyc: WalletKycStatus.actionNeeded)), WalletAction.addMethod);
      expect(walletActionOf(_wallet(kyc: WalletKycStatus.pending, available: 100)), WalletAction.kycLocked);
      expect(walletActionOf(_wallet(available: 4999)), WalletAction.belowMinimum);
      expect(walletActionOf(_wallet(available: 5000)), WalletAction.cashOut);
    });
  });

  group('HostWalletController', () {
    test('loads, a failed load can be retried', () async {
      final repo = _FakeWallet(failure: const NetworkFailure());
      final c = _walletContainer(repo);
      await pumpEventQueue();
      expect(c.read(hostWalletControllerProvider), isA<HostWalletFailed>());
      repo.failure = null;
      await c.read(hostWalletControllerProvider.notifier).load();
      expect(c.read(hostWalletControllerProvider), isA<HostWalletLoaded>());
      expect(repo.calls, 2);
    });

    test('a refresh keeps the figures when it fails, and shows the new ones when it works', () async {
      final repo = _FakeWallet();
      final c = _walletContainer(repo);
      await pumpEventQueue();
      repo.failure = const NetworkFailure();
      await c.read(hostWalletControllerProvider.notifier).refresh();
      expect((c.read(hostWalletControllerProvider) as HostWalletLoaded).wallet.available, 12400);
      repo
        ..failure = null
        ..value = _wallet(available: 2400);
      await c.read(hostWalletControllerProvider.notifier).refresh();
      expect((c.read(hostWalletControllerProvider) as HostWalletLoaded).wallet.available, 2400);
    });

    test('two loads at once read once', () async {
      final repo = _FakeWallet()..gate = Completer<void>();
      final c = _walletContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(hostWalletControllerProvider.notifier);
      final a = ctrl.load();
      final b = ctrl.load();
      repo.gate!.complete();
      await Future.wait([a, b]);
      expect(repo.calls, 1);
    });
  });

  group('32 screen', () {
    Future<GoRouter> pump(WidgetTester t, _FakeWallet repo, {Stream<bool>? online}) => _pumpApp(
      t,
      initial: '/screen/32',
      online: online,
      overrides: [hostWalletRepositoryProvider.overrideWithValue(repo)],
      builder: (id, params) => id == '32' ? const HostWalletScreen() : Scaffold(body: Text('screen $id')),
    );

    testWidgets('Cash Out opens 34; the menu rows open 35, 33 and 51; back reloads', (t) async {
      final repo = _FakeWallet();
      final router = await pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text('12,400'), findsOneWidget);
      expect(find.text('≈ \$86.80 estimated'), findsOneWidget);
      expect(find.text('UPI ••• 1234'), findsOneWidget);

      for (final (label, id) in [
        ('Request Cash Out', '34'),
        ('Withdrawal history', '35'),
        ('Payout method, UPI ••• 1234', '33'),
        ('KYC status, Verified', '51'),
      ]) {
        final before = repo.calls;
        await t.tap(find.bySemanticsLabel(label));
        await t.pumpAndSettle();
        expect(find.text('screen $id'), findsOneWidget, reason: label);
        router.pop();
        await t.pumpAndSettle();
        expect(repo.calls, before + 1, reason: 'back from $id reads the wallet again');
      }
    });

    testWidgets('locked: KYC pending disables Cash Out with the note', (t) async {
      await pump(t, _FakeWallet(wallet: _wallet(kyc: WalletKycStatus.pending)));
      await t.pumpAndSettle();
      expect(find.text('Complete KYC to withdraw.'), findsOneWidget);
      await t.tap(find.text('Request Cash Out'));
      await t.pumpAndSettle();
      expect(find.text('screen 34'), findsNothing);
    });

    testWidgets('below the minimum shows the server minimum', (t) async {
      await pump(t, _FakeWallet(wallet: _wallet(available: 3200)));
      await t.pumpAndSettle();
      expect(find.text('Minimum withdrawal is 5,000 diamonds.'), findsOneWidget);
    });

    testWidgets('no payout method: the button opens 33', (t) async {
      await pump(t, _FakeWallet(wallet: _wallet(method: null, kyc: WalletKycStatus.actionNeeded)));
      await t.pumpAndSettle();
      await t.tap(find.text('Add payout method'));
      await t.pumpAndSettle();
      expect(find.text('screen 33'), findsOneWidget);
    });

    testWidgets('the commission row opens the sheet with the server commission', (t) async {
      await pump(t, _FakeWallet());
      await t.pumpAndSettle();
      await t.tap(find.text('Commission'));
      await t.pumpAndSettle();
      expect(find.text('How earnings work'), findsOneWidget);
      expect(find.text('−300'), findsOneWidget);
      expect(find.text('700'), findsOneWidget);
    });

    testWidgets('a failed load shows the error with Try again, which loads again', (t) async {
      final repo = _FakeWallet(failure: const NetworkFailure());
      await pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text("We couldn't load your earnings."), findsOneWidget);
      repo.failure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('12,400'), findsOneWidget);
    });

    testWidgets('offline: banner, Cash Out disabled; back online after a failure reloads', (t) async {
      final online = StreamController<bool>();
      addTearDown(online.close);
      final repo = _FakeWallet(failure: const NetworkFailure());
      await pump(t, repo, online: online.stream);
      online.add(false);
      await t.pumpAndSettle();
      expect(find.text("You're offline. Check your connection and try again."), findsOneWidget);
      repo.failure = null;
      online.add(true);
      await t.pumpAndSettle();
      expect(find.text('12,400'), findsOneWidget);
      online.add(false);
      await t.pumpAndSettle();
      await t.tap(find.text('Request Cash Out'));
      await t.pumpAndSettle();
      expect(find.text('screen 34'), findsNothing);
    });
  });
}
