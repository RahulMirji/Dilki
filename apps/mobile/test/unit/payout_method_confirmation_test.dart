import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/kyc/kyc_controller.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_controller.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const accountA = '11111111-1111-4111-8111-111111111111';
const accountB = '22222222-2222-4222-8222-222222222222';
const key = '33333333-3333-4333-8333-333333333333';
const intent = '44444444-4444-4444-8444-444444444444';
const method = PayoutMethodSummary(
  type: PayoutMethodType.bank,
  last4: '1234',
  id: '55555555-5555-4555-8555-555555555555',
  version: 7,
);
const values = {
  PayoutField.name: 'Synthetic Host',
  PayoutField.account: '1234567891234',
  PayoutField.ifsc: 'TEST0123456',
  PayoutField.pan: 'ABCDE1234F',
};

class Account extends Notifier<String?> {
  @override
  String? build() => accountA;
  void set(String? value) => state = value;
}

final accountProvider = NotifierProvider<Account, String?>(Account.new);

class Repo implements PayoutMethodConfirmationRepository {
  final prepared = <({PayoutMethodDraft draft, String key, int version})>[];
  final confirmed = <({String intent, String key, String token})>[];
  final recovered = <String>[];
  AppFailure? confirmError, recoverError;
  PayoutMethodSummary? found;
  Completer<void>? prepareGate, confirmGate;
  void Function()? onConfirm;
  @override
  Future<PayoutMethodInfo> current() async =>
      const PayoutMethodInfo(method: method, cooldown: null, supportedTypes: {PayoutMethodType.bank});
  @override
  Future<PayoutMethodSummary> save(PayoutMethodDraft draft) => throw StateError('legacy save must never run');
  @override
  Future<String> prepare(PayoutMethodDraft draft, {required String requestKey, required int expectedVersion}) async {
    prepared.add((draft: draft, key: requestKey, version: expectedVersion));
    await prepareGate?.future;
    return intent;
  }

  @override
  Future<PayoutMethodSummary> confirm({
    required String intentId,
    required String requestKey,
    required String stepUpToken,
  }) async {
    onConfirm?.call();
    confirmed.add((intent: intentId, key: requestKey, token: stepUpToken));
    await confirmGate?.future;
    if (confirmError != null) throw confirmError!;
    return method;
  }

  @override
  Future<PayoutMethodSummary?> recover(String requestKey) async {
    recovered.add(requestKey);
    if (recoverError != null) throw recoverError!;
    return found;
  }
}

class Store {
  final values = <String, String?>{};
  final writes = <String>[];
  bool failNext = false;
  PayoutMethodAttemptPersistence scope(String? account) => PayoutMethodAttemptPersistence(
    read: () async => values[account],
    write: (value) async {
      if (failNext) {
        failNext = false;
        throw const StorageFailure('synthetic storage failure');
      }
      if (value != null) writes.add(value);
      values[account!] = value;
    },
  );
}

ProviderContainer container(Repo repo, Store store) {
  final c = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWith((ref) => ref.watch(accountProvider)),
      payoutMethodRepositoryProvider.overrideWithValue(repo),
      payoutMethodAttemptPersistenceProvider.overrideWith((ref) => store.scope(ref.watch(chatAccountProvider))),
      payoutSetupControllerProvider.overrideWith(() => PayoutSetupController(idempotencyKey: () => key)),
    ],
  );
  c.listen(payoutSetupControllerProvider, (_, _) {});
  addTearDown(c.dispose);
  return c;
}

Future<PayoutSetupController> ready(ProviderContainer c) async {
  await pumpEventQueue();
  return c.read(payoutSetupControllerProvider.notifier);
}

class Adapter implements HttpClientAdapter {
  Adapter(this.run);
  final FutureOr<ResponseBody> Function(RequestOptions) run;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return run(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody body(Object? json, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(json),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
Map<String, Object?> methodJson() => {'type': 'BANK', 'last4': '1234', 'id': method.id, 'version': 7};

const _documentId = '66666666-6666-4666-8666-666666666666';
Map<String, Object?> _kycView({String status = 'DRAFT', int revision = 4, String next = 'DOCUMENT'}) => {
  'status': status,
  'revision': revision,
  'next_action': next,
  'reason': status == 'REJECTED' ? 'DOCUMENT_UNCLEAR' : null,
  'steps': {'identity': 'CURRENT', 'payout': 'CURRENT', 'review': status == 'IN_REVIEW' ? 'CURRENT' : 'TODO'},
  'details': {'pan_masked': '*****1234F', 'name': null, 'payout_method': methodJson()},
  'timeline': <Object?>[],
};

class _DocumentPicker implements PhotoPicker {
  PhotoSource? source;
  int? dimension;
  bool? rear;
  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    this.source = source;
    dimension = maxDimension;
    rear = rearCamera;
    return Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
  }
}

/// Synthetic transport proves mobile ownership/revision binding without pretending to scan a real identity.
class _KycTransport {
  _KycTransport({this.status = 'DRAFT', this.revision = 4, this.changeRevisionAfterUpload = false});
  String status;
  int revision;
  bool attached = false;
  bool changeRevisionAfterUpload;
  final events = <String>[];
  late final adapter = Adapter(_handle);
  Map<String, Object?> get projection => _kycView(
    status: status,
    revision: revision,
    next: status == 'IN_REVIEW'
        ? 'WAIT'
        : attached
        ? 'SUBMIT'
        : 'DOCUMENT',
  );

  ResponseBody _conflict() => body({
    'error': {'code': 'KYC_REVISION_CONFLICT'},
  }, 409);
  ResponseBody _handle(RequestOptions request) {
    expect(request.extra['expectedAccountId'], accountA);
    if (request.path == '/host/kyc' && request.method == 'GET') return body(projection);
    if (request.path == '/uploads/sign') {
      expect(request.data, containsPair('purpose', 'KYC_DOCUMENT'));
      expect((request.data as Map)['sha256'], matches(RegExp(r'^[a-f0-9]{64}$')));
      events.add('SIGN');
      return body({
        'upload_id': _documentId,
        'url': 'https://private-upload.example.test/document',
        'method': 'PUT',
        'headers': {'Content-Type': 'image/jpeg'},
        'expires_in': 300,
      });
    }
    if (request.path == '/uploads/$_documentId/complete') {
      events.add('COMPLETE');
      if (changeRevisionAfterUpload) revision++;
      return body({'upload_id': _documentId, 'status': 'APPROVED', 'url': null});
    }
    if (request.path == '/host/kyc/documents') {
      expect(request.data, {'upload_id': _documentId, 'revision': 4 + (status == 'REJECTED' ? 1 : 0)});
      final sentRevision = (request.data as Map)['revision'];
      events.add('ATTACH:$sentRevision');
      if (sentRevision != revision || status != 'DRAFT') return _conflict();
      attached = true;
      return body({'attached': true});
    }
    if (request.path == '/host/kyc' && request.method == 'POST') {
      final data = request.data as Map;
      if (data['action'] == 'RESUBMIT') {
        events.add('RESUBMIT');
        if (status != 'REJECTED') return _conflict();
        revision++;
        status = 'DRAFT';
        attached = false;
      } else if (data['action'] == 'SUBMIT') {
        events.add('SUBMIT:${data['revision']}');
        if (!attached || status != 'DRAFT' || data['revision'] != revision) return _conflict();
        status = 'IN_REVIEW';
      } else {
        return _conflict();
      }
      return body({'next': projection['next_action'], ...projection});
    }
    throw StateError('Unexpected synthetic KYC route: ${request.method} ${request.path}');
  }
}

ProviderContainer _kycContainer(
  _KycTransport transport,
  _DocumentPicker picker, {
  Completer<ResponseBody>? storageGate,
}) {
  final api = Dio()..httpClientAdapter = transport.adapter;
  api.options.headers['Authorization'] = 'Bearer synthetic-api-token';
  final storage = Dio()
    ..httpClientAdapter = Adapter((request) {
      expect(request.uri.host, 'private-upload.example.test');
      expect(request.headers.keys.any((key) => key.toLowerCase() == 'authorization'), isFalse);
      return storageGate?.future ?? body(null);
    });
  final c = ProviderContainer(
    overrides: [
      chatAccountProvider.overrideWith((ref) => ref.watch(accountProvider)),
      dioProvider.overrideWithValue(api),
      storageDioProvider.overrideWithValue(storage),
      photoPickerProvider.overrideWithValue(picker),
    ],
  );
  c.listen(kycDocumentsProvider, (_, _) {});
  addTearDown(c.dispose);
  return c;
}

class _SwitchingKyc implements KycRepository {
  _SwitchingKyc(this.account);
  final String? Function() account;
  final gate = Completer<void>();
  @override
  Future<KycInfo> status() async => KycInfo.fromJson(
    Json.of(
      _kycView(
        status: account() == accountA ? 'NOT_STARTED' : 'VERIFIED',
        revision: account() == accountA ? 0 : 3,
        next: account() == accountA ? 'PAYOUT_METHOD' : 'WITHDRAW',
      ),
    ),
  );
  @override
  Future<void> act(KycAction action) => gate.future;
}

void main() {
  test('remote binds account, supports server rails, intent body and proof-only final POST', () async {
    final adapter = Adapter((req) {
      if (req.path == '/host/payout-method' && req.method == 'GET') {
        return body({
          'method': methodJson(),
          'cooldown': null,
          'supported_types': ['BANK'],
        });
      }
      if (req.path.endsWith('/intents')) return body({'intent_id': intent});
      if (req.path.contains('/by-request/')) return body({'method': null});
      return body({'method': methodJson()});
    });
    final remote = PayoutMethodRemote(Dio()..httpClientAdapter = adapter, accountId: accountA);
    expect((await remote.current()).supportedTypes, {PayoutMethodType.bank});
    await remote.prepare(
      const BankDraft(
        holderName: 'Synthetic Host',
        pan: 'ABCDE1234F',
        accountNumber: '1234567891234',
        ifsc: 'TEST0123456',
      ),
      requestKey: key,
      expectedVersion: 7,
    );
    final prepare = adapter.requests.last;
    final prepared = prepare.data as Map;
    expect(prepared['request_key'], key);
    expect(prepared['expected_version'], 7);
    await remote.confirm(intentId: intent, requestKey: key, stepUpToken: 'synthetic-proof');
    final post = adapter.requests.last;
    expect(post.data, {'intent_id': intent});
    expect(post.headers['Idempotency-Key'], key);
    expect(post.headers['X-Step-Up-Token'], 'synthetic-proof');
    expect(adapter.requests.every((r) => r.extra['expectedAccountId'] == accountA), isTrue);
    final count = adapter.requests.length;
    await expectLater(
      remote.save(const UpiDraft(holderName: 'Synthetic Host', pan: 'ABCDE1234F', upiId: 'test@unit')),
      throwsA(isA<ApiFailure>()),
    );
    expect(adapter.requests.length, count);
    expect(await remote.recover(key), isNull);
  });
  test('remote rejects signed-out and late responses from retired account', () async {
    final gate = Completer<ResponseBody>();
    final adapter = Adapter((_) => gate.future);
    final dio = Dio()..httpClientAdapter = adapter;
    await expectLater(PayoutMethodRemote(dio).current(), throwsA(isA<CancelledFailure>()));
    expect(adapter.requests, isEmpty);
    var active = true;
    final remote = PayoutMethodRemote(dio, accountId: accountA, isCurrentAccount: () => active);
    final pending = remote.current();
    await pumpEventQueue();
    active = false;
    gate.complete(
      body({
        'method': null,
        'cooldown': null,
        'supported_types': ['BANK'],
      }),
    );
    await expectLater(pending, throwsA(isA<CancelledFailure>()));
  });
  test('immutable intent freezes edits, persists metadata only and preclaims before final POST', () async {
    final repo = Repo(), store = Store();
    final live = container(repo, store), ctrl = await ready(live);
    ctrl.select(PayoutMethodType.upi);
    expect(ctrl.openForm(), isFalse);
    ctrl.select(PayoutMethodType.bank);
    expect(ctrl.openForm(), isTrue);
    expect(await ctrl.submit(values), isA<PayoutNeedsProof>());
    expect(repo.prepared.single.version, 7);
    expect(repo.prepared.single.key, key);
    expect(live.read(payoutSetupControllerProvider).canEdit, isFalse);
    expect(ctrl.closeForm(), isFalse);
    final persisted = store.values[accountA]!;
    expect(persisted.contains('ABCDE1234F'), isFalse);
    expect(persisted.contains('1234567891234'), isFalse);
    expect(persisted.contains('Synthetic Host'), isFalse);
    expect(Json.of(jsonDecode(persisted)).raw.keys.toSet(), {
      'schema',
      'account_id',
      'request_key',
      'intent_id',
      'fingerprint',
      'expected_version',
      'post_started',
    });
    repo.onConfirm = () => expect(Json.of(jsonDecode(store.values[accountA]!)).boolean('post_started'), isTrue);
    expect(
      await ctrl.submit({...values, PayoutField.account: '9999999999999'}, stepUpToken: 'proof'),
      isA<PayoutSaved>(),
    );
    expect(repo.prepared, hasLength(1));
    expect(repo.confirmed.single, (intent: intent, key: key, token: 'proof'));
    expect(store.values[accountA], isNull);
  });
  test('cancel before POST clears marker and unlocks without a save', () async {
    final repo = Repo(), store = Store();
    final c = container(repo, store), ctrl = await ready(c);
    ctrl.openForm();
    await ctrl.submit(values);
    await ctrl.cancelConfirmation();
    expect(c.read(payoutSetupControllerProvider).canEdit, isTrue);
    expect(store.values[accountA], isNull);
    expect(repo.confirmed, isEmpty);
  });
  test('uncertain POST retains the original attempt while allowing a fresh proof', () async {
    final repo = Repo()..confirmError = const NetworkFailure(), store = Store();
    final c = container(repo, store), ctrl = await ready(c);
    ctrl.openForm();
    await ctrl.submit(values);
    expect(await ctrl.submit(values, stepUpToken: 'proof'), isA<PayoutSaveFailed>());
    expect(c.read(payoutSetupControllerProvider).recoveryPending, isTrue);
    await ctrl.cancelConfirmation();
    expect(c.read(payoutSetupControllerProvider).canEdit, isFalse);
    await ctrl.submit({...values, PayoutField.pan: 'ZZZZZ1234F'}, stepUpToken: 'other');
    expect(repo.confirmed, hasLength(2));
    expect(repo.confirmed.last, (intent: intent, key: key, token: 'other'));
    expect(repo.prepared, hasLength(1));
    expect(store.values[accountA], isNotNull);
    repo.found = method;
    expect(await ctrl.recoverPending(), isA<PayoutSaved>());
    expect(store.values[accountA], isNull);
    expect(c.read(payoutSetupControllerProvider).canEdit, isTrue);
  });
  test('review regression: fresh OTP retries the original intent after invalid proof and restart', () async {
    final repo = Repo()..confirmError = const ApiFailure(status: 403, code: 'STEP_UP_INVALID'), store = Store();
    final first = container(repo, store), ctrl = await ready(first);
    ctrl.openForm();
    await ctrl.submit(values);
    expect(await ctrl.submit(values, stepUpToken: 'expired-proof'), isA<PayoutSaveFailed>());
    first.dispose();
    final restoredRepo = Repo(), next = container(restoredRepo, store), restored = await ready(next);
    expect(next.read(payoutSetupControllerProvider).form, isFalse);
    final pending = await restored.recoverPending();
    expect(pending, isA<PayoutNeedsProof>().having((value) => value.intentId, 'original intent', intent));
    await restored.cancelConfirmation();
    expect(next.read(payoutSetupControllerProvider).confirming, isFalse);
    expect(next.read(payoutSetupControllerProvider).recoveryPending, isTrue);
    expect(store.values[accountA], isNotNull);
    expect(await restored.recoverPending(), isA<PayoutNeedsProof>());
    expect(await restored.submit(const {}, stepUpToken: 'fresh-proof'), isA<PayoutSaved>());
    expect(restoredRepo.prepared, isEmpty);
    expect(restoredRepo.confirmed.single, (intent: intent, key: key, token: 'fresh-proof'));
    expect(store.values[accountA], isNull);
  });
  test('restart keeps dispatched marker; only typed definitive absence clears', () async {
    final repo = Repo()..confirmError = const NetworkFailure(), store = Store();
    final c = container(repo, store), ctrl = await ready(c);
    ctrl.openForm();
    await ctrl.submit(values);
    await ctrl.submit(values, stepUpToken: 'proof');
    c.dispose();
    final nextRepo = Repo(), next = container(nextRepo, store), nextCtrl = await ready(next);
    expect(nextRepo.recovered, [key]);
    expect(next.read(payoutSetupControllerProvider).recoveryPending, isTrue);
    nextRepo.recoverError = const ApiFailure(status: 409, code: 'PAYOUT_METHOD_NOT_SAVED');
    await nextCtrl.recoverPending();
    expect(store.values[accountA], isNotNull);
    nextRepo.recoverError = const ApiFailure(
      status: 409,
      code: 'PAYOUT_METHOD_NOT_SAVED',
      details: {'definitive_absent': true},
    );
    await nextCtrl.recoverPending();
    expect(store.values[accountA], isNull);
    expect(next.read(payoutSetupControllerProvider).canEdit, isTrue);
    expect(nextRepo.confirmed, isEmpty);
  });
  test('failed preclaim storage blocks final POST and can safely cancel', () async {
    final repo = Repo(), store = Store();
    final c = container(repo, store), ctrl = await ready(c);
    ctrl.openForm();
    await ctrl.submit(values);
    store.failNext = true;
    expect(await ctrl.submit(values, stepUpToken: 'proof'), isA<PayoutSaveFailed>());
    expect(repo.confirmed, isEmpty);
    expect(c.read(payoutSetupControllerProvider).confirming, isTrue);
    await ctrl.cancelConfirmation();
    expect(c.read(payoutSetupControllerProvider).canEdit, isTrue);
  });
  test('account switch discards late preparation without cross-account metadata delivery', () async {
    final repo = Repo()..prepareGate = Completer<void>(), store = Store();
    final c = container(repo, store), ctrl = await ready(c);
    ctrl.openForm();
    final pending = ctrl.submit(values);
    await pumpEventQueue();
    c.read(accountProvider.notifier).set(accountB);
    await pumpEventQueue();
    repo.prepareGate!.complete();
    expect(await pending, isA<PayoutNotSent>());
    expect(store.values, isEmpty);
    expect(repo.confirmed, isEmpty);
    expect(c.read(payoutSetupControllerProvider).confirming, isFalse);
  });

  test('manual KYC resubmits rejected revision before private upload, attachment and submission', () async {
    final transport = _KycTransport(status: 'REJECTED', revision: 3), picker = _DocumentPicker();
    final c = _kycContainer(transport, picker);
    c.listen(kycControllerProvider, (_, _) {});
    await pumpEventQueue();
    expect(await c.read(kycControllerProvider.notifier).act(), isA<KycDocumentSent>());
    expect(transport.events, ['RESUBMIT', 'SIGN', 'COMPLETE', 'ATTACH:4', 'SUBMIT:4']);
    expect(
      c.read(kycControllerProvider),
      isA<KycLoaded>().having((s) => s.info.status, 'manual review', KycStatus.inReview),
    );
    expect(picker.source, PhotoSource.camera);
    expect(picker.rear, isTrue);
    expect(picker.dimension, CameraKycDocuments.maxDimension);
  });

  test('changed KYC revision rejects attachment and prevents submission', () async {
    final transport = _KycTransport(changeRevisionAfterUpload: true);
    final c = _kycContainer(transport, _DocumentPicker());
    await expectLater(
      c.read(kycDocumentsProvider).captureAndUpload(),
      throwsA(isA<ApiFailure>().having((failure) => failure.code, 'code', 'KYC_REVISION_CONFLICT')),
    );
    expect(transport.events, ['SIGN', 'COMPLETE', 'ATTACH:4']);
    expect(transport.attached, isFalse);
    expect(transport.status, 'DRAFT');
  });

  test('account switch during signed upload prevents complete, attach and submit', () async {
    final transport = _KycTransport(), gate = Completer<ResponseBody>();
    final c = _kycContainer(transport, _DocumentPicker(), storageGate: gate);
    final pending = c.read(kycDocumentsProvider).captureAndUpload();
    await pumpEventQueue();
    expect(transport.events, ['SIGN']);
    c.read(accountProvider.notifier).set(accountB);
    await pumpEventQueue();
    gate.complete(body(null));
    await expectLater(pending, throwsA(isA<CancelledFailure>()));
    expect(transport.events, ['SIGN']);
  });

  test('KYC SUBMIT binds the last displayed revision rather than a newer draft', () async {
    final transport = _KycTransport()..attached = true;
    final remote = KycRemote(Dio()..httpClientAdapter = transport.adapter, accountId: accountA);
    final displayed = await remote.status();
    expect(displayed.nextAction, KycNextAction.submit);
    transport.revision++;
    await expectLater(
      remote.act(KycAction.submit),
      throwsA(isA<ApiFailure>().having((failure) => failure.code, 'code', 'KYC_REVISION_CONFLICT')),
    );
    expect(transport.events, ['SUBMIT:4']);
  });

  test('KYC controller discards late action navigation after account changes', () async {
    late ProviderContainer c;
    final repository = _SwitchingKyc(() => c.read(chatAccountProvider));
    c = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWith((ref) => ref.watch(accountProvider)),
        kycRepositoryProvider.overrideWithValue(repository),
        kycDocumentsProvider.overrideWithValue(
          CameraKycDocuments(
            picker: _DocumentPicker(),
            uploader: Uploader(UploadsApi(Dio(), Dio())),
            dio: Dio(),
            accountId: accountA,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(kycControllerProvider, (_, _) {});
    await pumpEventQueue();
    final pending = c.read(kycControllerProvider.notifier).act();
    await pumpEventQueue();
    c.read(accountProvider.notifier).set(accountB);
    await pumpEventQueue();
    repository.gate.complete();
    expect(await pending, isA<KycNothing>());
    expect(
      c.read(kycControllerProvider),
      isA<KycLoaded>().having((s) => s.info.status, 'new account', KycStatus.verified),
    );
  });
}
