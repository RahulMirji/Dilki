import 'package:dio/dio.dart';
import 'package:frndu_mobile/core/env/app_environment.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/storage/secure_store.dart';
import 'package:frndu_mobile/core/storage/token_pair.dart';

/// Builds the API client (`architecture.md` §5.3): base URL from the environment, the
/// standard headers on every request, and one shared token refresh on a 401.
///
/// Requests that must not carry the access token pass `Options(extra: {'auth': false})`.
Dio buildApiClient({
  required AppEnvironment env,
  required SecureStore store,
  required String appVersion,
  required String Function() languageCode,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!env.isConfigured) {
          return handler.reject(DioException(requestOptions: options, error: const ConfigurationFailure()));
        }
        options.headers['X-Device-Id'] = await store.deviceId();
        options.headers['X-App-Version'] = appVersion;
        options.headers['Accept-Language'] = languageCode();
        if (options.extra['auth'] != false) {
          final tokens = await store.readTokens();
          if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
        }
        handler.next(options);
      },
    ),
  );
  dio.interceptors.add(_RefreshInterceptor(dio, store));
  return dio;
}

/// On a 401 from an authenticated call, refreshes the token pair once and retries the call.
/// Calls that fail while a refresh runs wait for it (queued) and then retry with the new
/// token. If the refresh fails, the tokens are cleared and the original 401 is passed on.
class _RefreshInterceptor extends QueuedInterceptor {
  _RefreshInterceptor(this._dio, this._store);

  final Dio _dio;
  final SecureStore _store;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra['auth'] == false || options.extra['retried'] == true) {
      return handler.next(err);
    }
    final tokens = await _store.readTokens();
    if (tokens == null) return handler.next(err);

    final sentWith = options.headers['Authorization'];
    if (sentWith != 'Bearer ${tokens.accessToken}') {
      // Another call refreshed while this one waited in the queue.
      return _retry(options, tokens, handler);
    }
    final TokenPair fresh;
    try {
      final res = await _dio.post<Object?>(
        '/auth/refresh',
        data: {'refresh_token': tokens.refreshToken},
        options: Options(extra: {'auth': false}),
      );
      fresh = TokenPair.fromJson(Json.of(res.data));
    } on Object {
      await _store.clearTokens();
      return handler.next(err);
    }
    await _store.writeTokens(fresh);
    return _retry(options, fresh, handler);
  }

  Future<void> _retry(RequestOptions options, TokenPair tokens, ErrorInterceptorHandler handler) async {
    try {
      final res = await _dio.fetch<Object?>(
        options.copyWith(
          headers: {...options.headers, 'Authorization': 'Bearer ${tokens.accessToken}'},
          extra: {...options.extra, 'retried': true},
        ),
      );
      handler.resolve(res);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
