import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _call({String status = 'RINGING', Map<String, Object?>? upgrade, bool paid = false}) => {
  'call': {
    'id': 'call-1',
    'mode': 'voice',
    'status': status,
    'role': 'USER',
    'billing_mode': paid ? 'PAID_TEST' : 'NON_BILLABLE',
    'ring_timeout_s': 30,
    'peer': {'id': 'host-1', 'name': 'Host'},
    if (status == 'ENDED') 'end_reason': 'NO_ANSWER',
    'upgrade': ?upgrade,
  },
};

Map<String, Object?> _upgrade(String status) => {
  'id': 'upgrade-1',
  'status': status,
  'requests_left': 2,
  if (status == 'PENDING') 'expires_in_s': 15,
};

class _ScriptedAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  late Future<ResponseBody> Function(RequestOptions) answer;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    requests.add(options);
    if (options.path == '/wallet/pricing') return Future.value(_json({'enabled': false, 'pricing_version': null}));
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Never _timeout(RequestOptions options) =>
    throw DioException(requestOptions: options, type: DioExceptionType.receiveTimeout);

void main() {
  for (final paid in [false, true]) {
    test('failed ${paid ? 'paid' : 'free'} cancellation keeps its dismissal for foreground recovery', () async {
      final adapter = _ScriptedAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
      final repo = CallsRemote(dio);
      final container = ProviderContainer(overrides: [callsRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(container.dispose);
      addTearDown(dio.close);
      adapter.answer = (request) async => request.path.endsWith('/end') ? _timeout(request) : _json(_call(paid: paid));
      const args = (callId: 'call-1', hostId: null, kind: CallKind.voice);
      final provider = ringingControllerProvider(args);
      container.listen(provider, (_, _) {});
      await pumpEventQueue();
      await container.read(provider.notifier).cancel();
      expect(container.read(provider).phase, RingingPhase.cancelled);
      expect(container.read(callDismissalsProvider)['call-1'], CallEndReason.cancelled);
    });
  }
  test('one ringing screen retries its key; abandoning it starts a fresh dial', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    var sequence = 0;
    final repo = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');
    final container = ProviderContainer(overrides: [callsRepositoryProvider.overrideWithValue(repo)]);
    const args = (callId: null, hostId: 'host-1', kind: CallKind.voice);
    final provider = ringingControllerProvider(args);
    try {
      adapter.answer = (options) async => _timeout(options);
      final first = container.listen(provider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(provider).phase, RingingPhase.dropped);
      await container.read(provider.notifier).start();
      expect(adapter.requests.map((r) => r.headers['Idempotency-Key']).toList(), ['attempt-1', 'attempt-1']);
      first.close();
      await pumpEventQueue();

      adapter.answer = (options) async => _json(_call());
      container.listen(provider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(provider).phase, RingingPhase.ringing);
      expect(adapter.requests.last.headers['Idempotency-Key'], 'attempt-2');
    } finally {
      container.dispose();
      dio.close();
    }
  });

  test('late older dial completion and disposal cannot release a newer attempt key', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    var sequence = 0;
    final repo = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');
    final delayed = Completer<ResponseBody>();
    final oldOwner = repo.beginStartAttempt(hostId: 'host-1', kind: CallKind.voice);
    adapter.answer = (options) => delayed.future;
    final old = repo.start(hostId: 'host-1', kind: CallKind.voice);
    await pumpEventQueue();
    repo.beginStartAttempt(hostId: 'host-1', kind: CallKind.voice);
    repo.endStartAttempt(oldOwner);
    adapter.answer = (options) async => _timeout(options);
    await expectLater(repo.start(hostId: 'host-1', kind: CallKind.voice), throwsA(isA<NetworkFailure>()));
    delayed.complete(_json(_call(status: 'ENDED')));
    expect((await old).ended, isTrue);
    adapter.answer = (options) async => _json(_call());
    await repo.start(hostId: 'host-1', kind: CallKind.voice);
    expect(adapter.requests.map((r) => r.headers['Idempotency-Key']).toList(), ['attempt-1', 'attempt-2', 'attempt-2']);
  });

  for (final video in [false, true]) {
    for (final status in [400, 503]) {
      test(
        '${video ? 'video' : 'dial'} retries ${status == 400 ? 'replace rejected' : 'retain uncertain'} keys',
        () async {
          final adapter = _ScriptedAdapter();
          final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
          addTearDown(dio.close);
          var sequence = 0;
          final repo = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');
          adapter.answer = (_) async => _json({
            'error': {'code': 'TEST_REJECTION'},
          }, status);
          Future<Object?> request() =>
              video ? repo.requestVideo('call-1') : repo.start(hostId: 'host-1', kind: CallKind.voice);
          await expectLater(request(), throwsA(isA<ApiFailure>()));
          adapter.answer = (_) async => _json(video ? {'upgrade': _upgrade('PENDING')} : _call());
          await request();
          expect(adapter.requests.map((r) => r.headers['Idempotency-Key']).toList(), [
            'attempt-1',
            status == 400 ? 'attempt-2' : 'attempt-1',
          ]);
        },
      );
    }
  }

  test('invalidating the repository fences delayed snapshots from the previous owner', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final container = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(dio),
        appEnvironmentProvider.overrideWithValue(
          const AppEnvironment(flavor: 'dev', apiBaseUrl: 'http://localhost/v1', voiceCalls: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    final delayed = Completer<ResponseBody>();
    adapter.answer = (_) => delayed.future;
    final old = container.read(callsRepositoryProvider).start(hostId: 'host-1', kind: CallKind.voice);
    await pumpEventQueue();
    container.invalidate(callsRepositoryProvider);
    final current = container.read(callsRepositoryProvider);
    delayed.complete(_json(_call()));
    await old;
    expect(container.read(callSessionTrackerProvider), isNull);
    adapter.answer = (_) async => _json(_call());
    await current.start(hostId: 'host-1', kind: CallKind.voice);
    expect(container.read(callSessionTrackerProvider)?.id, 'call-1');
  });

  test('a recovered video cancellation releases the uncertain request key', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    var sequence = 0;
    final repo = CallsRemote(dio, localVoice: true, idempotencyKey: () => 'attempt-${++sequence}');
    var first = true;
    adapter.answer = (options) async {
      if (options.path.endsWith('/cancel')) return _json({});
      if (first) {
        first = false;
        _timeout(options);
      }
      return _json({'upgrade': _upgrade('PENDING')});
    };
    await expectLater(repo.requestVideo('call-1'), throwsA(isA<NetworkFailure>()));
    await repo.cancelVideoRequest('call-1', upgradeId: 'upgrade-1');
    await repo.requestVideo('call-1');
    final keys = adapter.requests
        .where((r) => r.path.endsWith('/upgrade-video'))
        .map((r) => r.headers['Idempotency-Key']);
    expect(keys.toList(), ['attempt-1', 'attempt-2']);
  });

  test('a terminal recovered video snapshot releases the uncertain request key', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    var sequence = 0;
    final repo = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');
    var first = true;
    adapter.answer = (options) async {
      if (options.method == 'GET') return _json(_call(status: 'ACTIVE', upgrade: _upgrade('CANCELLED')));
      if (first) {
        first = false;
        _timeout(options);
      }
      return _json({'upgrade': _upgrade('PENDING')});
    };
    await expectLater(repo.requestVideo('call-1'), throwsA(isA<NetworkFailure>()));
    await repo.get('call-1');
    await repo.requestVideo('call-1');
    final keys = adapter.requests.where((r) => r.method == 'POST').map((r) => r.headers['Idempotency-Key']);
    expect(keys.toList(), ['attempt-1', 'attempt-2']);
  });

  test('a delayed old cancellation cannot remove a newer video attempt key', () async {
    final adapter = _ScriptedAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    var sequence = 0;
    final repo = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');
    adapter.answer = (options) async => _timeout(options);
    await expectLater(repo.requestVideo('call-1'), throwsA(isA<NetworkFailure>()));
    final cancelResponse = Completer<ResponseBody>();
    adapter.answer = (_) => cancelResponse.future;
    final cancel = repo.cancelVideoRequest('call-1', upgradeId: 'upgrade-1');
    await pumpEventQueue();
    adapter.answer = (_) async => _json({'upgrade': _upgrade('CANCELLED')});
    await repo.requestVideo('call-1');
    adapter.answer = (options) async => _timeout(options);
    await expectLater(repo.requestVideo('call-1'), throwsA(isA<NetworkFailure>()));
    cancelResponse.complete(_json({}));
    await cancel;
    adapter.answer = (_) async => _json({'upgrade': _upgrade('PENDING')});
    await repo.requestVideo('call-1');
    expect(
      adapter.requests
          .where((r) => r.path.endsWith('/upgrade-video'))
          .map((r) => r.headers['Idempotency-Key'])
          .toList(),
      ['attempt-1', 'attempt-1', 'attempt-2', 'attempt-2'],
    );
  });
}
