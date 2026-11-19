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
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:frndu_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:frndu_mobile/features/payouts/history/withdrawal_history_screen.dart';
import 'package:frndu_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:frndu_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:frndu_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:frndu_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:frndu_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:frndu_mobile/features/payouts/withdraw/withdraw_screen.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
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

const _upi = PayoutDestination(type: PayoutMethodType.upi, maskedAccount: '••• 1234');
const _options = WithdrawOptions(availableDiamonds: 12400, minimumDiamonds: 5000, destination: _upi);
WithdrawQuote _quoteFor(int amount) => WithdrawQuote(
  amountDiamonds: amount,
  fiatAmount: Money(amountMinor: (amount * 0.7).round(), currency: 'USD'),
  fee: const Money(amountMinor: 100, currency: 'USD'),
  net: Money(amountMinor: (amount * 0.7).round() - 100, currency: 'USD'),
);

class _FakeWithdraw implements WithdrawRepository {
  KycStatus kyc = KycStatus.verified;
  AppFailure? kycFailure;
  AppFailure? quoteFailure;
  AppFailure? createFailure;
  WithdrawOptions opts = _options;
  final quotes = <int>[];
  final creates = <(int, String, String)>[];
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
  Future<WithdrawQuote> quote(int amountDiamonds) async {
    quotes.add(amountDiamonds);
    if (quoteFailure != null) throw quoteFailure!;
    return _quoteFor(amountDiamonds);
  }

  @override
  Future<RequestedWithdrawal> create(
    int amountDiamonds, {
    required String stepUpToken,
    required String idempotencyKey,
  }) async {
    creates.add((amountDiamonds, stepUpToken, idempotencyKey));
    if (createFailure != null) throw createFailure!;
    return RequestedWithdrawal(
      id: 'WD-1',
      net: Money(amountMinor: (amountDiamonds * 0.7).round() - 100, currency: 'USD'),
      destination: _upi,
    );
  }
}

class _FakeStepUp implements StepUpApi {
  _FakeStepUp({this.sendFailure, this.verifyFailure});

  AppFailure? sendFailure;
  AppFailure? verifyFailure;
  var sends = 0;
  final codes = <String>[];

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
    return 'step-up-token';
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

Withdrawal _wd(String ref, WithdrawalStatus status, {String? reason, String? receipt}) => Withdrawal(
  id: ref,
  reference: ref,
  amountDiamonds: 6000,
  createdAt: DateTime.utc(2026, 9, 2, 12),
  status: status,
  payout: const Money(amountMinor: 4100, currency: 'USD'),
  destination: _upi,
  failureReason: reason,
  receiptUrl: receipt,
);

class _FakeHistory implements WithdrawalHistoryRepository {
  final pages = <String?, WithdrawalPage>{};
  AppFailure? failure;
  AppFailure? pageFailure;
  final cursors = <String?>[];

  @override
  Future<WithdrawalPage> list({String? cursor}) async {
    cursors.add(cursor);
    if (cursor == null && failure != null) throw failure!;
    if (cursor != null && pageFailure != null) throw pageFailure!;
    return pages[cursor]!;
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

ProviderContainer _container(List<Override> overrides) {
  final c = ProviderContainer(overrides: overrides);
  addTearDown(c.dispose);
  return c;
}

Map<String, Object?> _historyItem({String status = 'COMPLETED', Map<String, Object?> extra = const {}}) => {
  'id': 'W-1',
  'reference': 'WD-1',
  'amount_diamonds': 6000,
  'created_at': '2026-09-02T06:30:00Z',
  'status': status,
  'payout': {'amount_minor': 4100, 'currency': 'USD'},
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

Widget _app(GoRouter router, List<Override> overrides) => ProviderScope(
  // A new scope per pump, so a test that pumps twice starts from fresh providers.
  key: UniqueKey(),
  overrides: overrides,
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
  // ------------------------------------------------------------------ JSON mapping

  group('withdraw JSON', () {
    test('options, quote and create map the server shapes and send the headers', () async {
      final options = _Server(200, {
        'available_diamonds': 12400,
        'minimum_diamonds': 5000,
        'destination': {'method_type': 'BANK', 'masked_account': '••• 4521'},
      });
      final o = await WithdrawRemote(_dio(options)).options();
      expect(options.last!.path, '/host/withdrawals/options');
      expect((o.availableDiamonds, o.minimumDiamonds, o.destination.type), (12400, 5000, PayoutMethodType.bank));

      final quote = _Server(200, {
        'quote': {
          'amount_diamonds': 10000,
          'fiat_amount': {'amount_minor': 7000, 'currency': 'USD'},
          'fee': {'amount_minor': 100, 'currency': 'USD'},
          'net': {'amount_minor': 6900, 'currency': 'USD'},
        },
      });
      final q = await WithdrawRemote(_dio(quote)).quote(10000);
      expect(quote.last!.queryParameters, {'amount_diamonds': '10000'});
      expect(q.net.amountMinor, 6900);

      final create = _Server(201, {
        'withdrawal': {
          'id': 'WD-30215',
          'net': {'amount_minor': 6900, 'currency': 'USD'},
          'destination': {'method_type': 'UPI', 'masked_account': '••• 1234'},
        },
      });
      final w = await WithdrawRemote(_dio(create)).create(10000, stepUpToken: 'tok', idempotencyKey: 'key-1');
      expect(create.last!.path, '/host/withdrawals');
      expect(create.last!.headers['X-Step-Up-Token'], 'tok');
      expect(create.last!.headers['Idempotency-Key'], 'key-1');
      expect(create.last!.data, {'amount_diamonds': 10000});
      expect(w.id, 'WD-30215');
    });

    test('an unknown KYC status, a negative balance or an empty account is a ContractFailure', () async {
      await expectLater(
        WithdrawRemote(_dio(_Server(200, {'status': 'PAUSED'}))).kycStatus(),
        throwsA(isA<ContractFailure>()),
      );
      await expectLater(
        WithdrawRemote(
          _dio(
            _Server(200, {
              'available_diamonds': -1,
              'minimum_diamonds': 5000,
              'destination': {'method_type': 'UPI', 'masked_account': '••• 1'},
            }),
          ),
        ).options(),
        throwsA(isA<ContractFailure>()),
      );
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

    test('an API error is an ApiFailure with its code', () async {
      await expectLater(
        WithdrawRemote(
          _dio(
            _Server(403, {
              'error': {'code': 'KYC_NOT_VERIFIED', 'message': 'x'},
            }),
          ),
        ).create(1, stepUpToken: 't', idempotencyKey: 'k'),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'KYC_NOT_VERIFIED')),
      );
    });
  });

  group('step-up JSON', () {
    test('send and verify carry the purpose and map the challenge and token', () async {
      final send = _Server(200, {
        'challenge': {
          'challenge_id': 'SU-1',
          'masked_destination': '+91 98765 43210',
          'code_length': 6,
          'resend_after_seconds': 42,
        },
      });
      final c = await StepUpRemote(_dio(send), StepUpPurpose.accountDeletion).send();
      expect(send.last!.path, '/auth/step-up/send');
      expect(send.last!.data, {'purpose': 'ACCOUNT_DELETION'});
      expect((c.id, c.codeLength, c.resendAfter), ('SU-1', 6, const Duration(seconds: 42)));

      final verify = _Server(200, {'step_up_token': 'tok'});
      expect(await StepUpRemote(_dio(verify), StepUpPurpose.withdrawal).verify('SU-1', '482915'), 'tok');
      expect(verify.last!.data, {'purpose': 'WITHDRAWAL', 'challenge_id': 'SU-1', 'code': '482915'});
    });

    test('a code length out of 4..8, a negative wait or an empty token is a ContractFailure', () async {
      Map<String, Object?> ch(int len, int wait) => {
        'challenge_id': 'x',
        'masked_destination': 'y',
        'code_length': len,
        'resend_after_seconds': wait,
      };
      expect(() => StepUpChallenge.fromJson(Json.of(ch(3, 0))), throwsA(isA<ContractFailure>()));
      expect(() => StepUpChallenge.fromJson(Json.of(ch(9, 0))), throwsA(isA<ContractFailure>()));
      expect(() => StepUpChallenge.fromJson(Json.of(ch(6, -1))), throwsA(isA<ContractFailure>()));
      await expectLater(
        StepUpRemote(_dio(_Server(200, {'step_up_token': ''})), StepUpPurpose.withdrawal).verify('x', '1'),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('a wrong code is an ApiFailure with the tries left', () async {
      await expectLater(
        StepUpRemote(
          _dio(
            _Server(400, {
              'error': {'code': 'AUTH_OTP_INVALID', 'message': 'x', 'attempts_left': 2},
            }),
          ),
          StepUpPurpose.withdrawal,
        ).verify('SU-1', '000000'),
        throwsA(isA<ApiFailure>().having((f) => f.attemptsLeft, 'attemptsLeft', 2)),
      );
    });
  });

  group('history JSON', () {
    test('maps a page, keeps the reason only on FAILED and the receipt only on COMPLETED', () async {
      final server = _Server(200, {
        'items': [
          _historyItem(extra: {'receipt_url': 'https://frndu.app/r.pdf'}),
          _historyItem(status: 'FAILED', extra: {'failure_reason': 'The bank rejected this payout.'}),
          _historyItem(status: 'PENDING', extra: {'failure_reason': 'ignored', 'receipt_url': 'https://x.y/z'}),
        ],
        'next_cursor': 'wd-page-2',
      });
      final page = await WithdrawalHistoryRemote(_dio(server)).list(cursor: 'c1');
      expect(server.last!.queryParameters, {'cursor': 'c1'});
      expect(page.nextCursor, 'wd-page-2');
      expect(page.items[0].receiptUrl, 'https://frndu.app/r.pdf');
      expect(page.items[1].failureReason, 'The bank rejected this payout.');
      expect((page.items[2].failureReason, page.items[2].receiptUrl), (null, null));
    });

    test('no cursor param on the first page; an empty cursor is the last page', () async {
      final server = _Server(200, {'items': <Object>[], 'next_cursor': ''});
      final page = await WithdrawalHistoryRemote(_dio(server)).list();
      expect(server.last!.queryParameters, isEmpty);
      expect(page.nextCursor, isNull);
    });

    test('an unknown status, FAILED without a reason, a non-https receipt or no items is a ContractFailure', () {
      expect(() => Withdrawal.fromJson(Json.of(_historyItem(status: 'ON_HOLD'))), throwsA(isA<ContractFailure>()));
      expect(() => Withdrawal.fromJson(Json.of(_historyItem(status: 'FAILED'))), throwsA(isA<ContractFailure>()));
      expect(
        () => Withdrawal.fromJson(Json.of(_historyItem(extra: {'receipt_url': 'http://x.y/r.pdf'}))),
        throwsA(isA<ContractFailure>()),
      );
      expect(
        () => Withdrawal.fromJson(Json.of({..._historyItem(), 'created_at': null})),
        throwsA(isA<ContractFailure>()),
      );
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

  // ------------------------------------------------------------------ controllers

  group('WithdrawController', () {
    ProviderContainer make(_FakeWithdraw repo, {List<String>? keys}) {
      var n = 0;
      return _container([
        withdrawRepositoryProvider.overrideWithValue(repo),
        withdrawControllerProvider.overrideWith(
          () => WithdrawController(idempotencyKey: () => keys?[n++] ?? 'key-${n++}', quoteDelay: Duration.zero),
        ),
      ]);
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
      expect((s.options.availableDiamonds, s.amount), (12400, null));
      expect(s.quote, isA<QuoteNone>());
    });

    test('amount problems skip the quote; a valid amount is quoted after the pause', () async {
      final repo = _FakeWithdraw();
      final c = make(repo);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      final ctrl = c.read(withdrawControllerProvider.notifier);

      ctrl.setAmount(4999);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).problem, AmountProblem.belowMinimum);
      ctrl.setAmount(12401);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).problem, AmountProblem.aboveAvailable);
      ctrl.setAmount(null);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).canConfirm, isFalse);
      await _settle();
      expect(repo.quotes, isEmpty);

      ctrl.setMax();
      expect((c.read(withdrawControllerProvider) as WithdrawReady).quote, isA<QuoteLoading>());
      await _settle();
      await _settle();
      final s = c.read(withdrawControllerProvider) as WithdrawReady;
      expect((s.amount, s.canConfirm), (12400, true));
      expect(s.quote, isA<QuoteLoaded>());
      expect(repo.quotes, [12400]);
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
        ..setAmount(6000)
        ..setAmount(7000)
        ..setAmount(8000);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(repo.quotes, [8000]);
      expect((c.read(withdrawControllerProvider) as WithdrawReady).quote, isA<QuoteFailed>());
      repo.quoteFailure = null;
      await ctrl.retryQuote();
      expect((c.read(withdrawControllerProvider) as WithdrawReady).quote, isA<QuoteLoaded>());
    });

    Future<ProviderContainer> ready(_FakeWithdraw repo, {List<String>? keys}) async {
      final c = make(repo, keys: keys);
      c.listen(withdrawControllerProvider, (_, _) {});
      await _settle();
      c.read(withdrawControllerProvider.notifier).setAmount(10000);
      await _settle();
      await _settle();
      return c;
    }

    test('submit creates the withdrawal with the token; a retry after a failure reuses the key', () async {
      final repo = _FakeWithdraw()..createFailure = const NetworkFailure();
      final c = await ready(repo, keys: ['k1', 'k2']);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      await ctrl.submit('tok');
      expect((c.read(withdrawControllerProvider) as WithdrawReady).submitFailed, isTrue);
      repo.createFailure = null;
      await ctrl.submit('tok2');
      expect(c.read(withdrawControllerProvider), isA<WithdrawRequested>());
      expect(repo.creates.map((e) => e.$3), ['k1', 'k1']);
      expect(repo.creates.last.$2, 'tok2');
    });

    test('a lost answer keeps the key for the amount even after 34 is left; a 4xx refusal does not', () async {
      final repo = _FakeWithdraw()..createFailure = const NetworkFailure();
      var n = 0;
      final c = _container([
        withdrawRepositoryProvider.overrideWithValue(repo),
        // The real key generator: every new 34 would make a new key.
        withdrawControllerProvider.overrideWith(() => WithdrawController(quoteDelay: Duration.zero)),
      ]);
      Future<void> openAndSubmit() async {
        // A new 34 (autoDispose) each time, with its own fresh key on offer.
        c.invalidate(withdrawControllerProvider);
        final sub = c.listen(withdrawControllerProvider, (_, _) {});
        n++;
        await _settle();
        c.read(withdrawControllerProvider.notifier).setAmount(10000);
        await _settle();
        await _settle();
        await c.read(withdrawControllerProvider.notifier).submit('tok-$n');
        sub.close();
      }

      final keys = c.read(pendingWithdrawKeysProvider);
      expect(keys.keyFor(10000), isNull);
      await openAndSubmit();
      final kept = keys.keyFor(10000);
      expect(kept, isNotNull, reason: 'the withdrawal may exist');
      repo.createFailure = null;
      await openAndSubmit();
      expect(repo.creates.map((e) => e.$3), [kept, kept], reason: 'replayed, not paid twice');
      expect(keys.keyFor(10000), isNull);

      repo.createFailure = const ApiFailure(status: 403, code: 'STEP_UP_INVALID');
      await openAndSubmit();
      expect(keys.keyFor(10000), isNull, reason: 'refused: nothing was created');
    });

    test('a server KYC refusal blocks; a balance change reloads the limits', () async {
      final repo = _FakeWithdraw()..createFailure = const ApiFailure(status: 403, code: 'KYC_NOT_VERIFIED');
      final c = await ready(repo);
      await c.read(withdrawControllerProvider.notifier).submit('tok');
      expect(c.read(withdrawControllerProvider), isA<WithdrawBlocked>());

      final repo2 = _FakeWithdraw()..createFailure = const ApiFailure(status: 409, code: 'INSUFFICIENT_BALANCE');
      final c2 = await ready(repo2);
      repo2.opts = const WithdrawOptions(availableDiamonds: 8000, minimumDiamonds: 5000, destination: _upi);
      await c2.read(withdrawControllerProvider.notifier).submit('tok');
      final s = c2.read(withdrawControllerProvider) as WithdrawReady;
      expect((s.options.availableDiamonds, s.problem, s.submitting), (8000, AmountProblem.aboveAvailable, false));
    });

    test('a second submit while one runs is ignored', () async {
      final repo = _FakeWithdraw();
      final c = await ready(repo);
      final ctrl = c.read(withdrawControllerProvider.notifier);
      final first = ctrl.submit('a');
      final second = ctrl.submit('b');
      await Future.wait([first, second]);
      expect(repo.creates.length, 1);
    });
  });

  group('WithdrawalHistoryController', () {
    test('loads, pages, and keeps the list when a page fails', () async {
      final repo = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.pending)], nextCursor: 'c2')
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
      final a = ctrl.loadMore();
      final b = ctrl.loadMore();
      await Future.wait([a, b]);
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
        ..pages[null] = WithdrawalPage(items: [_wd('A', WithdrawalStatus.pending)], nextCursor: null);
      final c = _container([withdrawalHistoryRepositoryProvider.overrideWithValue(repo)]);
      c.listen(withdrawalHistoryControllerProvider, (_, _) {});
      await _settle();
      expect(c.read(withdrawalHistoryControllerProvider), isA<WdHistoryFailed>());
      repo.failure = null;
      await c.read(withdrawalHistoryControllerProvider.notifier).retry();
      expect(c.read(withdrawalHistoryControllerProvider), isA<WdHistoryLoaded>());
      repo.failure = const NetworkFailure();
      await c.read(withdrawalHistoryControllerProvider.notifier).refresh();
      expect((c.read(withdrawalHistoryControllerProvider) as WdHistoryLoaded).items.length, 1);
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
          stepUpApiProvider.overrideWith((ref, purpose) => stepUp),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '10000');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('10,000'), findsOneWidget);
      expect(find.text(r'$69.00'), findsOneWidget);
      expect(find.text('UPI ••• 1234'), findsOneWidget);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();

      await t.tap(find.text('Confirm Withdrawal'));
      await t.pumpAndSettle();
      expect(find.text('Confirm it’s you'), findsOneWidget);
      expect(find.text('Resend code in 0:42'), findsOneWidget);
      await t.enterText(find.bySemanticsLabel('Verification code'), '482915');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();

      expect(stepUp.codes, ['482915']);
      expect(repo.creates.single.$1, 10000);
      expect(repo.creates.single.$2, 'step-up-token');
      expect(find.text('Withdrawal requested'), findsOneWidget);
      expect(find.textContaining(r'$69.00 to UPI ••• 1234'), findsOneWidget);
      await t.tap(find.text('View withdrawal'));
      await t.pumpAndSettle();
      expect(find.text('screen 35'), findsOneWidget);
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
      await t.enterText(find.byType(TextField), '10000');
      await t.pumpAndSettle(const Duration(milliseconds: 400));
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      final button = t.widget<FrnduButton>(find.widgetWithText(FrnduButton, 'Confirm Withdrawal'));
      expect(button.onPressed, isNull);
    });

    Future<String?> openSheet(WidgetTester t, StepUpApi api, {BiometricStepUp? biometric}) async {
      _phone(t);
      await loadAppFonts();
      final result = Completer<String?>();
      await t.pumpWidget(
        MaterialApp(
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
      );
      await t.pumpAndSettle();
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      return null;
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
            _wd('WD-1', WithdrawalStatus.completed, receipt: 'https://frndu.app/r.pdf'),
            _wd('WD-2', WithdrawalStatus.failed, reason: 'The bank rejected this payout.'),
          ],
          nextCursor: null,
        );
      await pumpHistory(t, repo);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Failed'), findsOneWidget);
      await t.tap(find.bySemanticsLabel(RegExp('6,000 diamonds, 2 Sep 2026, Failed')).last);
      await t.pumpAndSettle();
      expect(find.text('Withdrawal details'), findsOneWidget);
      expect(find.text('The bank rejected this payout. Your 6,000 diamonds are back in your wallet.'), findsOneWidget);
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
        ..pages[null] = WithdrawalPage(items: [_wd('WD-9', WithdrawalStatus.pending)], nextCursor: null);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);

      final offline = _FakeHistory()..failure = const NetworkFailure();
      await pumpHistory(t, offline, online: false);
      expect(find.text("You're offline"), findsOneWidget);

      final stale = _FakeHistory()
        ..pages[null] = WithdrawalPage(items: [_wd('WD-9', WithdrawalStatus.pending)], nextCursor: null);
      await pumpHistory(t, stale, online: false);
      expect(find.text("You're offline. This list may be out of date."), findsOneWidget);
    });
  });
}
