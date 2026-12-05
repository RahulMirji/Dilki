import 'dart:convert';

import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/core/storage/token_pair.dart';
import 'package:dio/dio.dart';

/// Builds the API client (`architecture.md` §5.3): base URL from the environment, the
/// standard headers on every request, and one shared token refresh on a 401.
///
/// Requests that must not carry the access token pass `Options(extra: {'auth': false})`.
/// [onSessionExpired] runs when the server rejected the refresh token (the tokens are
/// cleared by then); the session controller signs the user out from there.
/// [adapter] replaces the HTTP transport (tests).
Dio buildApiClient({
  required AppEnvironment env,
  required SecureStore store,
  required String appVersion,
  required String Function() languageCode,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
  Future<String?> Function()? appCheckToken,
}) {
  BaseOptions options() => BaseOptions(
    baseUrl: env.apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
    // Dio infers JSON for map payloads. Bodyless requests must not advertise an empty JSON document.
    responseType: ResponseType.json,
  );
  final headers = _HeaderInterceptor(
    env: env,
    store: store,
    appVersion: appVersion,
    languageCode: languageCode,
    appCheckToken: appCheckToken,
  );

  // The refresh call and the retry go through a second client that has the headers but not
  // the refresh interceptor. A failure there can never wait in the queue behind the request
  // that is waiting for it, which deadlocked every later error (review M-01).
  final tokenDio = Dio(options())..interceptors.add(headers);
  final dio = Dio(options())
    ..interceptors.add(headers)
    ..interceptors.add(_RefreshInterceptor(tokenDio, store, onSessionExpired));
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
    tokenDio.httpClientAdapter = adapter;
  }
  return dio;
}

/// `X-Device-Id`, `X-App-Version`, `Accept-Language` and the bearer token.
class _HeaderInterceptor extends Interceptor {
  _HeaderInterceptor({
    required this.env,
    required this.store,
    required this.appVersion,
    required this.languageCode,
    this.appCheckToken,
  });

  final AppEnvironment env;
  final SecureStore store;
  final String appVersion;
  final String Function() languageCode;
  final Future<String?> Function()? appCheckToken;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!env.isConfigured) {
      return handler.reject(DioException(requestOptions: options, error: const ConfigurationFailure()));
    }
    // SecureStore never throws on reads (it falls back to "signed out" / a per-run id).
    options.headers['X-Device-Id'] = await store.deviceId();
    options.headers['X-App-Version'] = appVersion;
    options.headers['Accept-Language'] = languageCode();
    if (appCheckToken != null && options.path.startsWith('/auth/')) {
      try {
        final token = await appCheckToken!();
        if (token != null) options.headers['X-App-Check'] = token;
      } on Object {
        return handler.reject(DioException(requestOptions: options, error: const SecurityFailure()));
      }
    }
    if (options.extra['auth'] != false) {
      final tokens = await store.readTokens();
      if (!_matchesAccount(options, tokens?.accessToken)) {
        return handler.reject(DioException(requestOptions: options, error: const SecurityFailure()));
      }
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      } else {
        options.headers.remove('Authorization');
      }
    }
    handler.next(options);
  }
}

/// On a 401 from an authenticated call, refreshes the token pair once and retries the call.
/// Calls that fail while a refresh runs wait for it (queued) and then retry with the new
/// token, so five concurrent 401s cause one refresh.
///
/// A refresh rejected with 401 clears the tokens and calls `onSessionExpired`;
/// the original 401 is passed on. A refresh that fails for another reason (offline, 5xx)
/// keeps the tokens, so the next call can try again.
class _RefreshInterceptor extends QueuedInterceptor {
  _RefreshInterceptor(this._tokenDio, this._store, this._onSessionExpired);

  final Dio _tokenDio;
  final SecureStore _store;
  final void Function() _onSessionExpired;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra['auth'] == false || options.extra['retried'] == true) {
      return handler.next(err);
    }
    final tokens = await _store.readTokens();
    if (tokens == null) return handler.next(err);
    if (!_matchesAccount(options, tokens.accessToken)) return handler.next(err);

    if (options.headers['Authorization'] != 'Bearer ${tokens.accessToken}') {
      // Another call refreshed while this one waited in the queue.
      return _retry(options, handler);
    }
    final revision = _store.tokenRevision;
    try {
      final res = await _tokenDio.post<Object?>(
        '/auth/refresh',
        data: {'refresh_token': tokens.refreshToken},
        options: Options(extra: {'auth': false}),
      );
      final saved = await _store.replaceTokensIfCurrent(
        tokens.refreshToken,
        revision,
        TokenPair.fromJson(Json.of(res.data)),
      );
      if (!saved) return handler.next(err);
    } on DioException catch (e) {
      if (_rejected(e.response?.statusCode)) await _expire(tokens.refreshToken, revision);
      return handler.next(err);
    } on AppFailure {
      // A refresh body without tokens (contract) or tokens that cannot be saved.
      final current = await _store.readTokens();
      if (_store.tokenRevision == revision + 1 && current == null) {
        _onSessionExpired();
      } else {
        await _expire(tokens.refreshToken, revision);
      }
      return handler.next(err);
    }
    return _retry(options, handler);
  }

  static bool _rejected(int? status) => status == 401;

  Future<void> _expire(String refreshToken, int revision) async {
    if (await _store.clearTokensIfCurrent(refreshToken, revision) && _store.tokenRevision == revision + 1) {
      _onSessionExpired();
    }
  }

  /// Sends [options] again through the token client; its header interceptor puts the
  /// current access token on it.
  Future<void> _retry(RequestOptions options, ErrorInterceptorHandler handler) async {
    try {
      final res = await _tokenDio.fetch<Object?>(options.copyWith(extra: {...options.extra, 'retried': true}));
      handler.resolve(res);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// Durable chat work belongs to its original account even if a queued request outlives logout.
bool _matchesAccount(RequestOptions options, String? token) {
  final expected = options.extra['expectedAccountId'];
  if (expected == null) return true;
  if (token == null) return false;
  try {
    final body = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))));
    return body is Map && body['sub'] == expected;
  } on Object {
    return false;
  }
}
