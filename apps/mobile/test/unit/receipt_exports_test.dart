import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/receipt_exports_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/receipt_export_dialog.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const _account = '11111111-1111-4111-8111-111111111111';
const _otherAccount = '22222222-2222-4222-8222-222222222222';
const _challenge = '33333333-3333-4333-8333-333333333333';
const _export = '44444444-4444-4444-8444-444444444444';
const _grant = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ';
const _masked = 'r***@example.test';

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _job(String status, {bool captured = false}) => {
  'export_id': _export,
  'status': status,
  'masked_destination': _masked,
  'failure_code': status == 'FAILED' ? 'PROVIDER_REJECTED' : null,
  'captured': captured,
};

const _challengeResponse = {
  'challenge_id': _challenge,
  'masked_destination': _masked,
  'resend_after_seconds': 60,
  'expires_in_seconds': 600,
};
const _grantResponse = {'destination_grant': _grant, 'expires_in_seconds': 300};

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final FutureOr<ResponseBody> Function(RequestOptions request) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server server) => Dio(BaseOptions(baseUrl: 'https://api.example.test/v1'))..httpClientAdapter = server;

class _TestAccount extends Notifier<String?> {
  @override
  String? build() => _account;
  void change(String? account) => state = account;
}

final _testAccountProvider = NotifierProvider<_TestAccount, String?>(_TestAccount.new);

class _DialogRepository implements ReceiptExportsRepository {
  @override
  String? lastExportId;
  bool pendingRequest = false;
  @override
  bool get hasPendingRequest => pendingRequest;
  final emails = <String>[];
  final verifications = <(String, String)>[];
  final ranges = <(DateTime?, DateTime?)>[];
  final statusIds = <String>[];
  ReceiptExport createAnswer = const ReceiptExport(
    id: _export,
    state: ReceiptExportState.queued,
    captured: false,
    maskedDestination: _masked,
  );
  ReceiptExport statusAnswer = const ReceiptExport(
    id: _export,
    state: ReceiptExportState.accepted,
    captured: false,
    maskedDestination: _masked,
  );
  AppFailure? statusFailure;

  @override
  Future<ReceiptEmailChallenge> sendCode(String email) async {
    emails.add(email);
    return const ReceiptEmailChallenge(
      id: _challenge,
      maskedDestination: _masked,
      resendAfter: Duration(seconds: 60),
      expiresIn: Duration(minutes: 10),
    );
  }

  @override
  Future<ReceiptExport> verifyAndQueue(String challengeId, String code, {DateTime? from, DateTime? to}) async {
    verifications.add((challengeId, code));
    ranges.add((from, to));
    lastExportId = createAnswer.id;
    return createAnswer;
  }

  @override
  Future<ReceiptExport> queuePending() async => createAnswer;

  @override
  Future<ReceiptExport> status(String exportId) async {
    statusIds.add(exportId);
    if (statusFailure case final failure?) throw failure;
    return statusAnswer;
  }
}

Future<AppLocalizations> _openDialog(
  WidgetTester tester,
  _DialogRepository repository, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await loadAppFonts();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatAccountProvider.overrideWithValue(_account),
        receiptExportsRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(onPressed: () => showReceiptExportDialog(context), child: const Text('Open receipts')),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open receipts'));
  await tester.pumpAndSettle();
  return AppLocalizations.of(tester.element(find.byType(ReceiptExportDialog)));
}

void main() {
  testWidgets('receipt date picker includes historical purchases and sends an inclusive local end date', (
    tester,
  ) async {
    final repository = _DialogRepository();
    final l = await _openDialog(tester, repository);
    final context = tester.element(find.byType(ReceiptExportDialog));
    final material = MaterialLocalizations.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final from = today.subtract(const Duration(days: 200)), end = today.subtract(const Duration(days: 100));
    await tester.tap(find.byKey(const ValueKey('receipt-date-range')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    final dateFields = find.descendant(of: find.byType(DateRangePickerDialog), matching: find.byType(TextField));
    await tester.enterText(dateFields.first, material.formatCompactDate(from));
    await tester.enterText(dateFields.last, material.formatCompactDate(end));
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    expect(find.byType(DateRangePickerDialog), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'receipt@example.test');
    await tester.ensureVisible(find.text(l.receiptSendCode));
    await tester.tap(find.text(l.receiptSendCode));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.ensureVisible(find.text(l.receiptVerifyAndQueue));
    await tester.tap(find.text(l.receiptVerifyAndQueue));
    await tester.pumpAndSettle();
    expect(repository.ranges.single, (from, DateTime(end.year, end.month, end.day + 1)));
    await tester.tap(find.text(l.receiptClose));
    await tester.pumpAndSettle();
  });
  for (final language in ['en', 'hi', 'kn', 'ta', 'te']) {
    testWidgets('receipt verification stays usable at 320px with enlarged text in $language', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final l = await _openDialog(tester, _DialogRepository(), locale: Locale(language), textScale: 1.6);
      await tester.enterText(find.byType(TextField).first, 'receipt@example.test');
      await tester.ensureVisible(find.text(l.receiptSendCode));
      await tester.tap(find.text(l.receiptSendCode));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l.receiptVerifyAndQueue));
      expect(find.text(l.receiptVerifyAndQueue), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(l.receiptClose));
      await tester.pumpAndSettle();
    });
  }

  group('ReceiptExportsRemote', () {
    test('a selected historical range stays identical after a lost create response', () async {
      var creates = 0;
      final server = _Server((request) {
        if (request.path.endsWith('/verify')) return _json(_grantResponse);
        if (++creates == 1) throw DioException(requestOptions: request, type: DioExceptionType.connectionError);
        return _json(_job('QUEUED'), 202);
      });
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account, idempotencyKey: () => 'range-key');
      addTearDown(repository.dispose);
      final from = DateTime.utc(2025, 1, 1), to = DateTime.utc(2025, 2, 1);
      await expectLater(
        repository.verifyAndQueue(_challenge, '123456', from: from, to: to),
        throwsA(isA<NetworkFailure>()),
      );
      await repository.verifyAndQueue(_challenge, '123456', from: DateTime.utc(2026), to: DateTime.utc(2026, 2));
      final requests = server.requests.where((request) => request.path.endsWith('/export')).toList();
      expect(requests, hasLength(2));
      for (final request in requests) {
        expect(request.data, {'destination_grant': _grant, 'from': from.toIso8601String(), 'to': to.toIso8601String()});
        expect(request.headers['Idempotency-Key'], 'range-key');
      }
    });

    test('invalid ranges are rejected before consuming the verification code', () async {
      final server = _Server((_) => throw StateError('No request expected'));
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account);
      addTearDown(repository.dispose);
      final from = DateTime.utc(2025);
      for (final range in [(from, null), (from, from), (from, from.add(const Duration(days: 367)))]) {
        await expectLater(
          repository.verifyAndQueue(_challenge, '123456', from: range.$1, to: range.$2),
          throwsA(isA<ApiFailure>()),
        );
      }
      expect(server.requests, isEmpty);
    });
    test('verifies destination, queues an export and fences every request to its account', () async {
      final server = _Server((request) {
        if (request.path.endsWith('/email-challenges')) return _json(_challengeResponse);
        if (request.path.endsWith('/verify')) return _json(_grantResponse);
        if (request.path.endsWith('/export')) return _json(_job('QUEUED'), 202);
        return _json(_job('ACCEPTED'));
      });
      final repository = ReceiptExportsRemote(
        _dio(server),
        accountId: _account,
        idempotencyKey: () => 'stable-export-key',
      );
      addTearDown(repository.dispose);
      final challenge = await repository.sendCode(' receipt@example.test ');
      expect(challenge.id, _challenge);
      expect(challenge.maskedDestination, _masked);
      expect(challenge.resendAfter, const Duration(seconds: 60));
      expect(challenge.expiresIn, const Duration(minutes: 10));
      expect(server.requests.single.data, {'email': 'receipt@example.test'});
      final queued = await repository.verifyAndQueue(challenge.id, '123456');
      expect(queued.state, ReceiptExportState.queued);
      expect(repository.lastExportId, _export);
      expect(repository.hasPendingRequest, isFalse);
      expect(server.requests[1].path, '/wallet/receipts/email-challenges/$_challenge/verify');
      expect(server.requests[1].data, {'code': '123456'});
      expect(server.requests[2].data, {'destination_grant': _grant});
      expect(server.requests[2].headers['Idempotency-Key'], 'stable-export-key');
      final accepted = await repository.status(queued.id);
      expect(accepted.state, ReceiptExportState.accepted);
      expect(accepted.captured, isFalse);
      expect(accepted.maskedDestination, _masked);
      expect(server.requests.last.path, '/wallet/receipts/exports/$_export');
      expect(server.requests.map((request) => request.extra['expectedAccountId']), everyElement(_account));
    });

    test('decodes every export state and refuses unknown or malformed responses', () async {
      final states = ['QUEUED', 'PROCESSING', 'ACCEPTED', 'FAILED', 'CANCELLED', 'EMPTY', 'REVIEW'];
      var response = _job('QUEUED');
      final server = _Server((_) => _json(response));
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account);
      addTearDown(repository.dispose);
      for (var index = 0; index < states.length; index++) {
        response = _job(states[index], captured: states[index] == 'ACCEPTED');
        final job = await repository.status(_export);
        expect(job.state, ReceiptExportState.values[index]);
        expect(job.captured, states[index] == 'ACCEPTED');
        expect(job.failureCode, states[index] == 'FAILED' ? 'PROVIDER_REJECTED' : null);
      }
      response = _job('DELIVERED');
      await expectLater(repository.status(_export), throwsA(isA<ContractFailure>()));
      response = _job('ACCEPTED')..remove('captured');
      await expectLater(repository.status(_export), throwsA(isA<ContractFailure>()));
    });

    test('a lost create response retries the same grant and key without verifying again', () async {
      var creates = 0, verifies = 0, keys = 0;
      final server = _Server((request) {
        if (request.path.endsWith('/verify')) {
          verifies++;
          return _json(_grantResponse);
        }
        if (request.path.endsWith('/export')) {
          creates++;
          if (creates == 1) throw DioException(requestOptions: request, type: DioExceptionType.connectionError);
          return _json(_job('QUEUED'), 202);
        }
        throw StateError('Unexpected request');
      });
      final repository = ReceiptExportsRemote(
        _dio(server),
        accountId: _account,
        idempotencyKey: () => 'attempt-${++keys}',
      );
      addTearDown(repository.dispose);
      await expectLater(repository.verifyAndQueue(_challenge, '123456'), throwsA(isA<NetworkFailure>()));
      expect(repository.hasPendingRequest, isTrue);
      await expectLater(
        repository.sendCode('other@example.test'),
        throwsA(isA<ApiFailure>().having((failure) => failure.code, 'code', 'RECEIPT_EXPORT_PENDING')),
      );
      expect((await repository.queuePending()).state, ReceiptExportState.queued);
      final createsSeen = server.requests.where((request) => request.path.endsWith('/export')).toList();
      expect(createsSeen.map((request) => request.data), everyElement({'destination_grant': _grant}));
      expect(createsSeen.map((request) => request.headers['Idempotency-Key']), ['attempt-1', 'attempt-1']);
      expect(verifies, 1);
      expect(keys, 1);
      expect(repository.lastExportId, _export);
      expect(repository.hasPendingRequest, isFalse);
    });

    test('a definitive invalid grant clears the pending request and permits new verification', () async {
      var creates = 0, verifies = 0, keys = 0;
      final server = _Server((request) {
        if (request.path.endsWith('/verify')) {
          verifies++;
          return _json(_grantResponse);
        }
        creates++;
        if (creates == 1) {
          return _json({
            'error': {'code': 'RECEIPT_EMAIL_GRANT_INVALID'},
          }, 422);
        }
        return _json(_job('EMPTY'), 202);
      });
      final repository = ReceiptExportsRemote(
        _dio(server),
        accountId: _account,
        idempotencyKey: () => 'attempt-${++keys}',
      );
      addTearDown(repository.dispose);
      await expectLater(
        repository.verifyAndQueue(_challenge, '123456'),
        throwsA(isA<ApiFailure>().having((failure) => failure.status, 'status', 422)),
      );
      expect(repository.hasPendingRequest, isFalse);
      expect(repository.lastExportId, isNull);
      expect((await repository.verifyAndQueue(_challenge, '123456')).state, ReceiptExportState.empty);
      expect(verifies, 2);
      expect(keys, 2);
    });

    test('disposal during verification prevents export creation', () async {
      final response = Completer<ResponseBody>();
      final server = _Server((_) => response.future);
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account);
      final pending = repository.verifyAndQueue(_challenge, '123456');
      final rejected = expectLater(pending, throwsA(isA<CancelledFailure>()));
      await pumpEventQueue();
      expect(server.requests, hasLength(1));
      repository.dispose();
      response.complete(_json(_grantResponse));
      await rejected;
      expect(server.requests, hasLength(1));
      expect(repository.hasPendingRequest, isFalse);
      expect(repository.lastExportId, isNull);
    });

    test('a late accepted response cannot repopulate a disposed account repository', () async {
      final response = Completer<ResponseBody>();
      final server = _Server((request) => request.path.endsWith('/verify') ? _json(_grantResponse) : response.future);
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account);
      final pending = repository.verifyAndQueue(_challenge, '123456');
      final rejected = expectLater(pending, throwsA(isA<CancelledFailure>()));
      await pumpEventQueue();
      expect(server.requests, hasLength(2));
      repository.dispose();
      response.complete(_json(_job('ACCEPTED'), 202));
      await rejected;
      expect(repository.lastExportId, isNull);
      expect(repository.hasPendingRequest, isFalse);
      await expectLater(repository.status(_export), throwsA(isA<CancelledFailure>()));
      expect(server.requests, hasLength(2));
    });

    test('a strike gate after an uncertain export preserves the original grant and retry key', () async {
      var creates = 0;
      final server = _Server((request) {
        if (request.path.endsWith('/verify')) return _json(_grantResponse);
        creates++;
        if (creates == 1) throw DioException(requestOptions: request, type: DioExceptionType.connectionError);
        if (creates == 2) {
          return _json({
            'error': {'code': 'STRIKE_ACK_REQUIRED'},
          }, 403);
        }
        return _json(_job('QUEUED'), 202);
      });
      final repository = ReceiptExportsRemote(_dio(server), accountId: _account, idempotencyKey: () => 'same-key');
      addTearDown(repository.dispose);
      await expectLater(repository.verifyAndQueue(_challenge, '123456'), throwsA(isA<NetworkFailure>()));
      await expectLater(repository.queuePending(), throwsA(isA<ApiFailure>()));
      expect(repository.hasPendingRequest, isTrue);
      await repository.queuePending();
      final requests = server.requests.where((r) => r.path.endsWith('/export')).toList();
      expect(requests.map((r) => r.headers['Idempotency-Key']).toSet(), {'same-key'});
      expect(requests.map((r) => jsonEncode(r.data)).toSet(), {
        jsonEncode({'destination_grant': _grant}),
      });
    });

    test('signed-out repositories never send requests', () async {
      final server = _Server((_) => _json(_challengeResponse));
      final repository = ReceiptExportsRemote(_dio(server), accountId: null);
      addTearDown(repository.dispose);
      await expectLater(repository.sendCode('receipt@example.test'), throwsA(isA<CancelledFailure>()));
      await expectLater(repository.verifyAndQueue(_challenge, '123456'), throwsA(isA<CancelledFailure>()));
      expect(server.requests, isEmpty);
    });

    test('provider replacement retires the previous account and fences new requests', () async {
      final server = _Server((_) => _json(_challengeResponse));
      final container = ProviderContainer(
        overrides: [
          dioProvider.overrideWithValue(_dio(server)),
          chatAccountProvider.overrideWith((ref) => ref.watch(_testAccountProvider)),
        ],
      );
      addTearDown(container.dispose);
      final first = container.read(receiptExportsRepositoryProvider);
      await first.sendCode('receipt@example.test');
      container.read(_testAccountProvider.notifier).change(_otherAccount);
      final second = container.read(receiptExportsRepositoryProvider);
      expect(identical(first, second), isFalse);
      await expectLater(first.sendCode('receipt@example.test'), throwsA(isA<CancelledFailure>()));
      await second.sendCode('receipt@example.test');
      expect(server.requests.map((request) => request.extra['expectedAccountId']), [_account, _otherAccount]);
    });
  });

  testWidgets('dialog verifies a destination, reports queued, and distinguishes capture from email delivery', (
    tester,
  ) async {
    final repository = _DialogRepository();
    final l = await _openDialog(tester, repository);
    await tester.enterText(find.byType(TextField).first, 'receipt@example.test');
    await tester.tap(find.text(l.receiptSendCode));
    await tester.pumpAndSettle();
    expect(repository.emails, ['receipt@example.test']);
    expect(find.text(l.receiptCodeSent), findsOneWidget);
    expect(find.text(_masked), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text(l.receiptVerifyAndQueue));
    await tester.pumpAndSettle();
    expect(repository.verifications, [(_challenge, '123456')]);
    expect(find.text(l.receiptQueued), findsOneWidget);
    expect(find.text(l.receiptAccepted), findsNothing);
    expect(find.text(l.receiptCaptured), findsNothing);
    repository.statusAnswer = const ReceiptExport(
      id: _export,
      state: ReceiptExportState.accepted,
      captured: true,
      maskedDestination: _masked,
    );
    await tester.tap(find.text(l.receiptCheckStatus));
    await tester.pumpAndSettle();
    expect(repository.statusIds, [_export]);
    expect(find.text(l.receiptCaptured), findsOneWidget);
    expect(find.text(l.receiptAccepted), findsNothing);
    repository.statusAnswer = const ReceiptExport(id: _export, state: ReceiptExportState.failed, captured: false);
    await tester.tap(find.text(l.receiptCheckStatus));
    await tester.pumpAndSettle();
    expect(find.text(l.receiptFailed), findsOneWidget);
    await tester.tap(find.text(l.receiptClose));
    await tester.pumpAndSettle();
  });

  testWidgets('uncertain export recovery takes precedence over the previous completed export', (tester) async {
    final repository = _DialogRepository()
      ..lastExportId = _export
      ..pendingRequest = true;
    final l = await _openDialog(tester, repository);
    expect(repository.statusIds, isEmpty);
    expect(find.text(l.receiptRecoverPending), findsOneWidget);
    expect(find.text(l.receiptAccepted), findsNothing);
    await tester.tap(find.text(l.receiptRetry));
    await tester.pumpAndSettle();
    expect(find.text(l.receiptQueued), findsOneWidget);
    expect(repository.verifications, isEmpty);
    await tester.tap(find.text(l.receiptClose));
    await tester.pumpAndSettle();
  });

  testWidgets('a completed export can start another verification without restarting the account', (tester) async {
    final repository = _DialogRepository()..lastExportId = _export;
    final l = await _openDialog(tester, repository);
    expect(find.text(l.receiptNewExport), findsOneWidget);
    await tester.tap(find.text(l.receiptNewExport));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text(l.receiptSendCode), findsOneWidget);
    await tester.tap(find.text(l.receiptClose));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'reopening the dialog checks the last export and displays provider acceptance without claiming delivery',
    (tester) async {
      final repository = _DialogRepository()..lastExportId = _export;
      final l = await _openDialog(tester, repository);
      expect(repository.statusIds, [_export]);
      expect(find.text(l.receiptAccepted), findsOneWidget);
      expect(find.text(l.receiptCaptured), findsNothing);
      expect(find.byType(TextField), findsNothing);
      repository.statusFailure = const NetworkFailure();
      await tester.tap(find.text(l.receiptCheckStatus));
      await tester.pumpAndSettle();
      expect(find.text(l.txExportFailed), findsOneWidget);
      expect(find.text(l.receiptAccepted), findsOneWidget);
      await tester.tap(find.text(l.receiptClose));
      await tester.pumpAndSettle();
    },
  );
}
