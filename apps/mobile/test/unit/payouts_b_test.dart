import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_screen.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_screen.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_view.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

// ------------------------------------------------------------------ fakes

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

const _account = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _otherAccount = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const _method = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const _upi = PayoutDestination(type: PayoutMethodType.upi, maskedAccount: '••• 1234', methodId: _method, version: 1);
final _clock = DateTime.utc(2026, 12, 10);
final _options = WithdrawOptions(availablePaise: 12400, minimumPaise: 10000, destination: _upi, serverTime: _clock);
WithdrawQuote _quoteFor(int amount) => WithdrawQuote(
  id: 'quote-$amount',
  amountPaise: amount,
  feePaise: 0,
  withholdingPaise: 0,
  netPaise: amount,
  expiresAt: DateTime.utc(2030),
  payoutMethodId: _method,
  payoutMethodVersion: 1,
  payoutMode: 'IMPS',
);
RequestedWithdrawal _requested(int amount, {String id = 'WD-1'}) => RequestedWithdrawal(
  id: id,
  net: Money(amountMinor: amount, currency: 'INR'),
  destination: _upi,
  status: 'REQUESTED',
  nextWithdrawalAt: _clock.add(const Duration(days: 1)),
);

class _TestAccount extends Notifier<String?> {
  @override
  String? build() => _account;
  void use(String? account) => state = account;
}

final _testAccountProvider = NotifierProvider<_TestAccount, String?>(_TestAccount.new);

class _Attempts {
  final values = <String?, String?>{};
  final writes = <(String?, String?)>[];
  bool failDispatchWrite = false;
  WithdrawalAttemptPersistence forAccount(String? account) => WithdrawalAttemptPersistence(
    read: () async => values[account],
    write: (value) async {
      if (failDispatchWrite && value != null && Json.of(jsonDecode(value)).raw['post_started'] == true) {
        throw const StorageFailure('synthetic dispatch-marker failure');
      }
      writes.add((account, value));
      values[account] = value;
    },
  );
}

class _FakeWithdraw implements WithdrawRepository {
  KycStatus kyc = KycStatus.verified;
  AppFailure? kycFailure;
  AppFailure? quoteFailure;
  AppFailure? createFailure;
  AppFailure? findFailure;
  AppFailure? intentFailure;
  Completer<WithdrawQuote>? quoteGate;
  Completer<String>? intentGate;
  Completer<RequestedWithdrawal>? createGate;
  VoidCallback? onCreate;
  bool commitBeforeFailure = false;
  WithdrawOptions opts = _options;
  final quotes = <int>[];
  final quoteBindings = <(int, String, int)>[];
  final intents = <(String, String)>[];
  final finds = <String>[];
  final creates = <(String, String, String)>[];
  final accepted = <String, RequestedWithdrawal>{};
  final _quoted = <String, WithdrawQuote>{};
  var optionReads = 0;
  var kycReads = 0;

  @override
  Future<KycStatus> kycStatus() async {
    kycReads++;
    if (kycFailure != null) throw kycFailure!;
    return kyc;
  }

  @override
  Future<WithdrawOptions> options() async {
    optionReads++;
    return opts;
  }

  @override
  Future<WithdrawQuote> quote(
    int amountPaise, {
    required String payoutMethodId,
    required int payoutMethodVersion,
    String? payoutMode,
  }) async {
    quotes.add(amountPaise);
    quoteBindings.add((amountPaise, payoutMethodId, payoutMethodVersion));
    if (quoteFailure != null) throw quoteFailure!;
    final result = quoteGate == null ? _quoteFor(amountPaise) : await quoteGate!.future;
    _quoted[result.id] = result;
    return result;
  }

  @override
  Future<String> prepareIntent(String quoteId, String requestKey) async {
    intents.add((quoteId, requestKey));
    if (intentFailure != null) throw intentFailure!;
    return intentGate == null ? 'intent-$requestKey' : await intentGate!.future;
  }

  @override
  Future<RequestedWithdrawal?> findByRequest(String requestKey) async {
    finds.add(requestKey);
    if (findFailure != null) throw findFailure!;
    return accepted[requestKey];
  }

  @override
  Future<RequestedWithdrawal> create(
    String quoteId, {
    required String stepUpToken,
    required String idempotencyKey,
  }) async {
    onCreate?.call();
    creates.add((quoteId, stepUpToken, idempotencyKey));
    final result = _requested(_quoted[quoteId]!.amountPaise);
    if (createFailure != null) {
      if (commitBeforeFailure) accepted[idempotencyKey] = result;
      throw createFailure!;
    }
    final created = createGate == null ? result : await createGate!.future;
    accepted[idempotencyKey] = created;
    return created;
  }
}

class _FakeStepUp implements StepUpApi {
  _FakeStepUp({this.sendFailure, this.verifyFailure});

  AppFailure? sendFailure;
  AppFailure? verifyFailure;
  var sends = 0;
  final codes = <String>[];
  Completer<String>? verifyGate;

  @override
  Future<StepUpChallenge> send() async {
    sends++;
    if (sendFailure != null) throw sendFailure!;
    return const StepUpChallenge(
      id: 'SU-1',
      maskedDestination: '+91 98765 43210',
      codeLength: 6,
      resendAfter: Duration(seconds: 42),
    );
  }

  @override
  Future<String> verify(String challengeId, String code) async {
    codes.add(code);
    if (verifyFailure != null) throw verifyFailure!;
    return verifyGate == null ? 'step-up-token' : await verifyGate!.future;
  }
}

class _FakeBiometric implements BiometricStepUp {
  _FakeBiometric(this.token);

  final String? token;
  var calls = 0;

  @override
  Future<String?> authenticate() async {
    calls++;
    return token;
  }
}

class _BoundStepUp extends _FakeStepUp implements AccountBoundStepUpApi {
  @override
  final String accountId = _account;
  final _retired = StreamController<void>.broadcast();
  bool _closed = false;
  @override
  bool get isActive => !_closed;
  @override
  Stream<void> get retired => _retired.stream;
  Future<void> dispose() async {
    _closed = true;
    await _retired.close();
  }
}

WithdrawalFundsStatus _funds(WithdrawalStatus status) => switch (status) {
  WithdrawalStatus.completed => WithdrawalFundsStatus.debited,
  WithdrawalStatus.failed || WithdrawalStatus.cancelled => WithdrawalFundsStatus.released,
  WithdrawalStatus.reversed => WithdrawalFundsStatus.restored,
  _ => WithdrawalFundsStatus.reserved,
};

Withdrawal _wd(
  String reference,
  WithdrawalStatus status, {
  String? reason,
  String? receipt,
  WithdrawalFundsStatus? funds,
}) => Withdrawal(
  id: reference,
  reference: reference,
  amountPaise: 600000,
  createdAt: DateTime.utc(2026, 9, 2, 12),
  status: status,
  fundsStatus: funds ?? _funds(status),
  payout: const Money(amountMinor: 600000, currency: 'INR'),
  destination: _upi,
  failureReason: reason,
  receiptUrl: receipt,
);

class _FakeHistory implements WithdrawalHistoryRepository, WithdrawalHistoryDetailsRepository {
  final pages = <String?, WithdrawalPage>{};
  final gates = <String?, Completer<WithdrawalPage>>{};
  final details = <String, Withdrawal>{};
  Completer<Withdrawal>? detailGate;
  AppFailure? failure;
  AppFailure? pageFailure;
  final cursors = <String?>[];
  final detailReads = <String>[];

  @override
  Future<WithdrawalPage> list({String? cursor}) async {
    cursors.add(cursor);
    if (cursor == null && failure != null) throw failure!;
    if (cursor != null && pageFailure != null) throw pageFailure!;
    if (gates[cursor] != null) return gates[cursor]!.future;
    return pages[cursor]!;
  }

  @override
  Future<Withdrawal> get(String id) async {
    detailReads.add(id);
    if (detailGate != null) return detailGate!.future;
    return details[id] ?? pages.values.expand((page) => page.items).firstWhere((item) => item.id == id);
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

List<Override> _scoped(List<Override> overrides, _Attempts attempts) => [
  chatAccountProvider.overrideWith((ref) => ref.watch(_testAccountProvider)),
  withdrawalAttemptPersistenceProvider.overrideWith((ref) => attempts.forAccount(ref.watch(chatAccountProvider))),
  ...overrides,
];

ProviderContainer _container(List<Override> overrides, {_Attempts? attempts}) {
  final c = ProviderContainer(overrides: _scoped(overrides, attempts ?? _Attempts()));
  addTearDown(c.dispose);
  return c;
}

Map<String, Object?> _optionsJson({Map<String, Object?> extra = const {}}) => {
  'available_paise': 12400,
  'minimum_paise': 10000,
  'maximum_paise': 1000000,
  'destination': {'method_type': 'UPI', 'masked_account': '••• 1234', 'method_id': _method, 'version': 1},
  'server_time': _clock.toIso8601String(),
  'next_withdrawal_at': null,
  'withdrawal_interval_seconds': 86400,
  'blocked_reasons': <String>[],
  'payout_modes': ['IMPS', 'NEFT'],
  'realm': 'TEST',
  'currency': 'INR',
  ...extra,
};
Map<String, Object?> _requestedJson({Map<String, Object?> extra = const {}}) => {
  'id': 'WD-1',
  'realm': 'TEST',
  'currency': 'INR',
  'net': {'amount_minor': 10000, 'currency': 'INR'},
  'status': 'REQUESTED',
  'destination': {'method_type': 'UPI', 'masked_account': '••• 1234', 'method_id': _method, 'version': 1},
  'next_withdrawal_at': _clock.add(const Duration(days: 1)).toIso8601String(),
  ...extra,
};
Map<String, Object?> _challengeJson() => {
  'challenge_id': 'SU-1',
  'masked_destination': '+91 ••••••3210',
  'code_length': 6,
  'resend_after_seconds': 42,
};
Map<String, Object?> _historyItem({String status = 'COMPLETED', Map<String, Object?> extra = const {}}) => {
  'id': 'W-1',
  'reference': 'WD-1',
  'realm': 'TEST',
  'currency': 'INR',
  'amount_paise': 600000,
  'created_at': '2026-09-02T06:30:00Z',
  'next_withdrawal_at': '2026-09-03T06:30:00Z',
  'status': status,
  'funds_status': _funds(WithdrawalStatus.parse(status)).wire,
  'utr': null,
  'provider_status': null,
  'payout': {'amount_minor': 600000, 'currency': 'INR'},
  'destination': {'method_type': 'UPI', 'masked_account': '••• 1234'},
  ...extra,
};

void _phone(WidgetTester t) {
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // The frames' caret blinks forever, which pumpAndSettle would wait on.
  EditableText.debugDeterministicCursor = true;
  addTearDown(() => EditableText.debugDeterministicCursor = false);
}

Widget _app(GoRouter router, List<Override> overrides, {_Attempts? attempts}) => ProviderScope(
  // A new scope per pump, so a test that pumps twice starts from fresh providers.
  key: UniqueKey(),
  overrides: _scoped(overrides, attempts ?? _Attempts()),
  child: MaterialApp.router(
    routerConfig: router,
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
  ),
);

GoRouter _router(String initial, Map<String, Widget Function(Map<String, String>)> screens) {
  final r = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          final build = screens[id];
          return build == null ? Text('screen $id') : build(state.uri.queryParameters);
        },
      ),
    ],
  );
  addTearDown(r.dispose);
  return r;
}

void main() {
  testWidgets('payout breakdown fits all five languages on a narrow screen with larger text', (t) async {
    t.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await loadAppFonts();
    for (final locale in AppLocalizations.supportedLocales) {
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(24),
              child: KvCardSummary(
                payout: '₹1,234.56',
                fee: '₹0.00',
                withholding: '₹0.00',
                gst: '₹0.00',
                net: '₹1,234.56',
                destination: 'UPI •••• 1234',
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: locale.toLanguageTag());
      expect(find.text('₹0.00'), findsNWidgets(3));
      expect(find.text('₹1,234.56'), findsNWidgets(2));
    }
  });

  // ------------------------------------------------------------------ JSON mapping

  group('withdraw JSON', () {
    test('options, quote, intent and create use exact INR paise, frozen quote and headers', () async {
      final options = _Server(200, _optionsJson());
      final o = await WithdrawRemote(_dio(options), accountId: _account).options();
      expect(options.last!.path, '/host/withdrawals/options');
      expect(options.last!.extra['expectedAccountId'], _account);
      expect(
        (o.availablePaise, o.minimumPaise, o.destination!.type, o.canWithdraw),
        (12400, 10000, PayoutMethodType.upi, true),
      );

      final quote = _Server(200, {'quote': _quoteFor(10001).toJson()});
      final q = await WithdrawRemote(
        _dio(quote),
        accountId: _account,
      ).quote(10001, payoutMethodId: _method, payoutMethodVersion: 1);
      expect(quote.last!.method, 'POST');
      expect(quote.last!.data, {
        'amount_paise': 10001,
        'currency': 'INR',
        'payout_method_id': _method,
        'payout_method_version': 1,
      });
      expect(q.net.amountMinor, 10001);
      expect(q.payoutMode, 'IMPS');
      expect(o.payoutModes, ['IMPS', 'NEFT']);
      expect(o.maximumPaise, 1000000);

      final intent = _Server(200, {'intent_id': 'intent-1'});
      expect(await WithdrawRemote(_dio(intent), accountId: _account).prepareIntent(q.id, 'key-1'), 'intent-1');
      expect(intent.last!.data, {'quote_id': q.id, 'request_key': 'key-1'});

      final create = _Server(200, {'withdrawal': _requestedJson()});
      final w = await WithdrawRemote(
        _dio(create),
        accountId: _account,
      ).create(q.id, stepUpToken: 'tok', idempotencyKey: 'key-1');
      expect(create.last!.path, '/host/withdrawals');
      expect(create.last!.headers['X-Step-Up-Token'], 'tok');
      expect(create.last!.headers['Idempotency-Key'], 'key-1');
      expect(create.last!.extra['expectedAccountId'], _account);
      expect(create.last!.data, {'quote_id': q.id});
      expect((w.id, w.status, w.realm, w.net.currency), ('WD-1', 'REQUESTED', 'TEST', 'INR'));
    });

    test('unknown KYC, invalid balances, realm or destination are contract failures', () async {
      await expectLater(
        WithdrawRemote(_dio(_Server(200, {'status': 'PAUSED'})), accountId: _account).kycStatus(),
        throwsA(isA<ContractFailure>()),
      );
      for (final extra in <Map<String, Object?>>[
        {'available_paise': -1},
        {'currency': 'USD'},
        {'realm': 'LIVE'},
        {'withdrawal_interval_seconds': 0},
        {
          'destination': {'method_type': 'UPI', 'masked_account': '••• 1'},
        },
      ]) {
        await expectLater(
          WithdrawRemote(_dio(_Server(200, _optionsJson(extra: extra))), accountId: _account).options(),
          throwsA(isA<ContractFailure>()),
        );
      }
      expect(
        () => PayoutDestination.fromJson(Json.of({'method_type': 'UPI', 'masked_account': ' '})),
        throwsA(isA<ContractFailure>()),
      );
      expect(
        () => PayoutDestination.fromJson(Json.of({'method_type': 'CASH', 'masked_account': 'x'})),
        throwsA(isA<ContractFailure>()),
      );
      // One PayoutMethodType for every payouts screen: a saved PayPal method no longer breaks 34.
      expect(
        PayoutDestination.fromJson(Json.of({'method_type': 'PAYPAL', 'masked_account': '••• 7'})).type,
        PayoutMethodType.paypal,
      );
    });

    test('unapproved fees and TDS fail closed even when the net calculation balances', () {
      for (final extra in <Map<String, Object?>>[
        {'fee_paise': 100, 'net_paise': 12300},
        {'withholding_paise': 124, 'net_paise': 12276},
        {'fee_paise': 100, 'withholding_paise': 124, 'net_paise': 12176},
        {'realm': 'LIVE'},
      ]) {
        expect(
          () => WithdrawQuote.fromJson(Json.of({..._quoteFor(12400).toJson(), ...extra})),
          throwsA(isA<ContractFailure>()),
          reason: '$extra',
        );
      }
      final quote = WithdrawQuote.fromJson(Json.of(_quoteFor(12400).toJson()));
      expect((quote.feePaise, quote.withholdingPaise, quote.netPaise), (0, 0, 12400));
    });

    test('maximum and payout rails are required protocol fields rather than invented defaults', () {
      for (final key in ['maximum_paise', 'payout_modes']) {
        final options = _optionsJson()..remove(key);
        expect(() => WithdrawOptions.fromJson(Json.of(options)), throwsA(isA<ContractFailure>()), reason: key);
      }
      final quote = _quoteFor(10000).toJson()..remove('payout_mode');
      expect(() => WithdrawQuote.fromJson(Json.of(quote)), throwsA(isA<ContractFailure>()));
      expect(
        () => WithdrawOptions.fromJson(
          Json.of(
            _optionsJson(
              extra: {
                'payout_modes': ['CASH'],
              },
            ),
          ),
        ),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('missing destinations and cooldown are represented without permitting withdrawal', () {
      final absent = WithdrawOptions.fromJson(
        Json.of(
          _optionsJson(
            extra: {
              'destination': null,
              'blocked_reasons': ['PAYOUT_METHOD_REQUIRED'],
            },
          ),
        ),
      );
      expect(absent.canWithdraw, isFalse);
      final cooldown = WithdrawOptions.fromJson(
        Json.of(_optionsJson(extra: {'next_withdrawal_at': _clock.add(const Duration(hours: 1)).toIso8601String()})),
      );
      expect(cooldown.canWithdraw, isFalse);
    });

    test('request recovery maps accepted, unresolved null and missing records without declaring absence', () async {
      final accepted = _Server(200, {'withdrawal': _requestedJson()});
      expect((await WithdrawRemote(_dio(accepted), accountId: _account).findByRequest('key-1'))!.id, 'WD-1');
      expect(accepted.last!.path, '/host/withdrawals/by-request/key-1');
      for (final server in [
        _Server(200, {'withdrawal': null}),
        _Server(404, {
          'error': {'code': 'WITHDRAWAL_NOT_FOUND'},
        }),
      ]) {
        expect(await WithdrawRemote(_dio(server), accountId: _account).findByRequest('key-1'), isNull);
      }
    });

    test('signed-out or retired repositories send nothing; API errors keep their code', () async {
      final server = _Server(200, _optionsJson());
      await expectLater(WithdrawRemote(_dio(server)).options(), throwsA(isA<CancelledFailure>()));
      expect(server.last, isNull);
      final retired = WithdrawRemote(_dio(server), accountId: _account)..dispose();
      await expectLater(retired.options(), throwsA(isA<CancelledFailure>()));
      expect(server.last, isNull);
      final rejected = _Server(403, {
        'error': {'code': 'KYC_NOT_VERIFIED', 'message': 'x'},
      });
      await expectLater(
        WithdrawRemote(
          _dio(rejected),
          accountId: _account,
        ).create('quote-10000', stepUpToken: 't', idempotencyKey: 'k'),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'KYC_NOT_VERIFIED')),
      );
    });
  });

  group('step-up JSON', () {
    test('deletion stays purpose-only; both financial purposes bind send and verify to one intent', () async {
      final deletion = _Server(200, {'challenge': _challengeJson()});
      final c = await StepUpRemote(_dio(deletion), StepUpPurpose.accountDeletion, accountId: _account).send();
      expect(deletion.last!.path, '/auth/step-up/send');
      expect(deletion.last!.data, {'purpose': 'ACCOUNT_DELETION'});
      expect((c.id, c.codeLength, c.resendAfter), ('SU-1', 6, const Duration(seconds: 42)));
      for (final purpose in [StepUpPurpose.withdrawal, StepUpPurpose.payoutMethodChange]) {
        final send = _Server(200, {'challenge': _challengeJson(), 'intent_id': 'intent-1'});
        await StepUpRemote(_dio(send), purpose, accountId: _account, intentId: 'intent-1').send();
        expect(send.last!.data, {'purpose': purpose.wire, 'intent_id': 'intent-1'});
        expect(send.last!.extra['expectedAccountId'], _account);
        final verify = _Server(200, {'step_up_token': 'tok'});
        expect(
          await StepUpRemote(_dio(verify), purpose, accountId: _account, intentId: 'intent-1').verify('SU-1', '482915'),
          'tok',
        );
        expect(verify.last!.data, {
          'purpose': purpose.wire,
          'intent_id': 'intent-1',
          'challenge_id': 'SU-1',
          'code': '482915',
        });
      }
    });

    test('unknown send outcomes preserve only validated metadata for the same financial intent', () async {
      final details = {'challenge': _challengeJson(), 'intent_id': 'intent-1'};
      final send = _Server(503, {
        'error': {'code': 'AUTH_OTP_SEND_FAILED', 'details': details},
      });
      final remote = StepUpRemote(_dio(send), StepUpPurpose.withdrawal, accountId: _account, intentId: 'intent-1');
      expect((await remote.send()).id, 'SU-1');
      final wrong = _Server(503, {
        'error': {
          'code': 'AUTH_OTP_SEND_FAILED',
          'details': {...details, 'intent_id': 'other'},
        },
      });
      await expectLater(
        StepUpRemote(_dio(wrong), StepUpPurpose.withdrawal, accountId: _account, intentId: 'intent-1').send(),
        throwsA(isA<ContractFailure>()),
      );
      final absent = _Server(503, {
        'error': {'code': 'AUTH_OTP_SEND_FAILED'},
      });
      await expectLater(
        StepUpRemote(_dio(absent), StepUpPurpose.withdrawal, accountId: _account, intentId: 'intent-1').send(),
        throwsA(isA<ApiFailure>()),
      );
    });

    test('invalid challenge metadata, empty token or a missing financial intent is rejected', () async {
      for (final extra in <Map<String, Object?>>[
        {'code_length': 3},
        {'code_length': 9},
        {'resend_after_seconds': -1},
        {'challenge_id': ''},
      ]) {
        expect(
          () => StepUpChallenge.fromJson(Json.of({..._challengeJson(), ...extra})),
          throwsA(isA<ContractFailure>()),
        );
      }
      await expectLater(
        StepUpRemote(
          _dio(_Server(200, {'step_up_token': ''})),
          StepUpPurpose.withdrawal,
          accountId: _account,
          intentId: 'intent-1',
        ).verify('x', '1'),
        throwsA(isA<ContractFailure>()),
      );
      final server = _Server(200, {'step_up_token': 'tok'});
      await expectLater(
        StepUpRemote(_dio(server), StepUpPurpose.withdrawal, accountId: _account).verify('x', '1'),
        throwsA(isA<ContractFailure>()),
      );
      await expectLater(
        StepUpRemote(_dio(server), StepUpPurpose.accountDeletion).send(),
        throwsA(isA<CancelledFailure>()),
      );
      expect(server.last, isNull);
    });

    test('a wrong code is an ApiFailure with the tries left', () async {
      final server = _Server(400, {
        'error': {'code': 'AUTH_OTP_INVALID', 'attempts_left': 2},
      });
      await expectLater(
        StepUpRemote(
          _dio(server),
          StepUpPurpose.withdrawal,
          accountId: _account,
          intentId: 'intent-1',
        ).verify('SU-1', '000000'),
        throwsA(isA<ApiFailure>().having((f) => f.attemptsLeft, 'attemptsLeft', 2)),
      );
    });
  });

  group('history JSON', () {
    test('maps every provider and funds status, INR amounts, UTR and the completed receipt', () async {
      for (final status in WithdrawalStatus.values) {
        final server = _Server(200, {
          'items': [
            _historyItem(
              status: status.wire,
              extra: {
                'failure_reason': status == WithdrawalStatus.failed ? 'PROVIDER_REJECTED' : null,
                'receipt_url': 'https://dilki.in/r.pdf',
                'utr': 'TEST-UTR-123',
                'provider_status': 'processed',
              },
            ),
          ],
          'next_cursor': 'wd-page-2',
        });
        final page = await WithdrawalHistoryRemote(_dio(server), accountId: _account).list(cursor: 'c1');
        final item = page.items.single;
        expect(server.last!.queryParameters, {'cursor': 'c1'});
        expect(server.last!.extra['expectedAccountId'], _account);
        expect(page.nextCursor, 'wd-page-2');
        expect(
          (item.status, item.amountPaise, item.currency, item.realm, item.utr),
          (status, 600000, 'INR', 'TEST', 'TEST-UTR-123'),
        );
        expect(item.receiptUrl, status == WithdrawalStatus.completed ? 'https://dilki.in/r.pdf' : null);
      }
      for (final funds in WithdrawalFundsStatus.values) {
        final item = Withdrawal.fromJson(Json.of(_historyItem(extra: {'funds_status': funds.wire})));
        expect(item.fundsReturned, funds == WithdrawalFundsStatus.released || funds == WithdrawalFundsStatus.restored);
      }
    });

    test('first page has no cursor; owned detail is scoped and must match the requested ID', () async {
      final server = _Server(200, {'items': <Object>[], 'next_cursor': ''});
      final page = await WithdrawalHistoryRemote(_dio(server), accountId: _account).list();
      expect(server.last!.queryParameters, isEmpty);
      expect(page.nextCursor, isNull);
      final detail = _Server(200, {'withdrawal': _historyItem()});
      expect((await WithdrawalHistoryRemote(_dio(detail), accountId: _account).get('W-1')).id, 'W-1');
      expect(detail.last!.path, '/host/withdrawals/W-1');
      await expectLater(
        WithdrawalHistoryRemote(_dio(detail), accountId: _account).get('another'),
        throwsA(isA<ContractFailure>()),
      );
      await expectLater(WithdrawalHistoryRemote(_dio(server)).list(), throwsA(isA<CancelledFailure>()));
    });

    test('unknown status/funds, wrong currency/realm, missing reason or invalid receipt is rejected', () {
      for (final extra in <Map<String, Object?>>[
        {'status': 'ON_HOLD'},
        {'status': 'PENDING'},
        {'funds_status': 'UNKNOWN'},
        {'realm': 'LIVE'},
        {'currency': 'USD'},
        {'amount_paise': 0},
        {'status': 'FAILED', 'failure_reason': null},
        {'receipt_url': 'http://x.y/r.pdf'},
        {'created_at': null},
        {'next_withdrawal_at': null},
        {
          'payout': {'currency': 'USD', 'amount_minor': 600000},
        },
      ]) {
        expect(() => Withdrawal.fromJson(Json.of(_historyItem(extra: extra))), throwsA(isA<ContractFailure>()));
      }
      expect(() => WithdrawalPage.fromJson(Json.of({'next_cursor': null})), throwsA(isA<ContractFailure>()));
    });
  });

  // ------------------------------------------------------------------ formatting

  group('payout format', () {
    test('money follows the currency decimals and the locale', () {
      expect(formatPayoutMoney(const Money(amountMinor: 6900, currency: 'USD'), 'en'), r'$69.00');
      expect(formatPayoutMoney(const Money(amountMinor: 580000, currency: 'INR'), 'en-IN'), '₹5,800.00');
      expect(formatPayoutMoney(const Money(amountMinor: 1200, currency: 'JPY'), 'en'), '¥1,200');
    });

    test('the amount field keeps digits only, groups them and caps the length', () {
      final f = GroupedDigitsFormatter('en', maxDigits: 6);
      TextEditingValue type(String text) => f.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      expect(type('10000').text, '10,000');
      expect(type('0012a3').text, '123');
      expect(type('000').text, '0');
      expect(type('').text, '');
      const old = TextEditingValue(text: '123,456');
      expect(f.formatEditUpdate(old, const TextEditingValue(text: '1234567')), old);
      expect(GroupedDigitsFormatter.parse('12,400'), 12400);
      expect(GroupedDigitsFormatter.parse(''), isNull);
    });

    test('a pasted fraction is dropped, never read as more digits; a typed "." removes nothing', () {
      TextEditingValue edit(String old, String text, {int? caret, String locale = 'en'}) =>
          GroupedDigitsFormatter(locale).formatEditUpdate(
            TextEditingValue(
              text: old,
              selection: TextSelection.collapsed(offset: old.length),
            ),
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: caret ?? text.length),
            ),
          );
      expect(edit('', '5,000.00').text, '5,000');
      expect(GroupedDigitsFormatter.parse(edit('', '5,000.00').text), 5000);
      expect(edit('', '5000.75').text, '5,000');
      expect(edit('12,345', '5,000.00').text, '5,000', reason: 'pasted over the whole amount');
      expect(edit('12', '125,000.00').text, '125,000', reason: 'pasted after 12');
      // A "." typed after "5,0" in 5,000 leaves the amount and the caret as they were.
      final typed = edit('5,000', '5,0.00', caret: 4);
      expect([typed.text, typed.selection.baseOffset], ['5,000', 3]);
      expect(edit('5,000', '5,000.').text, '5,000');
      expect(edit('', '2,500.50', locale: 'hi').text, '2,500');
    });
  });

  group('RupeeAmountFormatter', () {
    test('typed and pasted decimals map to exact paise without rounding or inflation', () {
      final f = RupeeAmountFormatter('en_IN');
      TextEditingValue edit(String text) => f.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      expect(RupeeAmountFormatter.parse('99.99'), 9999);
      expect(RupeeAmountFormatter.parse('100'), 10000);
      expect(RupeeAmountFormatter.parse('100.01'), 10001);
      expect(RupeeAmountFormatter.parse('₹ 1,23,456.78'), 12345678);
      expect(RupeeAmountFormatter.parse('INR 100.10'), 10010);
      expect(RupeeAmountFormatter.parse(''), isNull);
      expect(RupeeAmountFormatter.parse('-100'), isNull);
      expect(RupeeAmountFormatter.parse('100.001'), isNull);
      expect(RupeeAmountFormatter.parse('1.2.3'), isNull);
      expect(edit('₹ 5,000.75').text, '5,000.75');
      expect(edit('000.05').text, '0.05');
      expect(edit('.').text, '0.');
      expect(edit('100.').text, '100.');
      expect(edit('100.1').text, '100.1');
      expect(edit('100.01').selection.extentOffset, 6);
      expect(f.format(12400), '124.00');
      expect(f.format(10001), '100.01');
      expect(f.format(0), '0.00');
      expect(f.format(12345678), '1,23,456.78');
      const old = TextEditingValue(text: '100.01');
      expect(f.formatEditUpdate(old, const TextEditingValue(text: '100.019')), old);
      expect(f.formatEditUpdate(old, const TextEditingValue(text: '-100')), old);
    });

    test('grouping and caret remain usable in supported language locales', () {
      for (final locale in ['en', 'hi', 'kn', 'ta', 'te']) {
        final f = RupeeAmountFormatter(locale);
        final value = f.formatEditUpdate(
          const TextEditingValue(text: '1,234.50'),
          const TextEditingValue(text: '12,34.50', selection: TextSelection.collapsed(offset: 3)),
        );
        expect(RupeeAmountFormatter.parse(value.text, locale: locale), 123450, reason: locale);
        expect(value.selection.extentOffset, inInclusiveRange(2, 3), reason: locale);
        expect(RupeeAmountFormatter.parse(f.format(10001), locale: locale), 10001, reason: locale);
      }
    });
  });

  // ------------------------------------------------------------------ controllers

  group('WithdrawController', () {
    ProviderContainer make(
      _FakeWithdraw repo, {
      List<String>? keys,
      _Attempts? attempts,
      List<Override> overrides = const [],
    }) {
      var n = 0;
      return _container([
        if (overrides.isEmpty) withdrawRepositoryProvider.overrideWithValue(repo),
        withdrawControllerProvider.overrideWith(
          () => WithdrawController(
            idempotencyKey: () => keys == null ? 'key-${n++}' : keys[n++],
            quoteDelay: Duration.zero,
          ),
        ),
        ...overrides,
      ], attempts: attempts);
    }

    Future<ProviderContainer> ready(_FakeWithdraw repo, {List<String>? keys, _Attempts? attempts}) async {
      final c = make(repo, keys: keys, attempts: attempts);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      c.read(withdrawControllerProvider.notifier).setAmount(10000);
      await _settle();
      await _settle();
      return c;
    }

    test('KYC guard: any status but VERIFIED blocks the form and never reads the limits', () async {
      for (final status in KycStatus.values.where((s) => s != KycStatus.verified)) {
        final repo = _FakeWithdraw()..kyc = status;
        final c = make(repo);
        c.listen(withdrawControllerProvider, (_, _) {});
        await _settle();
        expect(c.read(withdrawControllerProvider), isA<WithdrawBlocked>(), reason: '$status');
        expect(repo.optionReads, 0, reason: '$status');
      }
    });

    test('VERIFIED loads the limits; a failed KYC read is the error state and retry recovers', () async {
      final repo = _FakeWithdraw()..kycFailure = const NetworkFailure();
      final c = make(repo);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      expect(c.read(withdrawControllerProvider), isA<WithdrawFailed>());
      repo.kycFailure = null;
      await c.read(withdrawControllerProvider.notifier).retry();
      final s = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((s.options.availablePaise, s.amount), (12400, null));
      expect(s.quote, isA<QuoteNone>());
    });

    test('₹99.99 is below ₹100; exact minimum quotes and Max keeps every paise', () async {
      final repo = _FakeWithdraw();
      final c = make(repo);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawControllerProvider.notifier);
      ctrl.setAmount(9999);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).problem, AmountProblem.belowMinimum);
      ctrl.setAmount(12401);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).problem, AmountProblem.aboveAvailable);
      ctrl.setAmount(null);
      await _settle();
      expect(repo.quotes, isEmpty);
      ctrl.setAmount(10000);
      await _settle();
      await _settle();
      expect((c.read(withdrawControllerProvider) as WithdrawReady).canConfirm, isTrue);
      ctrl.setMax();
      await _settle();
      await _settle();
      expect((c.read(withdrawControllerProvider) as WithdrawReady).amount, 12400);
      expect(repo.quoteBindings, [(10000, _method, 1), (12400, _method, 1)]);
    });

    test('fast typing quotes only the last amount; a failed quote can be retried', () async {
      final repo = _FakeWithdraw()..quoteFailure = const NetworkFailure();
      final c = _container([
        withdrawRepositoryProvider.overrideWithValue(repo),
        withdrawControllerProvider.overrideWith(() => WithdrawController(quoteDelay: const Duration(milliseconds: 20))),
      ]);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawControllerProvider.notifier)
        ..setAmount(10000)
        ..setAmount(11000)
        ..setAmount(12000);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(repo.quotes, [12000]);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).quote, isA<QuoteFailed>());
      repo.quoteFailure = null;
      await ctrl.retryQuote();
      expect((c.read(withdrawControllerProvider) as WithdrawReady).quote, isA<QuoteLoaded>());
    });

    test('maximum policy bounds both validation and Max when the balance is larger', () async {
      final repo = _FakeWithdraw()
        ..opts = WithdrawOptions(
          availablePaise: 2000000,
          minimumPaise: 10000,
          maximumPaise: 1000000,
          destination: _upi,
          serverTime: _clock,
        );
      final c = make(repo);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawControllerProvider.notifier);
      ctrl.setAmount(1000001);
      final tooMuch = c.read(withdrawControllerProvider) as WithdrawReady;
      expect(tooMuch.problem, AmountProblem.aboveMaximum);
      expect(tooMuch.canConfirm, isFalse);
      await _settle();
      expect(repo.quotes, isEmpty);
      ctrl.setMax();
      await _settle();
      await _settle();
      final capped = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((capped.amount, capped.options.maximumAvailablePaise, capped.canConfirm), (1000000, 1000000, true));
      expect(repo.quotes, [1000000]);
    });

    test('prepare freezes the exact quote/key before OTP and ignores edits and competing confirmation', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw()..intentGate = Completer<String>();
      final c = await ready(repo, keys: ['frozen-key'], attempts: attempts);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      final preparing = ctrl.prepareConfirmation();
      await _settle();
      final frozen = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((frozen.confirming, frozen.canEdit, frozen.recoveryPending), (true, false, true));
      expect(Json.of(jsonDecode(attempts.values[_account]!)).boolean('post_started'), isFalse);
      ctrl.setAmount(11000);
      ctrl.setMax();
      await ctrl.retryQuote();
      expect(await ctrl.prepareConfirmation(), isNull);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).amount, 10000);
      expect(repo.quotes, [10000]);
      repo.intentGate!.complete('intent-frozen');
      final confirmation = await preparing;
      expect(
        (confirmation!.intentId, confirmation.quoteId, confirmation.requestKey),
        ('intent-frozen', 'quote-10000', 'frozen-key'),
      );
      expect(repo.intents, [('quote-10000', 'frozen-key')]);
      repo.onCreate = () {
        final persisted = Json.of(jsonDecode(attempts.values[_account]!));
        expect(persisted.boolean('post_started'), isTrue, reason: 'durable barrier precedes the final POST');
        expect(persisted.str('request_key'), 'frozen-key');
      };
      await ctrl.submit('token-for-frozen-intent');
      expect(repo.creates.single, ('quote-10000', 'token-for-frozen-intent', 'frozen-key'));
      expect(c.read(withdrawControllerProvider), isA<WithdrawRequested>());
    });

    test('cancelling OTP keeps the original durable identity and locks amount edits', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw();
      final c = await ready(repo, keys: ['one-key'], attempts: attempts);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      final first = await ctrl.prepareConfirmation();
      ctrl.cancelConfirmation();
      final value = attempts.values[_account];
      expect(value, contains('"request_key":"one-key"'));
      expect(value, isNot(contains('step_up_token')));
      expect(value, isNot(contains('482915')));
      ctrl.setAmount(12000);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).amount, 10000);
      final second = await ctrl.prepareConfirmation();
      expect((second!.quoteId, second.requestKey), (first!.quoteId, first.requestKey));
      expect(attempts.values[_account], isNotNull);
    });

    for (final failure in <AppFailure>[
      const NetworkFailure(),
      const ApiFailure(status: 409, code: 'WITHDRAWAL_QUOTE_EXPIRED'),
    ]) {
      test('failed preparation can be retired because a final POST was never dispatched: $failure', () async {
        final attempts = _Attempts();
        final repo = _FakeWithdraw()..intentFailure = failure;
        final c = await ready(repo, keys: ['abandoned-key', 'fresh-key'], attempts: attempts);
        final ctrl = c.read(withdrawControllerProvider.notifier);
        expect(await ctrl.prepareConfirmation(), isNull);
        expect(Json.of(jsonDecode(attempts.values[_account]!)).boolean('post_started'), isFalse);
        final lookups = repo.finds.length;
        await ctrl.recoverPending();
        expect(repo.finds.length, lookups, reason: 'no final POST could have created a withdrawal');
        expect(attempts.values[_account], isNull);
        expect((c.read(withdrawControllerProvider) as WithdrawReady).canEdit, isTrue);
        repo.intentFailure = null;
        ctrl.setAmount(10001);
        await _settle();
        await _settle();
        expect((await ctrl.prepareConfirmation())!.requestKey, 'fresh-key');
        expect(repo.creates, isEmpty);
      });
    }

    test('a crash after an expired unposted intent clears it; legacy unknown dispatch remains conservative', () async {
      for (final posted in [false, null]) {
        final attempts = _Attempts();
        attempts.values[_account] = jsonEncode({
          'schema': 1,
          'quote': {..._quoteFor(10000).toJson(), 'expires_at': '2020-01-01T00:00:00Z'},
          'request_key': 'interrupted-key',
          'intent_id': 'expired-preparation',
          'post_started': ?posted,
        });
        final repo = _FakeWithdraw();
        final c = make(repo, attempts: attempts);
        c.listen(withdrawControllerProvider, (_, _) {});
        await _settle();
        final state = c.read(withdrawControllerProvider) as WithdrawReady;
        expect(state.recoveryPending, posted == null);
        expect(state.canEdit, posted == false);
        expect(repo.finds, posted == false ? isEmpty : ['interrupted-key']);
        expect(attempts.values[_account] == null, posted == false);
      }
    });

    test('a failed durable dispatch marker prevents the final POST', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw();
      final c = await ready(repo, attempts: attempts);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.prepareConfirmation();
      attempts.failDispatchWrite = true;
      await ctrl.submit('proof-token');
      expect(repo.creates, isEmpty);
      expect(Json.of(jsonDecode(attempts.values[_account]!)).boolean('post_started'), isFalse);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).submitFailed, isTrue);
    });

    test('a lost answer survives a new controller; unresolved null never replaces its key', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw()..createFailure = const NetworkFailure();
      // The real key generator: every new 34 would make a new key.
      final first = make(repo, keys: ['first-key'], attempts: attempts);
      final sub = first.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      first.read(withdrawControllerProvider.notifier).setAmount(10000);
      await _settle();
      await _settle();
      await first.read(withdrawControllerProvider.notifier).prepareConfirmation();
      await first.read(withdrawControllerProvider.notifier).submit('tok-1');
      sub.close();
      await first.pump();
      // A new 34 (autoDispose) each time, with its own fresh key on offer.
      final second = make(repo, keys: ['unused-new-key'], attempts: attempts);
      second.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final restored = second.read(withdrawControllerProvider) as WithdrawReady;
      expect((restored.recoveryPending, restored.amount, restored.canEdit), (true, 10000, false));
      expect(attempts.values[_account], contains('"request_key":"first-key"'));
      final ctrl = second.read(withdrawControllerProvider.notifier);
      await ctrl.recoverPending();
      final confirmation = await ctrl.prepareConfirmation();
      expect(confirmation!.requestKey, 'first-key');
      repo.createFailure = null;
      await ctrl.submit('tok-2');
      expect(repo.creates.map((e) => e.$3), ['first-key', 'first-key']);
      expect(second.read(withdrawControllerProvider), isA<WithdrawRequested>());
      expect(attempts.values[_account], isNull);
    });

    for (final failure in <AppFailure>[
      const ApiFailure(status: 401, code: 'STEP_UP_REQUIRED'),
      const ApiFailure(status: 403, code: 'STEP_UP_INVALID'),
      const ApiFailure(status: 429, code: 'RATE_LIMITED'),
      const ApiFailure(status: 409, code: 'INSUFFICIENT_BALANCE'),
      const ApiFailure(status: 500, code: 'INTERNAL'),
      const NetworkFailure(),
    ]) {
      test('uncertain/auth/rate failure preserves request identity: $failure', () async {
        final attempts = _Attempts();
        final repo = _FakeWithdraw()..createFailure = failure;
        final c = await ready(repo, keys: ['kept-key'], attempts: attempts);
        final ctrl = c.read(withdrawControllerProvider.notifier);
        await ctrl.prepareConfirmation();
        await ctrl.submit('tok');
        final s = c.read(withdrawControllerProvider) as WithdrawReady;
        expect((s.recoveryPending, s.submitFailed, s.canEdit), (true, true, false));
        expect(attempts.values[_account], contains('"request_key":"kept-key"'));
        final retried = await ctrl.prepareConfirmation();
        expect(retried!.requestKey, 'kept-key');
        expect(repo.intents.map((entry) => entry.$2), ['kept-key', 'kept-key']);
      });
    }

    test('only fenced definitive absence clears an uncertain final POST and permits a new key', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw()..createFailure = const NetworkFailure();
      final c = await ready(repo, keys: ['old-key', 'new-key'], attempts: attempts);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.prepareConfirmation();
      await ctrl.submit('uncertain-token');
      expect(Json.of(jsonDecode(attempts.values[_account]!)).boolean('post_started'), isTrue);
      repo.findFailure = const ApiFailure(
        status: 409,
        code: 'WITHDRAWAL_NOT_CREATED',
        details: {'definitive_absent': true},
      );
      await ctrl.recoverPending();
      expect(attempts.values[_account], isNull);
      final cleared = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((cleared.recoveryPending, cleared.amount, cleared.canEdit), (false, null, true));
      repo.findFailure = null;
      ctrl.setAmount(10001);
      await _settle();
      await _settle();
      expect((await ctrl.prepareConfirmation())!.requestKey, 'new-key');
    });

    test('an accepted result is recovered before blocked KYC or another OTP', () async {
      final attempts = _Attempts();
      final repo = _FakeWithdraw()
        ..createFailure = const NetworkFailure()
        ..commitBeforeFailure = true;
      final c = await ready(repo, keys: ['accepted-key'], attempts: attempts);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.prepareConfirmation();
      await ctrl.submit('tok');
      repo.kyc = KycStatus.rejected;
      final kycReads = repo.kycReads;
      await ctrl.recoverPending();
      expect(c.read(withdrawControllerProvider), isA<WithdrawRequested>());
      expect(repo.kycReads, kycReads);
      expect(repo.creates.length, 1);
      expect(attempts.values[_account], isNull);
    });

    test('server KYC refusal blocks; a balance refusal retains the old identity for recovery', () async {
      final repo = _FakeWithdraw()..createFailure = const ApiFailure(status: 403, code: 'KYC_NOT_VERIFIED');
      final c = await ready(repo);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.prepareConfirmation();
      await ctrl.submit('tok');
      expect(c.read(withdrawControllerProvider), isA<WithdrawBlocked>());

      final repo2 = _FakeWithdraw()..createFailure = const ApiFailure(status: 409, code: 'INSUFFICIENT_BALANCE');
      final c2 = await ready(repo2);
      final ctrl2 = c2.read(withdrawControllerProvider.notifier);
      await ctrl2.prepareConfirmation();
      await ctrl2.submit('tok');
      repo2.opts = WithdrawOptions(availablePaise: 8000, minimumPaise: 10000, destination: _upi, serverTime: _clock);
      await ctrl2.recoverPending();
      final s = c2.read(withdrawControllerProvider) as WithdrawReady;
      expect((s.options.availablePaise, s.problem, s.recoveryPending), (8000, AmountProblem.aboveAvailable, true));
    });

    test('a second submit while one runs is ignored', () async {
      final repo = _FakeWithdraw()..createGate = Completer<RequestedWithdrawal>();
      final c = await ready(repo);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.prepareConfirmation();
      final first = ctrl.submit('a');
      final second = ctrl.submit('b');
      await _settle();
      expect(repo.creates.length, 1);
      repo.createGate!.complete(_requested(10000));
      await Future.wait([first, second]);
      expect(repo.creates.length, 1);
    });

    test('account switch fences an in-flight creation and never clears the old durable attempt', () async {
      final attempts = _Attempts();
      final old = _FakeWithdraw()..createGate = Completer<RequestedWithdrawal>();
      final next = _FakeWithdraw();
      final c = make(
        old,
        keys: ['account-a-key'],
        attempts: attempts,
        overrides: [
          withdrawRepositoryProvider.overrideWith((ref) => ref.watch(chatAccountProvider) == _account ? old : next),
        ],
      );
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawControllerProvider.notifier);
      ctrl.setAmount(10000);
      await _settle();
      await _settle();
      await ctrl.prepareConfirmation();
      final submitting = ctrl.submit('old-account-token');
      await _settle();
      c.read(_testAccountProvider.notifier).use(_otherAccount);
      await _settle();
      final switched = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((switched.amount, switched.recoveryPending), (null, false));
      old.createGate!.complete(_requested(10000, id: 'OLD-ACCOUNT'));
      await submitting;
      expect(c.read(withdrawControllerProvider), isA<WithdrawReady>());
      expect(next.creates, isEmpty);
      expect(attempts.values[_account], isNotNull);
      expect(attempts.values[_otherAccount], isNull);
    });
  });

  group('WithdrawalHistoryController', () {
    test('loads, pages, and keeps the list when a page fails', () async {
      final repo = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.requested)], nextCursor: 'c2')
        ..pages['c2'] = WithdrawalPage(items: [_wd('B', WithdrawalStatus.completed)], nextCursor: null);
      final c = _container([withdrawalHistoryRepositoryProvider.overrideWithValue(repo)]);
      c.listen(withdrawalHistoryControllerProvider, (_, _) {});
      expect(c.read(withdrawalHistoryControllerProvider), isA<WdHistoryLoading>());
      await _settle();
      final ctrl = c.read(withdrawalHistoryControllerProvider.notifier);
      repo.pageFailure = const NetworkFailure();
      await ctrl.loadMore();
      expect((c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items.length, 1);
      repo.pageFailure = null;
      await Future.wait([ctrl.loadMore(), ctrl.loadMore()]);
      final s = c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded;
      expect(s.items.map((w) => w.reference), ['A', 'B']);
      expect(s.nextCursor, isNull);
      expect(
        repo.cursors.where((x) => x == 'c2').length,
        2,
        reason: 'one failed, one passed; the parallel call was dropped',
      );
      await ctrl.loadMore();
      expect(repo.cursors.length, 3, reason: 'no request past the last page');
    });

    test('a failed load is the error state; a failed refresh keeps the list', () async {
      final repo = _FakeHistory()
        ..failure = const NetworkFailure()
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.requested)], nextCursor: null);
      final c = _container([withdrawalHistoryRepositoryProvider.overrideWithValue(repo)]);
      c.listen(withdrawalHistoryControllerProvider, (_, _) {});
      await _settle();
      expect(c.read(withdrawalHistoryControllerProvider), isA<WdHistoryFailed>());
      repo.failure = null;
      await c.read(withdrawalHistoryControllerProvider.notifier).retry();
      repo.failure = const NetworkFailure();
      await c.read(withdrawalHistoryControllerProvider.notifier).refresh();
      expect((c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items.length, 1);
    });

    test('refresh drops an older page, blocks competing pagination and deduplicates the next page', () async {
      final repo = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.requested)], nextCursor: 'c2')
        ..gates['c2'] = Completer<WithdrawalPage>();
      final c = _container([withdrawalHistoryRepositoryProvider.overrideWithValue(repo)]);
      c.listen(withdrawalHistoryControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawalHistoryControllerProvider.notifier);
      final oldPage = ctrl.loadMore();
      repo.gates[null] = Completer<WithdrawalPage>();
      final refreshing = ctrl.refresh();
      await ctrl.loadMore();
      expect(repo.cursors, [null, 'c2', null]);
      repo.gates[null]!.complete(WithdrawalPage(items: [_wd('A', WithdrawalStatus.completed)], nextCursor: 'c3'));
      await refreshing;
      repo.gates['c2']!.complete(WithdrawalPage(items: [_wd('STALE', WithdrawalStatus.requested)], nextCursor: null));
      await oldPage;
      expect((c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items.map((row) => row.id), ['A']);
      repo.pages['c3'] = WithdrawalPage(
        items: [_wd('A', WithdrawalStatus.requested), _wd('B', WithdrawalStatus.queued)],
        nextCursor: null,
      );
      await ctrl.loadMore();
      final rows = (c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items;
      expect(rows.map((row) => row.id), ['A', 'B']);
      expect(rows.first.status, WithdrawalStatus.completed);
    });

    test('owned detail refresh survives pagination; an account switch fences old pages and details', () async {
      final old = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.requested)], nextCursor: 'c2')
        ..gates['c2'] = Completer<WithdrawalPage>()
        ..details['A'] = _wd('A', WithdrawalStatus.completed);
      final next = _FakeHistory()..pages[null] = const WithdrawalPage(items: [], nextCursor: null);
      final c = _container([
        withdrawalHistoryRepositoryProvider.overrideWith(
          (ref) => ref.watch(chatAccountProvider) == _account ? old : next,
        ),
      ]);
      c.listen(withdrawalHistoryControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawalHistoryControllerProvider.notifier);
      final more = ctrl.loadMore();
      expect((await ctrl.detail('A')).status, WithdrawalStatus.completed);
      old.gates['c2']!.complete(WithdrawalPage(items: [_wd('B', WithdrawalStatus.processing)], nextCursor: null));
      await more;
      expect(
        (c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items.first.status,
        WithdrawalStatus.completed,
      );
      old.detailGate = Completer<Withdrawal>();
      final detail = ctrl.detail('A');
      final rejected = expectLater(detail, throwsA(isA<CancelledFailure>()));
      c.read(_testAccountProvider.notifier).use(_otherAccount);
      await _settle();
      old.detailGate!.complete(_wd('A', WithdrawalStatus.reversed));
      await rejected;
      expect((c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items, isEmpty);
    });
  });

  // ------------------------------------------------------------------ widgets

  group('34 and 34.1 widgets', () {
    testWidgets('a deep link to 34 with KYC not verified shows only the blocked state; Go to KYC opens 51', (t) async {
      _phone(t);
      await loadAppFonts();
      final repo = _FakeWithdraw()..kyc = KycStatus.inReview;
      final router = _router('/screen/34.1', {
        '34': (p) => WithdrawScreen(params: p),
        '34.1': (p) => WithdrawScreen(params: p),
      });
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await t.pumpAndSettle();
      expect(find.text('Complete KYC to withdraw'), findsOneWidget);
      expect(find.text('Confirm Withdrawal'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      await t.tap(find.text('Go to KYC status'));
      await t.pumpAndSettle();
      expect(find.text('screen 51'), findsOneWidget);
      // 51 is pushed above 34 (it used to replace the stack, so 51's back had nothing to pop).
      expect(router.canPop(), isTrue);
      final reads = repo.kycReads;
      repo.kyc = KycStatus.verified;
      router.pop();
      await t.pumpAndSettle();
      expect(repo.kycReads, reads + 1, reason: 'back on 34 checks KYC again');
      expect(find.text('Confirm Withdrawal'), findsOneWidget);
    });

    testWidgets('type, confirm, pass the step-up and see Requested; View withdrawal opens 35', (t) async {
      _phone(t);
      await loadAppFonts();
      final repo = _FakeWithdraw();
      final stepUp = _FakeStepUp();
      final router = _router('/screen/34', {'34': (p) => WithdrawScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(repo),
          intentStepUpApiProvider.overrideWith((ref, action) {
            expect(action.purpose, StepUpPurpose.withdrawal);
            expect(action.intentId, 'intent-${repo.intents.single.$2}');
            return stepUp;
          }),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '100.00');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('100.00'), findsOneWidget);
      expect(find.text('₹100.00'), findsAtLeastNWidgets(2));
      expect(find.text('UPI ••• 1234'), findsOneWidget);
      expect(find.text('Withdrawal amount'), findsOneWidget);
      expect(find.text('Platform fee'), findsOneWidget);
      expect(find.text('TDS'), findsOneWidget);
      expect(find.text('GST'), findsOneWidget);
      expect(find.text('₹0.00'), findsNWidgets(3));
      expect(find.text('TDS and GST deductions are disabled while the tax policy is under review.'), findsOneWidget);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();

      await t.ensureVisible(find.text('Confirm Withdrawal'));
      await t.tap(find.text('Confirm Withdrawal'));
      // The frozen confirmation keeps a spinner behind the modal until OTP completes.
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Confirm it’s you'), findsOneWidget);
      expect(find.text('Resend code in 0:42'), findsOneWidget);
      await t.enterText(find.bySemanticsLabel('Verification code'), '482915');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();

      expect(stepUp.codes, ['482915']);
      expect(repo.creates.single.$1, 'quote-10000');
      expect(repo.creates.single.$2, 'step-up-token');
      expect(find.text('Withdrawal requested'), findsOneWidget);
      expect(find.textContaining('₹100.00 to UPI ••• 1234'), findsOneWidget);
      await t.tap(find.text('View withdrawal'));
      await t.pumpAndSettle();
      expect(find.text('screen 35'), findsOneWidget);
    });

    testWidgets('rupee minimum rejects 99.99, accepts 100.01 and Max fills 124.00', (t) async {
      _phone(t);
      await loadAppFonts();
      final repo = _FakeWithdraw();
      final router = _router('/screen/34', {'34': (p) => WithdrawScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '99.99');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(repo.quotes, isEmpty);
      expect(find.textContaining('₹100.00'), findsWidgets);
      await t.enterText(find.byType(TextField), '100.01');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(repo.quotes, [10001]);
      await t.ensureVisible(find.text('Max'));
      await t.tap(find.text('Max'));
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '124.00');
      expect(repo.quotes.last, 12400);
    });

    testWidgets('offline: the banner shows and Confirm stays off', (t) async {
      _phone(t);
      await loadAppFonts();
      final router = _router('/screen/34', {'34': (p) => WithdrawScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(_FakeWithdraw()),
          onlineProvider.overrideWith((ref) => Stream.value(false)),
        ]),
      );
      await t.pumpAndSettle();
      expect(find.text("You're offline. Connect to request a cash out."), findsOneWidget);
      await t.enterText(find.byType(TextField), '100.00');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      final button = t.widget<DilkiButton>(find.widgetWithText(DilkiButton, 'Confirm Withdrawal'));
      expect(button.onPressed, isNull);
    });

    testWidgets('Max is capped to the server maximum even when earnings are larger', (t) async {
      _phone(t);
      await loadAppFonts();
      final repo = _FakeWithdraw()
        ..opts = WithdrawOptions(
          availablePaise: 2000000,
          minimumPaise: 10000,
          maximumPaise: 1000000,
          destination: _upi,
          serverTime: _clock,
        );
      final router = _router('/screen/34', {'34': (p) => WithdrawScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Max'));
      await t.tap(find.text('Max'));
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '10,000.00');
      expect(repo.quotes, [1000000]);
    });

    testWidgets('blocked KYC keeps original-key recovery available and can recover without another OTP', (t) async {
      _phone(t);
      await loadAppFonts();
      final attempts = _Attempts();
      attempts.values[_account] = jsonEncode({
        'schema': 1,
        'quote': _quoteFor(10000).toJson(),
        'request_key': 'blocked-key',
        'intent_id': 'blocked-intent',
        'post_started': true,
      });
      final repo = _FakeWithdraw()..kyc = KycStatus.rejected;
      final router = _router('/screen/34', {'34': (p) => WithdrawScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          intentStepUpApiProvider.overrideWith((ref, action) => throw StateError('Recovery must not send another OTP')),
        ], attempts: attempts),
      );
      await t.pumpAndSettle();
      expect(find.text('Complete KYC to withdraw'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(repo.finds, ['blocked-key']);
      final kycReads = repo.kycReads;
      repo.accepted['blocked-key'] = _requested(10000);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Withdrawal requested'), findsOneWidget);
      expect(repo.finds, ['blocked-key', 'blocked-key']);
      expect(repo.kycReads, kycReads);
      expect(repo.creates, isEmpty);
      expect(attempts.values[_account], isNull);
    });

    Future<Completer<String?>> openSheet(WidgetTester t, StepUpApi api, {BiometricStepUp? biometric}) async {
      _phone(t);
      await loadAppFonts();
      final result = Completer<String?>();
      await t.pumpWidget(
        ProviderScope(
          overrides: _scoped([], _Attempts()),
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => result.complete(showStepUp(context, api: api, biometric: biometric)),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      return result;
    }

    testWidgets('step-up: a wrong code shows the tries left and clears when typing again', (t) async {
      final api = _FakeStepUp(verifyFailure: const ApiFailure(status: 400, code: 'AUTH_OTP_INVALID', attemptsLeft: 2));
      await openSheet(t, api);
      await t.enterText(find.bySemanticsLabel('Verification code'), '000000');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(find.text('That code is wrong. 2 tries left.'), findsOneWidget);
      await t.enterText(find.bySemanticsLabel('Verification code'), '00000');
      await t.pump();
      expect(find.textContaining('That code is wrong'), findsNothing);
    });

    testWidgets('step-up: locked disables Confirm; a failed send offers Try again', (t) async {
      final api = _FakeStepUp(sendFailure: const NetworkFailure());
      await openSheet(t, api);
      expect(find.text("We couldn't send a code."), findsOneWidget);
      api.sendFailure = null;
      api.verifyFailure = const ApiFailure(status: 429, code: 'AUTH_OTP_LOCKED');
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(api.sends, 2);
      await t.enterText(find.bySemanticsLabel('Verification code'), '482915');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(find.text('Too many tries. Try again later.'), findsOneWidget);
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(api.codes.length, 1, reason: 'Confirm is off while locked');
    });

    testWidgets('step-up: biometric passes without a code; a cancel falls back to the code', (t) async {
      final api = _FakeStepUp();
      final ok = _FakeBiometric('bio-token');
      await openSheet(t, api, biometric: ok);
      expect(ok.calls, 1);
      expect(api.sends, 0);
      expect(find.text('Confirm it’s you'), findsNothing);

      final api2 = _FakeStepUp();
      await openSheet(t, api2, biometric: _FakeBiometric(null));
      expect(api2.sends, 1);
      expect(find.text('Resend code in 0:42'), findsOneWidget);
    });

    testWidgets('step-up: the resend link appears after the wait and sends a new code', (t) async {
      final api = _FakeStepUp();
      await openSheet(t, api);
      await t.pump(const Duration(seconds: 43));
      expect(find.text('Resend code'), findsOneWidget);
      await t.tap(find.text('Resend code'));
      await t.pumpAndSettle();
      expect(api.sends, 2);
      expect(find.text('Resend code in 0:42'), findsOneWidget);
    });

    testWidgets('step-up: account switch closes the sheet and a late verified token cannot pop another route', (
      t,
    ) async {
      final api = _BoundStepUp()..verifyGate = Completer<String>();
      addTearDown(api.dispose);
      final result = await openSheet(t, api);
      await t.enterText(find.bySemanticsLabel('Verification code'), '482915');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pump();
      final container = ProviderScope.containerOf(t.element(find.byType(StepUpSheet)), listen: false);
      container.read(_testAccountProvider.notifier).use(_otherAccount);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(await result.future, isNull);
      expect(find.text('open'), findsOneWidget);
      api.verifyGate!.complete('stale-old-account-token');
      await t.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(find.text('Confirm it’s you'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('35 widgets', () {
    Future<void> pumpHistory(WidgetTester t, _FakeHistory repo, {bool online = true}) async {
      _phone(t);
      await loadAppFonts();
      final router = _router('/screen/35', {'35': (p) => WithdrawalHistoryScreen(params: p)});
      await t.pumpWidget(
        _app(router, [
          withdrawalHistoryRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(online)),
        ]),
      );
      await t.pumpAndSettle();
    }

    testWidgets('rows show the status; a failed row opens the sheet with the reason and refund', (t) async {
      final repo = _FakeHistory()
        ..pages[null] = WithdrawalPage(
          items: [
            _wd('WD-1', WithdrawalStatus.completed, receipt: 'https://dilki.in/r.pdf'),
            _wd('WD-2', WithdrawalStatus.failed, reason: 'The bank rejected this payout.'),
          ],
          nextCursor: null,
        );
      await pumpHistory(t, repo);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Failed'), findsOneWidget);
      await t.tap(find.bySemanticsLabel(RegExp('₹6,000.00, 2 Sep 2026, Failed')).last);
      await t.pumpAndSettle();
      expect(find.text('Withdrawal details'), findsOneWidget);
      expect(find.text('Funds were released or returned to your earnings.'), findsOneWidget);
      expect(find.textContaining('diamonds'), findsNothing);
      expect(find.text('Download receipt'), findsNothing);
    });

    testWidgets('empty, error with Try again, and offline', (t) async {
      final repo = _FakeHistory()..pages[null] = const WithdrawalPage(items: [], nextCursor: null);
      await pumpHistory(t, repo);
      expect(find.text('No withdrawals yet.'), findsOneWidget);

      final failing = _FakeHistory()..failure = const NetworkFailure();
      await pumpHistory(t, failing);
      expect(find.text("Couldn't load withdrawals"), findsOneWidget);
      failing
        ..failure = null
        ..pages[null] = WithdrawalPage(items: [_wd('WD-9', WithdrawalStatus.requested)], nextCursor: null);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);

      final offline = _FakeHistory()..failure = const NetworkFailure();
      await pumpHistory(t, offline, online: false);
      expect(find.text("You're offline"), findsOneWidget);

      final stale = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('WD-9', WithdrawalStatus.requested)], nextCursor: null);
      await pumpHistory(t, stale, online: false);
      expect(find.text("You're offline. This list may be out of date."), findsOneWidget);
    });
  });
}
