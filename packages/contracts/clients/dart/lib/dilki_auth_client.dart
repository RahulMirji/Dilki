// Generated from packages/contracts/openapi.yaml. Regenerate with pnpm --filter @dilki/backend contract.
import 'package:dio/dio.dart';

class DilkiAuthClient {
  DilkiAuthClient(this._dio);
  final Dio _dio;

  Future<Object?> healthLive({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/health/live',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> healthReady({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/health/ready',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> configGet({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/config',

      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> devicesUpsert(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/devices',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> authSendOtp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/otp/send',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> authVerifyOtp(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/otp/verify',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> authRefresh(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/refresh',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<void> authLogout(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    await _dio.request<Object?>(
      '/auth/logout',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': false}),
    );

  }

  Future<Object?> authGetSession({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/auth/session',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> legalGetDocument(String type, {Map<String, String> headers = const {}, Map<String, Object?> query = const {}}) async {
    final response = await _dio.request<Object?>(
      '/legal/${Uri.encodeComponent(type)}',

      queryParameters: query,
      options: Options(method: 'GET', headers: headers, extra: {'auth': false}),
    );
    return response.data;
  }

  Future<Object?> legalAcceptDocuments(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/legal/accept',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersSetGender(Map<String, Object?> body, {Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/gender',
      data: body,
      options: Options(method: 'POST', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> usersGetMe({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/users/me',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }

  Future<Object?> profileGetOptions({Map<String, String> headers = const {}}) async {
    final response = await _dio.request<Object?>(
      '/profile/options',

      options: Options(method: 'GET', headers: headers, extra: {'auth': !headers.containsKey('Authorization')}),
    );
    return response.data;
  }
}
