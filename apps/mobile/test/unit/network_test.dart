import 'dart:async';
import 'dart:convert';

import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/api_client.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/core/storage/token_pair.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

// The API client of `architecture.md` §5.3 against a fake transport (review M-08). These are
// the tests that would have caught the refresh deadlock (M-01): every request is bounded by
// [_deadline], so a request that hangs fails the test instead of hanging the suite.

const _deadline = Duration(seconds: 5);
const _env = AppEnvironment(flavor: 'test', apiBaseUrl: 'https://api.test/v1');
const _appVersion = '1.4.2';

const _signedIn = {'dilki.access_token': 'a1', 'dilki.refresh_token': 'r1'};
const _expiredToken = {
  'error': {'code': 'AUTH_TOKEN_EXPIRED', 'message': 'Token expired'},
};
const _newPair = {'access_token': 'a2', 'refresh_token': 'r2'};

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ResponseBody _error(int status, String code) => _json(status, {
  'error': {'code': code, 'message': code},
});

/// One request as the transport saw it (the headers are copied when it is sent).
class _Sent {
  _Sent(RequestOptions o) : path = o.path, method = o.method, headers = Map.of(o.headers), data = o.data;

  final String path;
  final String method;
  final Map<String, Object?> headers;
  final Object? data;

  String? get authorization => headers['Authorization'] as String?;
}

/// A transport that answers with [respond] and records every request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final FutureOr<ResponseBody> Function(RequestOptions options) respond;
  final sent = <_Sent>[];

  int calls(String path) => sent.where((s) => s.path == path).length;

  Iterable<_Sent> to(String path) => sent.where((s) => s.path == path);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(_Sent(options));
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

/// Secure storage in memory whose writes can be made to fail (a Keystore that lost its key).
class _MemoryStorage extends Fake implements FlutterSecureStorage {
  _MemoryStorage([Map<String, String> initial = const {}]) : values = {...initial};

  final Map<String, String> values;
  bool failWrites = false;
  Completer<void>? writeStarted;
  Completer<void>? resumeWrite;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<Map<String, String>> readAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => Map<String, String>.of(values);

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failWrites) throw PlatformException(code: 'KeyStoreException', message: 'write failed');
    if (key == 'dilki.access_token' && resumeWrite != null) {
      writeStarted!.complete();
      await resumeWrite!.future;
    }
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

/// Stops a header pass before it reads tokens, including the token client's retry.
class _DeviceGateStore extends SecureStore {
  _DeviceGateStore(super.storage, {this.gateOnCall = 1});
  final int gateOnCall;
  int calls = 0;
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<String> deviceId() async {
    if (++calls == gateOnCall) {
      started.complete();
      await release.future;
    }
    return '30000000-0000-4000-8000-000000000001';
  }
}

String _jwt(String subject, {String revision = '1'}) {
  String part(Object body) => base64Url.encode(utf8.encode(jsonEncode(body))).replaceAll('=', '');
  return '${part({'alg': 'none'})}.${part({'sub': subject, 'revision': revision})}.test-signature';
}

/// The client under test, its transport, its token store and the session-expired count.
class _Api {
  _Api(FutureOr<ResponseBody> Function(RequestOptions options) respond, {SecureStore? store, AppEnvironment env = _env})
    : adapter = _FakeAdapter(respond),
      store = store ?? SecureStore() {
    dio = buildApiClient(
      env: env,
      store: this.store,
      appVersion: _appVersion,
      languageCode: () => language,
      onSessionExpired: () => expired++,
      adapter: adapter,
    );
  }

  final _FakeAdapter adapter;
  final SecureStore store;
  late final Dio dio;
  String language = 'en';
  int expired = 0;

  Future<Response<Object?>> get(String path, {Options? options, Map<String, Object?>? query}) =>
      dio.get<Object?>(path, options: options, queryParameters: query).timeout(_deadline);
}

/// The failure a request ends with, as the repositories map it. Fails the test when the
/// request succeeds; a request that hangs fails it through the deadline.
Future<AppFailure> _failure(Future<Object?> request) async {
  try {
    await request.timeout(_deadline);
  } on DioException catch (e) {
    return AppFailure.from(e);
  }
  fail('the request succeeded');
}

Matcher _apiFailure(int status, String code) =>
    isA<ApiFailure>().having((f) => (f.status, f.code), 'status and code', (status, code));

/// Answers `/me` with 200 for the new access token and 401 for any other, and the refresh
/// with [refresh].
FutureOr<ResponseBody> Function(RequestOptions) _expiredSession(FutureOr<ResponseBody> Function() refresh) =>
    (o) => switch (o.path) {
      '/auth/refresh' => refresh(),
      _ => o.headers['Authorization'] == 'Bearer a2' ? _json(200, {'path': o.path}) : _json(401, _expiredToken),
    };

/// A device signed in with the pair a1 / r1 (a copy: the mock storage writes into the map).
void _signIn() => FlutterSecureStorage.setMockInitialValues({..._signedIn});

Future<void> _expectTokens(SecureStore store, (String, String)? pair) async {
  final inMemory = await store.readTokens();
  final saved = await SecureStore().readTokens();
  for (final tokens in [inMemory, saved]) {
    expect(tokens == null ? null : (tokens.accessToken, tokens.refreshToken), pair);
  }
}

void main() {
  for (final quickMatch in [false, true]) {
    test('a delayed ${quickMatch ? 'Quick Match' : 'direct call'} price cannot dial as the next account', () async {
      const a = '00000000-0000-4000-8000-000000000001';
      const b = '00000000-0000-4000-8000-000000000002';
      final store = SecureStore(_MemoryStorage());
      await store.writeTokens(TokenPair(accessToken: _jwt(a), refreshToken: 'refresh-a'));
      final price = Completer<ResponseBody>();
      final api = _Api((options) {
        if (options.path == '/wallet/pricing') return price.future;
        fail('A stale dial reached transport: ${options.path}');
      }, store: store);
      addTearDown(api.dio.close);
      final request = quickMatch
          ? MatchRemote(api.dio, accountId: a).start(MatchMode.voice, attemptId: 'attempt', languages: [])
          : CallsRemote(api.dio, localVoice: true, expectedAccountId: a).start(hostId: 'host', kind: CallKind.voice);
      final failure = expectLater(request, throwsA(isA<SecurityFailure>()));
      await pumpEventQueue();
      await store.writeTokens(TokenPair(accessToken: _jwt(b), refreshToken: 'refresh-b'));
      price.complete(_json(200, {'enabled': true, 'pricing_version': 'price-a'}));
      await failure;
      expect(api.adapter.sent.map((r) => r.path), ['/wallet/pricing']);
    });
  }
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('headers', () {
    test('generated bodyless completion omits content type while map requests infer JSON', () async {
      _signIn();
      final api = _Api((o) => _json(o.path.endsWith('/complete') ? 202 : 200, {}));
      final client = DilkiAuthClient(api.dio);
      await client.uploadsComplete('asset-id').timeout(_deadline);
      await client.usersSetRole({'role': 'HOST'}).timeout(_deadline);

      final [completion, role] = api.adapter.sent;
      expect(completion.path, '/uploads/asset-id/complete');
      expect(completion.method, 'POST');
      expect(completion.data, isNull);
      expect(completion.headers.keys.map((key) => key.toLowerCase()), isNot(contains(Headers.contentTypeHeader)));
      expect(completion.authorization, 'Bearer a1');
      expect(role.headers[Headers.contentTypeHeader], Headers.jsonContentType);
      expect(role.data, {'role': 'HOST'});
      expect(role.authorization, 'Bearer a1');
    });

    test('generated bodyless completion stays bodyless through token refresh and retry', () async {
      _signIn();
      final api = _Api((o) {
        if (o.path == '/auth/refresh') return _json(200, _newPair);
        return o.headers['Authorization'] == 'Bearer a2' ? _json(202, {}) : _json(401, _expiredToken);
      });
      await DilkiAuthClient(api.dio).uploadsComplete('asset-id').timeout(_deadline);

      final completions = api.adapter.to('/uploads/asset-id/complete');
      expect(completions.map((sent) => sent.authorization), ['Bearer a1', 'Bearer a2']);
      for (final completion in completions) {
        expect(completion.data, isNull);
        expect(completion.headers.keys.map((key) => key.toLowerCase()), isNot(contains(Headers.contentTypeHeader)));
      }
      final refresh = api.adapter.to('/auth/refresh').single;
      expect(refresh.headers[Headers.contentTypeHeader], Headers.jsonContentType);
      expect(refresh.data, {'refresh_token': 'r1'});
      expect(api.expired, 0);
      await _expectTokens(api.store, ('a2', 'r2'));
    });

    test('signed out: device id, app version and language; no Authorization', () async {
      final api = _Api((o) => _json(200, {}));
      await api.get('/config');
      final sent = api.adapter.sent.single;
      expect(sent.headers['X-Device-Id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(sent.headers['X-App-Version'], _appVersion);
      expect(sent.headers['Accept-Language'], 'en');
      expect(sent.headers.containsKey('Authorization'), isFalse);
    });

    test('signed in: the bearer token on authenticated calls only', () async {
      _signIn();
      final api = _Api((o) => _json(200, {}));
      await api.get('/auth/session');
      await api.get('/config', options: Options(extra: {'auth': false}));
      expect(api.adapter.sent.map((s) => s.authorization), ['Bearer a1', null]);
    });

    test('auth:false keeps an explicit token (POST /auth/logout of a device that already signed out)', () async {
      final api = _Api((o) => _json(200, {}));
      await api.dio
          .post<Object?>(
            '/auth/logout',
            options: Options(headers: {'Authorization': 'Bearer old'}, extra: {'auth': false}),
          )
          .timeout(_deadline);
      expect(api.adapter.sent.single.authorization, 'Bearer old');
    });

    test('the language is read for every request; the device id stays the same and is saved', () async {
      final api = _Api((o) => _json(200, {}));
      await api.get('/config');
      api.language = 'hi';
      await api.get('/config');
      final [first, second] = api.adapter.sent;
      expect([first.headers['Accept-Language'], second.headers['Accept-Language']], ['en', 'hi']);
      expect(second.headers['X-Device-Id'], first.headers['X-Device-Id']);
      expect(await SecureStore().deviceId(), first.headers['X-Device-Id'], reason: 'kept in secure storage');
    });

    test('an unconfigured build rejects every request with ConfigurationFailure, before the network', () async {
      final api = _Api(
        (o) => _json(200, {}),
        env: const AppEnvironment(flavor: 'prod', apiBaseUrl: ''),
      );
      expect(await _failure(api.dio.get<Object?>('/config')), isA<ConfigurationFailure>());
      expect(api.adapter.sent, isEmpty);
    });
  });

  group('token refresh (M-01)', () {
    test('a refresh response arriving after sign-out cannot restore tokens', () async {
      _signIn();
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      final api = _Api(
        _expiredSession(() {
          started.complete();
          return response.future;
        }),
      );
      final failure = _failure(api.get('/me'));
      await started.future;
      await api.store.clearTokens();
      response.complete(_json(200, _newPair));
      expect(await failure, _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      await _expectTokens(api.store, null);
      expect(api.expired, 0);
      expect(api.adapter.calls('/me'), 1);
    });

    for (final status in [200, 401]) {
      test('a stale refresh $status cannot overwrite or clear a newly signed-in session', () async {
        _signIn();
        final started = Completer<void>();
        final response = Completer<ResponseBody>();
        final api = _Api(
          _expiredSession(() {
            started.complete();
            return response.future;
          }),
        );
        final failure = _failure(api.get('/me'));
        await started.future;
        await api.store.clearTokens();
        await api.store.writeTokens(
          const TokenPair(accessToken: 'new-login-access', refreshToken: 'new-login-refresh'),
        );
        response.complete(_json(status, status == 200 ? _newPair : _expiredToken));
        expect(await failure, _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
        await _expectTokens(api.store, ('new-login-access', 'new-login-refresh'));
        expect(api.expired, 0);
      });
    }

    test('sign-out during a refresh storage write also removes the persisted tokens', () async {
      final storage = _MemoryStorage(_signedIn)
        ..writeStarted = Completer<void>()
        ..resumeWrite = Completer<void>();
      final store = SecureStore(storage);
      final api = _Api(_expiredSession(() => _json(200, _newPair)), store: store);
      final failure = _failure(api.get('/me'));
      await storage.writeStarted!.future;
      final signedOut = store.clearTokens();
      storage.resumeWrite!.complete();
      await signedOut;
      expect(await failure, _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      expect(await store.readTokens(), isNull);
      expect(await SecureStore(storage).readTokens(), isNull);
      expect(api.expired, 0);
    });

    test('refresh 200: saves the new pair and sends the call again with the new token', () async {
      _signIn();
      final api = _Api(_expiredSession(() => _json(200, _newPair)));
      final res = await api.dio.post<Object?>('/me/settings', data: {'quiet': true}).timeout(_deadline);

      expect(res.statusCode, 200);
      expect(res.data, {'path': '/me/settings'});
      expect(res.requestOptions.extra['retried'], isTrue);
      expect(api.adapter.calls('/auth/refresh'), 1);
      final refresh = api.adapter.to('/auth/refresh').single;
      expect(refresh.data, {'refresh_token': 'r1'});
      expect(refresh.authorization, isNull, reason: 'the refresh call is not authenticated');
      final calls = api.adapter.to('/me/settings').toList();
      expect(calls.map((s) => s.authorization), ['Bearer a1', 'Bearer a2']);
      expect(
        [calls.last.method, calls.last.data],
        [
          'POST',
          {'quiet': true},
        ],
        reason: 'the same call again',
      );
      await _expectTokens(api.store, ('a2', 'r2'));
      expect(api.expired, 0);
    });

    for (final status in [401]) {
      test('refresh rejected ($status): tokens cleared, session ended once, the original 401 surfaces', () async {
        _signIn();
        final api = _Api(_expiredSession(() => _error(status, 'AUTH_REFRESH_INVALID')));
        expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
        expect(api.adapter.calls('/auth/refresh'), 1);
        expect(api.adapter.calls('/me'), 1, reason: 'no retry without tokens');
        await _expectTokens(api.store, null);
        expect(api.expired, 1);
      });
    }

    test('refresh times out: tokens kept, the original 401 surfaces, no hang', () async {
      _signIn();
      final api = _Api((o) {
        if (o.path == '/auth/refresh') {
          throw DioException(requestOptions: o, type: DioExceptionType.receiveTimeout);
        }
        return _json(401, _expiredToken);
      });
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      await _expectTokens(api.store, ('a1', 'r1'));
      expect(api.expired, 0);
    });

    test('refresh without a connection: tokens kept, the original 401 surfaces', () async {
      _signIn();
      final api = _Api((o) {
        if (o.path == '/auth/refresh') throw DioException.connectionError(requestOptions: o, reason: 'offline');
        return _json(401, _expiredToken);
      });
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      await _expectTokens(api.store, ('a1', 'r1'));
      expect(api.expired, 0);
    });

    for (final status in [400, 403, 408, 422, 429, 500, 503]) {
      test('refresh $status is not a rejection: tokens kept, the original 401 surfaces', () async {
        _signIn();
        final api = _Api(_expiredSession(() => _error(status, 'SERVER_BUSY')));
        expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
        await _expectTokens(api.store, ('a1', 'r1'));
        expect(api.expired, 0);
      });
    }

    test('refresh 200 without tokens (contract): the session ends, the original 401 surfaces', () async {
      _signIn();
      final api = _Api(_expiredSession(() => _json(200, {'access_token': 'a2'})));
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      await _expectTokens(api.store, null);
      expect(api.expired, 1);
    });

    test('refreshed tokens that cannot be saved (StorageFailure): the session ends', () async {
      final storage = _MemoryStorage(_signedIn);
      final store = SecureStore(storage);
      await store.readTokens();
      storage.failWrites = true;
      final api = _Api(_expiredSession(() => _json(200, _newPair)), store: store);
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      expect(await store.readTokens(), isNull);
      expect(storage.values.keys, isNot(contains('dilki.access_token')));
      expect(api.expired, 1);
    });

    test('the retry fails with 500: the 500 surfaces, no hang', () async {
      _signIn();
      final api = _Api(
        (o) => switch (o.path) {
          '/auth/refresh' => _json(200, _newPair),
          _ => o.headers['Authorization'] == 'Bearer a2' ? _error(500, 'SERVER_ERROR') : _json(401, _expiredToken),
        },
      );
      expect(await _failure(api.get('/me')), _apiFailure(500, 'SERVER_ERROR'));
      expect(api.adapter.calls('/me'), 2);
      await _expectTokens(api.store, ('a2', 'r2'));
    });

    test('the retry fails with 401 again: it surfaces, with one refresh and no loop', () async {
      _signIn();
      final api = _Api((o) => o.path == '/auth/refresh' ? _json(200, _newPair) : _json(401, _expiredToken));
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      expect(api.adapter.calls('/auth/refresh'), 1);
      expect(api.adapter.calls('/me'), 2);
    });

    test('five concurrent 401s: exactly one refresh, all five sent again and resolved', () async {
      _signIn();
      // The five first answers wait until all five calls are out, so all five fail with the
      // old token before the refresh runs.
      final allOut = Completer<void>();
      var withOldToken = 0;
      final api = _Api((o) async {
        if (o.path == '/auth/refresh') return _json(200, _newPair);
        if (o.headers['Authorization'] == 'Bearer a2') return _json(200, {'n': o.queryParameters['n']});
        if (++withOldToken == 5) allOut.complete();
        await allOut.future;
        return _json(401, _expiredToken);
      });

      final results = await Future.wait([
        for (var n = 1; n <= 5; n++) api.get('/me', query: {'n': '$n'}),
      ]).timeout(_deadline);

      expect(results.map((r) => (r.data! as Map)['n']), ['1', '2', '3', '4', '5']);
      expect(api.adapter.calls('/auth/refresh'), 1);
      expect(api.adapter.to('/me').map((s) => s.authorization), [
        ...List.filled(5, 'Bearer a1'),
        ...List.filled(5, 'Bearer a2'),
      ]);
      expect(api.expired, 0);
    });

    test('five concurrent 401s and a rejected refresh: one refresh, the session ends once, all five fail', () async {
      _signIn();
      final allOut = Completer<void>();
      var calls = 0;
      final api = _Api((o) async {
        if (o.path == '/auth/refresh') return _error(401, 'AUTH_REFRESH_INVALID');
        if (++calls == 5) allOut.complete();
        await allOut.future;
        return _json(401, _expiredToken);
      });

      final failures = await Future.wait([for (var n = 0; n < 5; n++) _failure(api.dio.get<Object?>('/me'))]);

      expect(failures, everyElement(_apiFailure(401, 'AUTH_TOKEN_EXPIRED')));
      expect(api.adapter.calls('/auth/refresh'), 1);
      expect(api.adapter.calls('/me'), 5);
      expect(api.expired, 1);
      await _expectTokens(api.store, null);
    });

    test('a failed refresh leaves the client working: later errors surface and a later 401 refreshes again', () async {
      _signIn();
      var refreshOk = false;
      final api = _Api(
        (o) => switch (o.path) {
          '/auth/refresh' => refreshOk ? _json(200, _newPair) : _error(503, 'SERVER_BUSY'),
          '/down' => _error(503, 'SERVER_BUSY'),
          _ => o.headers['Authorization'] == 'Bearer a2' ? _json(200, {}) : _json(401, _expiredToken),
        },
      );
      expect(await _failure(api.get('/me')), _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      expect(await _failure(api.get('/down')), _apiFailure(503, 'SERVER_BUSY'));
      refreshOk = true;
      expect((await api.get('/me')).statusCode, 200);
      expect(api.adapter.calls('/auth/refresh'), 2);
    });

    test('auth:false calls are never refreshed', () async {
      _signIn();
      final api = _Api((o) => _error(401, 'AUTH_OTP_INVALID'));
      final call = api.dio.post<Object?>('/auth/otp/verify', options: Options(extra: {'auth': false}));
      expect(await _failure(call), _apiFailure(401, 'AUTH_OTP_INVALID'));
      expect(api.adapter.calls('/auth/refresh'), 0);
      await _expectTokens(api.store, ('a1', 'r1'));
    });

    test('a 401 while signed out is passed on without a refresh', () async {
      final api = _Api((o) => _error(401, 'AUTH_UNAUTHENTICATED'));
      expect(await _failure(api.get('/auth/session')), _apiFailure(401, 'AUTH_UNAUTHENTICATED'));
      expect(api.adapter.calls('/auth/refresh'), 0);
      expect(api.expired, 0);
    });

    test('other errors are passed on untouched', () async {
      _signIn();
      final api = _Api((o) => _error(500, 'SERVER_ERROR'));
      expect(await _failure(api.get('/me')), _apiFailure(500, 'SERVER_ERROR'));
      expect(api.adapter.calls('/auth/refresh'), 0);
    });
  });

  group('account-scoped chat requests', () {
    const accountA = '00000000-0000-4000-8000-000000000001';
    const accountB = '00000000-0000-4000-8000-000000000002';
    const path = '/chats/thread-a/messages';
    final options = Options(extra: {'expectedAccountId': accountA});

    test('matching account JWT sends normally and a mismatched account never reaches transport', () async {
      final tokenA = _jwt(accountA), tokenB = _jwt(accountB);
      final store = SecureStore(_MemoryStorage());
      await store.writeTokens(TokenPair(accessToken: tokenA, refreshToken: 'refresh-a'));
      final api = _Api((_) => _json(200, {}), store: store);
      expect((await api.get(path, options: options)).statusCode, 200);
      expect(api.adapter.sent.single.authorization, 'Bearer $tokenA');
      await store.clearTokens();
      await store.writeTokens(TokenPair(accessToken: tokenB, refreshToken: 'refresh-b'));
      expect(await _failure(api.get(path, options: options)), isA<SecurityFailure>());
      expect(api.adapter.sent, hasLength(1));
      expect(api.expired, 0);
    });

    test('a queued account-A send cannot acquire account-B credentials', () async {
      final tokenA = _jwt(accountA), tokenB = _jwt(accountB);
      final store = _DeviceGateStore(_MemoryStorage());
      await store.writeTokens(TokenPair(accessToken: tokenA, refreshToken: 'refresh-a'));
      final api = _Api((_) => _json(200, {}), store: store);
      final failure = _failure(api.dio.post<Object?>(path, data: {'text': 'Private A message'}, options: options));
      await store.started.future.timeout(_deadline);
      await store.clearTokens();
      await store.writeTokens(TokenPair(accessToken: tokenB, refreshToken: 'refresh-b'));
      store.release.complete();
      expect(await failure, isA<SecurityFailure>());
      expect(api.adapter.sent, isEmpty);
      expect((await store.readTokens())!.accessToken, tokenB);
      expect(api.expired, 0);
    });

    test('a late account-A 401 cannot refresh or retry under account B', () async {
      final tokenA = _jwt(accountA), tokenB = _jwt(accountB);
      final store = SecureStore(_MemoryStorage());
      await store.writeTokens(TokenPair(accessToken: tokenA, refreshToken: 'refresh-a'));
      final sent = Completer<void>(), reply = Completer<ResponseBody>();
      final api = _Api((_) {
        sent.complete();
        return reply.future;
      }, store: store);
      final failure = _failure(api.get(path, options: options));
      await sent.future.timeout(_deadline);
      await store.clearTokens();
      await store.writeTokens(TokenPair(accessToken: tokenB, refreshToken: 'refresh-b'));
      reply.complete(_json(401, _expiredToken));
      expect(await failure, _apiFailure(401, 'AUTH_TOKEN_EXPIRED'));
      expect(api.adapter.to(path).map((request) => request.authorization), ['Bearer $tokenA']);
      expect(api.adapter.calls('/auth/refresh'), 0);
      expect((await store.readTokens())!.accessToken, tokenB);
      expect(api.expired, 0);
    });

    test('account switch after refresh cannot authenticate the retry as the next account', () async {
      final tokenA = _jwt(accountA), tokenA2 = _jwt(accountA, revision: '2'), tokenB = _jwt(accountB);
      final store = _DeviceGateStore(_MemoryStorage(), gateOnCall: 3);
      await store.writeTokens(TokenPair(accessToken: tokenA, refreshToken: 'refresh-a'));
      final api = _Api(
        (request) => request.path == '/auth/refresh'
            ? _json(200, {'access_token': tokenA2, 'refresh_token': 'refresh-a2'})
            : _json(401, _expiredToken),
        store: store,
      );
      final failure = _failure(api.get(path, options: options));
      await store.started.future.timeout(_deadline);
      await store.clearTokens();
      await store.writeTokens(TokenPair(accessToken: tokenB, refreshToken: 'refresh-b'));
      store.release.complete();
      expect(await failure, isA<SecurityFailure>());
      expect(api.adapter.calls('/auth/refresh'), 1);
      expect(api.adapter.to(path).map((request) => request.authorization), ['Bearer $tokenA']);
      expect((await store.readTokens())!.accessToken, tokenB);
      expect(api.expired, 0);
    });

    test('missing or unreadable account token fails closed for scoped chat work', () async {
      final store = SecureStore(_MemoryStorage());
      final api = _Api((_) => _json(200, {}), store: store);
      expect(await _failure(api.get(path, options: options)), isA<SecurityFailure>());
      await store.writeTokens(const TokenPair(accessToken: 'not-a-jwt', refreshToken: 'refresh-a'));
      expect(await _failure(api.get(path, options: options)), isA<SecurityFailure>());
      expect(api.adapter.sent, isEmpty);
    });
  });
}
