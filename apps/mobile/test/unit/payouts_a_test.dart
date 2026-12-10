import 'dart:async';
import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_screen.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_controller.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_screen.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_view.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_screen.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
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

const _accountId = '11111111-1111-4111-8111-111111111111';
const _requestKey = '22222222-2222-4222-8222-222222222222';
PayoutMethodRemote _payoutRemote(Dio dio) => PayoutMethodRemote(dio, accountId: _accountId);
KycRemote _kycRemote(Dio dio) => KycRemote(dio, accountId: _accountId);
HostWalletRemote _hostRemote(Dio dio) => HostWalletRemote(dio, accountId: _accountId);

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
  fiatEstimate: const Money(amountMinor: 8680, currency: 'USD'),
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

class _FakeMethod implements PayoutMethodRepository {
  _FakeMethod({this.info = const PayoutMethodInfo(method: null, cooldown: null)});

  PayoutMethodInfo info;
  AppFailure? loadFailure;
  AppFailure? saveFailure;
  final saved = <PayoutMethodDraft>[];
  var loads = 0;
  Completer<void>? gate;

  @override
  Future<PayoutMethodInfo> current() async {
    loads++;
    if (loadFailure != null) throw loadFailure!;
    return info;
  }

  @override
  Future<PayoutMethodSummary> save(PayoutMethodDraft draft) async {
    saved.add(draft);
    final g = gate;
    if (g != null) await g.future;
    if (saveFailure != null) throw saveFailure!;
    return PayoutMethodSummary(type: draft is BankDraft ? PayoutMethodType.bank : PayoutMethodType.upi, last4: '4521');
  }
}

const _upiValues = {PayoutField.name: 'Priya Sharma', PayoutField.upi: 'priya@okhdfc', PayoutField.pan: 'ABCDE1234F'};

ProviderContainer _setupContainer(PayoutMethodRepository repo) {
  final c = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWithValue(_accountId),
      payoutMethodRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(c.dispose);
  c.listen(payoutSetupControllerProvider, (_, _) {});
  return c;
}

Map<String, Object?> _kycJson({String status = 'IN_REVIEW', String? reason}) => {
  'status': status,
  'reason': reason,
  'revision': status == 'NOT_STARTED' ? 0 : 1,
  'next_action': switch (status) {
    'IN_REVIEW' || 'MANUAL_REVIEW' => 'WAIT',
    'VERIFIED' => 'WITHDRAW',
    'DRAFT' => 'DOCUMENT',
    _ => 'PAYOUT_METHOD',
  },
  'steps': {'identity': 'DONE', 'payout': 'DONE', 'review': 'CURRENT'},
  'details': {
    'pan_masked': 'XXXXX1234X',
    'name': 'Priya Sharma',
    'payout_method': {'type': 'UPI', 'last4': '1234'},
  },
  'timeline': [
    {'kind': 'SUBMITTED', 'state': 'DONE', 'at': '2026-10-08T10:40:00Z'},
    {'kind': 'IN_REVIEW', 'state': 'CURRENT', 'at': null},
  ],
};

KycInfo _kycInfo(
  KycStatus status, {
  KycReason? reason,
  KycNextAction nextAction = KycNextAction.payoutMethod,
  int revision = 1,
}) => KycInfo(
  nextAction: nextAction,
  revision: status == KycStatus.notStarted ? 0 : revision,
  status: status,
  reason: reason,
  identity: KycStepState.done,
  payout: KycStepState.done,
  review: KycStepState.current,
  panMasked: 'XXXXX1234X',
  name: 'Priya Sharma',
  payoutMethod: null,
  timeline: const [],
);

class _FakeKyc implements KycRepository {
  _FakeKyc(this.info);

  KycInfo info;
  AppFailure? loadFailure;
  AppFailure? actFailure;
  final acts = <KycAction>[];
  var loads = 0;

  @override
  Future<KycInfo> status() async {
    loads++;
    if (loadFailure != null) throw loadFailure!;
    return info;
  }

  @override
  Future<void> act(KycAction action) async {
    acts.add(action);
    if (actFailure != null) throw actFailure!;
    info = switch (action) {
      KycAction.start => _kycInfo(KycStatus.draft),
      KycAction.resubmit => _kycInfo(
        KycStatus.draft,
        revision: info.revision + 1,
        nextAction: info.reason == KycReason.documentUnclear ? KycNextAction.document : KycNextAction.payoutMethod,
      ),
      KycAction.submit => _kycInfo(KycStatus.inReview, revision: info.revision, nextAction: KycNextAction.wait),
    };
  }
}

class _FakeDocuments implements KycDocuments {
  var calls = 0;
  KycDocumentOutcome outcome = KycDocumentOutcome.sent;
  Exception? error;

  @override
  Future<KycDocumentOutcome> captureAndUpload() async {
    calls++;
    if (error != null) throw error!;
    return outcome;
  }
}

/// The camera plugin answering with an error (permission denied).
class _ThrowingPicker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async =>
      throw PlatformException(code: 'camera_access_denied');
}

class _DocPhoto implements PhotoPicker {
  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async =>
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
}

/// An upload that fails with [failure]: by default, the scan still running after the last poll.
class _StuckUploader extends Uploader {
  _StuckUploader([this.failure = const UploadStillProcessing()]) : super(UploadsApi(Dio(), Dio()));

  final AppFailure failure;
  var calls = 0;

  @override
  Future<UploadStatus> upload({
    required UploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    ValueChanged<double>? onProgress,
  }) async {
    calls++;
    throw failure;
  }
}

ProviderContainer _kycContainer(KycRepository repo, {KycDocuments? documents}) {
  final c = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWithValue(_accountId),
      kycRepositoryProvider.overrideWithValue(repo),
      kycDocumentsProvider.overrideWithValue(documents ?? _FakeDocuments()),
    ],
  );
  addTearDown(c.dispose);
  c.listen(kycControllerProvider, (_, _) {});
  return c;
}

ProviderContainer _walletContainer(HostWalletRepository repo) {
  final c = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWithValue(_accountId),
      hostWalletRepositoryProvider.overrideWithValue(repo),
    ],
  );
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
        chatAccountProvider.overrideWithValue(_accountId),
        kycDocumentsProvider.overrideWithValue(_FakeDocuments()),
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
      final w = await _hostRemote(_dio(server)).wallet();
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
      final w = await _hostRemote(_dio(_Server(200, body))).wallet();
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
        _walletJson()..['payout_method'] = {'type': 'UPI', 'last4': 'x' * 81},
        _walletJson()..['fiat_estimate'] = {'amount_minor': 1, 'currency': 'usd'},
        _walletJson()..remove('payout_method'),
      ];
      for (final body in bodies) {
        await expectLater(_hostRemote(_dio(_Server(200, body))).wallet(), throwsA(isA<ContractFailure>()));
      }
    });

    test('a server error becomes an ApiFailure', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'x'},
      });
      await expectLater(_hostRemote(_dio(server)).wallet(), throwsA(isA<ApiFailure>()));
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

    testWidgets('a method saved on 33 opens 51 next; back from 51 reads the wallet again', (t) async {
      final repo = _FakeWallet();
      final router = await pump(t, repo);
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel('Payout method, UPI ••• 1234'));
      await t.pumpAndSettle();
      expect(find.text('screen 33'), findsOneWidget);
      final before = repo.calls;
      router.pop(true);
      await t.pumpAndSettle();
      expect(find.text('screen 51'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(repo.calls, before + 1);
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

  group('PayoutMethodRemote', () {
    test('GET maps the method and the cooldown', () async {
      final server = _Server(200, {
        'method': {'type': 'UPI', 'last4': 'p***@okhdfc', 'id': _requestKey, 'version': 2},
        'supported_types': ['BANK', 'UPI'],
        'cooldown': {'changed_at': '2026-10-08T10:00:00Z', 'withdraw_after': '2026-10-15T10:00:00Z'},
      });
      final info = await _payoutRemote(_dio(server)).current();
      expect(server.last!.path, '/host/payout-method');
      expect(info.method!.last4, 'p***@okhdfc');
      expect(info.method!.id, _requestKey);
      expect(info.method!.version, 2);
      expect(info.supportedTypes, {PayoutMethodType.bank, PayoutMethodType.upi});
      expect(server.last!.extra['expectedAccountId'], _accountId);
      expect(info.cooldown!.withdrawAfter, DateTime.utc(2026, 10, 15, 10));
    });

    test('null method and cooldown are allowed; missing keys or bad dates are a ContractFailure', () async {
      final none = await _payoutRemote(
        _dio(
          _Server(200, {
            'method': null,
            'cooldown': null,
            'supported_types': ['BANK'],
          }),
        ),
      ).current();
      expect(none.method, isNull);
      expect(none.cooldown, isNull);
      for (final supported in [
        null,
        ['PAYPAL'],
        'BANK',
      ]) {
        final data = <String, Object?>{'method': null, 'cooldown': null, 'supported_types': supported};
        if (supported == null) {
          data.remove('supported_types');
        }
        await expectLater(_payoutRemote(_dio(_Server(200, data))).current(), throwsA(isA<ContractFailure>()));
      }
      for (final body in <Map<String, Object?>>[
        {'method': null},
        {'cooldown': null},
        {
          'method': null,
          'cooldown': {'changed_at': 'yesterday', 'withdraw_after': '2026-10-15T10:00:00Z'},
        },
        {
          'method': null,
          'cooldown': {'changed_at': '2026-10-08T10:00:00Z'},
        },
      ]) {
        body['supported_types'] = ['BANK'];
        await expectLater(_payoutRemote(_dio(_Server(200, body))).current(), throwsA(isA<ContractFailure>()));
      }
    });

    test('intent POST sends the UPI and bank bodies the contract states', () async {
      final server = _Server(200, {
        'method': {'type': 'UPI', 'last4': 'riya'},
        'intent_id': '33333333-3333-4333-8333-333333333333',
      });
      final intent = await _payoutRemote(_dio(server)).prepare(
        const UpiDraft(holderName: 'Priya Sharma', pan: 'ABCDE1234F', upiId: 'priya@okhdfc'),
        requestKey: _requestKey,
        expectedVersion: 0,
      );
      expect(server.last!.method, 'POST');
      expect(server.lastBody, {
        'type': 'UPI',
        'holder_name': 'Priya Sharma',
        'pan': 'ABCDE1234F',
        'upi_id': 'priya@okhdfc',
        'request_key': _requestKey,
        'expected_version': 0,
      });
      expect(intent, '33333333-3333-4333-8333-333333333333');
      await _payoutRemote(_dio(server)).prepare(
        const BankDraft(
          holderName: 'Priya Sharma',
          pan: 'ABCDE1234F',
          accountNumber: '50100234564521',
          ifsc: 'HDFC0001234',
        ),
        requestKey: _requestKey,
        expectedVersion: 1,
      );
      expect(server.lastBody, {
        'type': 'BANK',
        'holder_name': 'Priya Sharma',
        'pan': 'ABCDE1234F',
        'account_number': '50100234564521',
        'ifsc': 'HDFC0001234',
        'request_key': _requestKey,
        'expected_version': 1,
      });
    });

    test('a 422 keeps its code for the field mapping', () async {
      final server = _Server(422, {
        'error': {'code': 'PAYOUT_PAN_INVALID', 'message': 'x'},
      });
      await expectLater(
        _payoutRemote(_dio(server)).prepare(
          const UpiDraft(holderName: 'Priya Sharma', pan: 'ABCDE1234F', upiId: 'priya@okhdfc'),
          requestKey: _requestKey,
          expectedVersion: 0,
        ),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'PAYOUT_PAN_INVALID')),
      );
      expect(payoutFieldOfCode('PAYOUT_IFSC_INVALID'), PayoutField.ifsc);
      expect(payoutFieldOfCode('SERVER_ERROR'), isNull);
    });
  });

  group('payout field rules', () {
    test('each field follows the contract', () {
      expect(payoutFieldValid(PayoutField.pan, 'ABCDE1234F'), isTrue);
      expect(payoutFieldValid(PayoutField.pan, 'ABCD1234'), isFalse);
      expect(payoutFieldValid(PayoutField.ifsc, 'HDFC0001234'), isTrue);
      expect(payoutFieldValid(PayoutField.ifsc, 'HDFC1001234'), isFalse);
      expect(payoutFieldValid(PayoutField.upi, 'priya@okhdfc'), isTrue);
      expect(payoutFieldValid(PayoutField.upi, 'priya'), isFalse);
      expect(payoutFieldValid(PayoutField.account, '123456789'), isTrue);
      expect(payoutFieldValid(PayoutField.account, '12345678'), isFalse);
      expect(payoutFieldValid(PayoutField.account, '1' * 19), isFalse);
      expect(payoutFieldValid(PayoutField.name, ' P '), isFalse);
      expect(payoutFieldValid(PayoutField.name, '  Priya  '), isTrue);
    });

    test('a draft needs every field of its method, trimmed', () {
      expect(payoutDraftOf(PayoutMethodType.upi, const {}), isNull);
      expect(payoutDraftOf(PayoutMethodType.paypal, _upiValues), isNull);
      final d = payoutDraftOf(PayoutMethodType.upi, {..._upiValues, PayoutField.name: ' Priya Sharma '});
      expect((d! as UpiDraft).holderName, 'Priya Sharma');
      expect(payoutDraftOf(PayoutMethodType.bank, _upiValues), isNull);
    });

    test('the account number is masked to its last four', () {
      expect(maskAccountNumber('50100234564521'), '•••• •••• 4521');
      expect(maskAccountNumber('1234'), isNull);
      expect(maskAccountNumber(''), isNull);
    });
  });

  group('PayoutSetupController', () {
    test('the saved method starts selected; PayPal has no form', () async {
      final c = _setupContainer(
        _FakeMethod(
          info: const PayoutMethodInfo(
            method: PayoutMethodSummary(type: PayoutMethodType.bank, last4: '4521'),
            cooldown: null,
          ),
        ),
      );
      await pumpEventQueue();
      expect(c.read(payoutSetupControllerProvider).selected, PayoutMethodType.bank);
      final ctrl = c.read(payoutSetupControllerProvider.notifier)..select(PayoutMethodType.paypal);
      expect(ctrl.openForm(), isFalse);
      ctrl.select(PayoutMethodType.upi);
      expect(ctrl.openForm(), isTrue);
      expect(c.read(payoutSetupControllerProvider).form, isTrue);
    });

    test('a server field error marks the field until it is edited', () async {
      final repo = _FakeMethod()..saveFailure = const ApiFailure(status: 422, code: 'PAYOUT_PAN_INVALID');
      final c = _setupContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(payoutSetupControllerProvider.notifier)
        ..select(PayoutMethodType.upi)
        ..openForm();
      final r = await ctrl.submit(_upiValues);
      expect(r, isA<PayoutFieldRejected>().having((x) => x.field, 'field', PayoutField.pan));
      expect(c.read(payoutSetupControllerProvider).serverErrors, {PayoutField.pan});
      ctrl.edited(PayoutField.pan);
      expect(c.read(payoutSetupControllerProvider).serverErrors, isEmpty);
    });

    test('the cooldown error goes back to the list and reads the cooldown', () async {
      final repo = _FakeMethod()..saveFailure = const ApiFailure(status: 409, code: 'PAYOUT_EDIT_COOLDOWN');
      final c = _setupContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(payoutSetupControllerProvider.notifier)
        ..select(PayoutMethodType.upi)
        ..openForm();
      expect(await ctrl.submit(_upiValues), isA<PayoutCooldownActive>());
      await pumpEventQueue();
      expect(c.read(payoutSetupControllerProvider).form, isFalse);
      expect(repo.loads, 2);
    });

    test('an invalid form or a second tap sends nothing', () async {
      final repo = _FakeMethod()..gate = Completer<void>();
      final c = _setupContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(payoutSetupControllerProvider.notifier)
        ..select(PayoutMethodType.upi)
        ..openForm();
      expect(await ctrl.submit({..._upiValues, PayoutField.pan: 'ABCD1234'}), isA<PayoutNotSent>());
      final first = ctrl.submit(_upiValues);
      expect(await ctrl.submit(_upiValues), isA<PayoutNotSent>());
      repo.gate!.complete();
      expect(await first, isA<PayoutSaved>());
      expect(repo.saved, hasLength(1));
    });

    test('a network failure is reported and the form stays', () async {
      final repo = _FakeMethod()..saveFailure = const NetworkFailure();
      final c = _setupContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(payoutSetupControllerProvider.notifier)
        ..select(PayoutMethodType.upi)
        ..openForm();
      expect(await ctrl.submit(_upiValues), isA<PayoutSaveFailed>());
      final s = c.read(payoutSetupControllerProvider);
      expect([s.form, s.submitting], [true, false]);
    });
  });

  group('33 screen', () {
    Future<GoRouter> pump(WidgetTester t, _FakeMethod repo, {String initial = '/screen/33'}) => _pumpApp(
      t,
      initial: initial,
      overrides: [payoutMethodRepositoryProvider.overrideWithValue(repo)],
      builder: (id, params) => id == '33' ? PayoutSetupScreen(params: params) : Scaffold(body: Text('screen $id')),
    );

    Future<void> fillUpi(WidgetTester t, {String pan = 'ABCDE1234F'}) async {
      await t.tap(find.text('UPI'));
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      await t.enterText(find.bySemanticsLabel('Account holder name'), 'Priya Sharma');
      await t.enterText(find.bySemanticsLabel('UPI ID'), 'priya@okhdfc');
      await t.enterText(find.bySemanticsLabel('PAN'), pan);
      await t.pump();
    }

    testWidgets('UPI: fill and submit; as the only page, 33 goes on to 51', (t) async {
      final repo = _FakeMethod();
      await pump(t, repo);
      await t.pumpAndSettle();
      await fillUpi(t, pan: 'abcde1234f');
      await t.tap(find.text('Submit'));
      await t.pumpAndSettle();
      expect(find.text('screen 51'), findsOneWidget);
      expect((repo.saved.single as UpiDraft).pan, 'ABCDE1234F');
    });

    testWidgets('bank details: the keyboard never corrects or learns them; masked, the account reads its last four', (
      t,
    ) async {
      await pump(t, _FakeMethod());
      await t.pumpAndSettle();
      await t.tap(find.text('Bank transfer'));
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      Finder field(String label) => find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(TextField));
      for (final label in ['Account number', 'IFSC code', 'PAN']) {
        final f = t.widget<TextField>(field(label));
        expect(
          [f.autocorrect, f.enableSuggestions, f.enableIMEPersonalizedLearning],
          [false, false, false],
          reason: label,
        );
      }
      expect(t.widget<TextField>(field('Account holder name')).enableSuggestions, isTrue);

      await t.enterText(field('Account number'), '50100234564521');
      await t.tap(field('IFSC code'));
      await t.pump();
      expect(find.text('•••• •••• 4521'), findsOneWidget);
      expect(find.semantics.byValue('Account number ending 4521'), findsOne);
      expect(find.semantics.byValue(RegExp('50100234564521')), findsNothing);
      // Focused again, the real value is back for editing.
      await t.tap(find.bySemanticsLabel('Account number').last);
      await t.pump();
      expect(find.text('•••• •••• 4521'), findsNothing);
      expect(find.semantics.byValue('Account number ending 4521'), findsNothing);
    });

    testWidgets('a PAN the server refuses is shown under the field', (t) async {
      final repo = _FakeMethod()..saveFailure = const ApiFailure(status: 422, code: 'PAYOUT_PAN_INVALID');
      await pump(t, repo);
      await t.pumpAndSettle();
      await fillUpi(t);
      await t.tap(find.text('Submit'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Enter a valid 10-character PAN, like ABCDE1234F.'), findsOneWidget);
      expect(find.text('screen 51'), findsNothing);
    });

    testWidgets('a short PAN shows its error once the field is left, and Submit stays off', (t) async {
      final repo = _FakeMethod();
      await pump(t, repo);
      await t.pumpAndSettle();
      await fillUpi(t, pan: 'ABCD1234');
      await t.tap(find.bySemanticsLabel('UPI ID'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Enter a valid 10-character PAN, like ABCDE1234F.'), findsOneWidget);
      await t.tap(find.text('Submit'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(repo.saved, isEmpty);
    });

    testWidgets('back from the form shows the list, back again leaves', (t) async {
      final repo = _FakeMethod();
      final router = await pump(t, repo, initial: '/screen/32');
      await t.pumpAndSettle();
      unawaited(router.push('/screen/33'));
      await t.pumpAndSettle();
      await t.tap(find.text('UPI'));
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('UPI details'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('Where should we send your money?'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('screen 32'), findsOneWidget);
    });

    testWidgets('the cooldown banner shows the server dates; unsupported methods are hidden', (t) async {
      final repo = _FakeMethod(
        info: PayoutMethodInfo(
          method: const PayoutMethodSummary(type: PayoutMethodType.upi, last4: '1234'),
          cooldown: PayoutCooldown(
            changedAt: DateTime.utc(2026, 10, 8, 10),
            withdrawAfter: DateTime.utc(2026, 10, 15, 10),
          ),
        ),
      );
      await pump(t, repo);
      await t.pumpAndSettle();
      expect(
        find.text('You changed your payout details on 8 Oct. You can withdraw again from 15 Oct.'),
        findsOneWidget,
      );
      expect(find.text('PayPal'), findsNothing);
      expect(find.text('Local wallet'), findsNothing);
      expect(find.text('UPI'), findsOneWidget);
      expect(find.text('Bank transfer'), findsOneWidget);
    });

    testWidgets('a failed load shows Try again, which loads again', (t) async {
      final repo = _FakeMethod()..loadFailure = const NetworkFailure();
      await pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text("We couldn't load your payout method."), findsOneWidget);
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Where should we send your money?'), findsOneWidget);
    });
  });

  group('KycRemote', () {
    test('maps status, steps, masked details and the timeline', () async {
      final server = _Server(200, _kycJson());
      final k = await _kycRemote(_dio(server)).status();
      expect(server.last!.path, '/host/kyc');
      expect(k.status, KycStatus.inReview);
      expect([k.identity, k.payout, k.review], [KycStepState.done, KycStepState.done, KycStepState.current]);
      expect([k.panMasked, k.name, k.payoutMethod!.last4], ['XXXXX1234X', 'Priya Sharma', '1234']);
      expect(k.timeline.map((e) => e.kind), [KycEventKind.submitted, KycEventKind.inReview]);
      expect(k.timeline.last.at, isNull);
    });

    test('null details are allowed; broken bodies are a ContractFailure', () async {
      final body = _kycJson(status: 'NOT_STARTED')
        ..['details'] = {'pan_masked': null, 'name': null, 'payout_method': null}
        ..['timeline'] = <Object?>[];
      final k = await _kycRemote(_dio(_Server(200, body))).status();
      expect([k.panMasked, k.name, k.payoutMethod], [null, null, null]);
      for (final bad in <Map<String, Object?>>[
        _kycJson(status: 'SOMETHING_ELSE'),
        _kycJson(status: 'REJECTED'),
        _kycJson(status: 'REJECTED', reason: 'BAD_LUCK'),
        _kycJson(status: 'DRAFT')..['revision'] = 0,
        _kycJson(status: 'DRAFT')..['next_action'] = 'SELFIE',
        _kycJson()..remove('steps'),
        _kycJson()..['timeline'] = null,
        _kycJson()
          ..['timeline'] = [
            {'kind': 'SUBMITTED', 'state': 'DONE'},
          ],
      ]) {
        await expectLater(_kycRemote(_dio(_Server(200, bad))).status(), throwsA(isA<ContractFailure>()));
      }
    });

    test('POST sends the action and needs next PAYOUT_METHOD', () async {
      final server = _Server(200, {'next': 'PAYOUT_METHOD'});
      await _kycRemote(_dio(server)).act(KycAction.resubmit);
      expect(server.lastBody, {'action': 'RESUBMIT'});
      server.body = {'next': 'SELFIE'};
      await expectLater(_kycRemote(_dio(server)).act(KycAction.start), throwsA(isA<ContractFailure>()));
    });
  });

  group('KycController', () {
    test('the action follows the status', () {
      expect(kycCtaOf(_kycInfo(KycStatus.notStarted)), KycCta.start);
      expect(kycCtaOf(_kycInfo(KycStatus.draft)), KycCta.payoutMethod);
      expect(kycCtaOf(_kycInfo(KycStatus.draft, nextAction: KycNextAction.document)), KycCta.document);
      expect(kycCtaOf(_kycInfo(KycStatus.draft, nextAction: KycNextAction.submit)), KycCta.submit);
      expect(kycCtaOf(_kycInfo(KycStatus.rejected, reason: KycReason.invalidPan)), KycCta.resubmit);
      expect(kycCtaOf(_kycInfo(KycStatus.verified)), KycCta.cashOut);
      expect(kycCtaOf(_kycInfo(KycStatus.inReview)), KycCta.none);
      expect(kycCtaOf(_kycInfo(KycStatus.manualReview)), KycCta.none);
      expect(kycShowsSupport(_kycInfo(KycStatus.verified)), isFalse);
      expect(kycShowsSupport(_kycInfo(KycStatus.manualReview)), isTrue);
    });

    test('start posts START and opens 33; a 409 reads the status again', () async {
      final repo = _FakeKyc(_kycInfo(KycStatus.notStarted));
      final c = _kycContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(kycControllerProvider.notifier);
      expect(await ctrl.act(), isA<KycOpenPayout>());
      expect(repo.acts, [KycAction.start]);
      repo.info = _kycInfo(KycStatus.notStarted);
      await ctrl.refresh();
      repo.actFailure = const ApiFailure(status: 409, code: 'KYC_ALREADY_STARTED');
      final before = repo.loads;
      expect(await ctrl.act(), isA<KycStale>());
      expect(repo.loads, before + 1);
    });

    test('an attached draft submits its revision before waiting for manual review', () async {
      final repo = _FakeKyc(_kycInfo(KycStatus.draft, nextAction: KycNextAction.submit, revision: 4));
      final documents = _FakeDocuments();
      final c = _kycContainer(repo, documents: documents);
      await pumpEventQueue();
      expect(await c.read(kycControllerProvider.notifier).act(), isA<KycDocumentSent>());
      expect(repo.acts, [KycAction.submit]);
      expect((c.read(kycControllerProvider) as KycLoaded).info.status, KycStatus.inReview);
      expect(documents.calls, 0);
    });

    test('an unclear document uses the document capture; each outcome has its own result', () async {
      final docs = _FakeDocuments();
      final repo = _FakeKyc(_kycInfo(KycStatus.rejected, reason: KycReason.documentUnclear));
      final c = _kycContainer(repo, documents: docs);
      await pumpEventQueue();
      final ctrl = c.read(kycControllerProvider.notifier);
      final loads = repo.loads;
      expect(await ctrl.act(), isA<KycDocumentSent>());
      expect([docs.calls, repo.acts.length, repo.loads], [1, 1, loads + 2]);

      // A refused photo asks for another one; the camera not opening has its own toast.
      docs.outcome = KycDocumentOutcome.retake;
      expect(await ctrl.act(), isA<KycDocumentRetake>());
      docs.outcome = KycDocumentOutcome.cancelled;
      expect(await ctrl.act(), isA<KycNothing>());
      docs.error = KycCameraUnavailable(PlatformException(code: 'camera_access_denied'));
      expect(await ctrl.act(), isA<KycDocumentUnavailable>());
      // Anything else is the generic failure, never the camera toast.
      docs.error = const UnexpectedFailure('boom');
      expect(await ctrl.act(), isA<KycActFailed>());
      expect(c.read(kycControllerProvider), isA<KycLoaded>().having((s) => s.acting, 'acting', isFalse));
      expect(repo.acts, [KycAction.resubmit]);
    });

    test('the camera capture: a camera error is unavailable; a scan that never ends is a retake', () async {
      CameraKycDocuments capture(PhotoPicker picker, Uploader uploader) => CameraKycDocuments(
        picker: picker,
        uploader: uploader,
        dio: _dio(_Server(200, _kycJson(status: 'DRAFT'))),
        accountId: _accountId,
      );
      final idle = _StuckUploader();
      await expectLater(
        capture(_ThrowingPicker(), idle).captureAndUpload(),
        throwsA(isA<KycCameraUnavailable>().having((e) => e.cause, 'cause', isA<PlatformException>())),
      );
      expect(idle.calls, 0);
      final stuck = _StuckUploader();
      expect(await capture(_DocPhoto(), stuck).captureAndUpload(), KycDocumentOutcome.retake);
      expect(stuck.calls, 1);
      // Network and API failures keep their own failure.
      await expectLater(
        capture(_DocPhoto(), _StuckUploader(const NetworkFailure())).captureAndUpload(),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('a failed refresh keeps the status; in review has nothing to do', () async {
      final repo = _FakeKyc(_kycInfo(KycStatus.inReview));
      final c = _kycContainer(repo);
      await pumpEventQueue();
      repo.loadFailure = const NetworkFailure();
      await c.read(kycControllerProvider.notifier).refresh();
      expect(c.read(kycControllerProvider), isA<KycLoaded>());
      expect(await c.read(kycControllerProvider.notifier).act(), isA<KycNothing>());
      expect(repo.acts, isEmpty);
    });
  });

  group('51 screen', () {
    Future<GoRouter> pump(WidgetTester t, _FakeKyc repo) => _pumpApp(
      t,
      initial: '/screen/51',
      overrides: [kycRepositoryProvider.overrideWithValue(repo)],
      builder: (id, params) =>
          id == '51' ? const KycScreen() : Scaffold(body: Text('screen $id ${params['from'] ?? ''}'.trim())),
    );

    testWidgets('51 as the only page: back goes to the wallet (a bare pop threw GoError)', (t) async {
      await pump(t, _FakeKyc(_kycInfo(KycStatus.inReview)));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('screen 32'), findsOneWidget);
    });

    testWidgets('Re-upload details resubmits, opens 33 from 51, and reads again on return', (t) async {
      final repo = _FakeKyc(_kycInfo(KycStatus.rejected, reason: KycReason.nameMismatch));
      final router = await pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text("The names don't match"), findsOneWidget);
      await t.tap(find.text('Re-upload details'));
      await t.pumpAndSettle();
      expect(find.text('screen 33 51'), findsOneWidget);
      expect(repo.acts, [KycAction.resubmit]);
      final before = repo.loads;
      router.pop(true);
      await t.pumpAndSettle();
      expect(repo.loads, before + 1);
    });

    testWidgets('verified: Back to earnings opens 32 without starting a withdrawal', (t) async {
      await pump(t, _FakeKyc(_kycInfo(KycStatus.verified)));
      await t.pumpAndSettle();
      expect(find.text('KYC verified'), findsOneWidget);
      await t.ensureVisible(find.text('Back to earnings'));
      await t.tap(find.text('Back to earnings'));
      await t.pumpAndSettle();
      expect(find.text('screen 32'), findsOneWidget);
    });

    testWidgets('review refresh shows approval and stops polling after verification', (t) async {
      final repo = _FakeKyc(_kycInfo(KycStatus.inReview));
      await pump(t, repo);
      await t.pumpAndSettle();
      final before = repo.loads;
      repo.info = _kycInfo(KycStatus.verified);
      await t.pump(const Duration(seconds: 15));
      await t.pumpAndSettle();
      expect(repo.loads, before + 1);
      expect(find.text('KYC verified'), findsOneWidget);
      final verifiedReads = repo.loads;
      await t.pump(const Duration(seconds: 30));
      await t.pumpAndSettle();
      expect(repo.loads, verifiedReads);
      expect(repo.acts, isEmpty);
    });

    testWidgets('review refresh pauses in background and refreshes on resume', (t) async {
      final repo = _FakeKyc(_kycInfo(KycStatus.inReview));
      await pump(t, repo);
      await t.pumpAndSettle();
      final before = repo.loads;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump(const Duration(seconds: 30));
      expect(repo.loads, before);
      repo.info = _kycInfo(KycStatus.rejected, reason: KycReason.documentUnclear);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(repo.loads, before + 1);
      expect(find.text('Update your document'), findsOneWidget);
      expect(find.text('Re-upload document'), findsOneWidget);
    });

    testWidgets('a failed start shows a toast and stays', (t) async {
      final repo = _FakeKyc(_kycInfo(KycStatus.notStarted))..actFailure = const NetworkFailure();
      await pump(t, repo);
      await t.pumpAndSettle();
      await t.tap(find.text('Complete KYC'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text("We couldn't continue. Try again."), findsOneWidget);
      expect(find.text('screen 33 51'), findsNothing);
    });

    testWidgets('a failed load shows Try again, which loads again', (t) async {
      final repo = _FakeKyc(_kycInfo(KycStatus.inReview))..loadFailure = const NetworkFailure();
      await pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text("We couldn't load your KYC status."), findsOneWidget);
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('We’re checking your details'), findsOneWidget);
    });
  });

  group('33 to 51', () {
    testWidgets('opened from 51, a saved method pops back with true', (t) async {
      final repo = _FakeMethod();
      Object? popped;
      final router = await _pumpApp(
        t,
        initial: '/screen/32',
        overrides: [payoutMethodRepositoryProvider.overrideWithValue(repo)],
        builder: (id, params) => id == '33' ? PayoutSetupScreen(params: params) : Scaffold(body: Text('screen $id')),
      );
      await t.pumpAndSettle();
      unawaited(router.push<Object?>('/screen/33?from=51').then((v) => popped = v));
      await t.pumpAndSettle();
      await t.tap(find.text('UPI'));
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      await t.enterText(find.bySemanticsLabel('Account holder name'), 'Priya Sharma');
      await t.enterText(find.bySemanticsLabel('UPI ID'), 'priya@okhdfc');
      await t.enterText(find.bySemanticsLabel('PAN'), 'ABCDE1234F');
      await t.pump();
      await t.tap(find.text('Submit'));
      await t.pumpAndSettle();
      expect(popped, true);
      expect(find.text('screen 32'), findsOneWidget);
    });
  });
}
