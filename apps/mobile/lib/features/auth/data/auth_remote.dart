import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dio/dio.dart';

/// [AuthRepository] over the API client.
class AuthRemote implements AuthRepository {
  AuthRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<SessionInfo> getSession() => _call(() async {
    final res = await _dio.get<Object?>('/auth/session');
    return SessionInfo.fromJson(Json.of(res.data));
  });

  @override
  Future<OtpSent> sendOtp(String e164) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/otp/send',
      data: {'phone': e164},
      options: Options(extra: {'auth': false}),
    );
    return OtpSent.fromJson(res.data);
  });

  @override
  Future<OtpVerified> verifyOtp(String e164, String code) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/otp/verify',
      data: {'phone': e164, 'code': code},
      options: Options(extra: {'auth': false}),
    );
    return OtpVerified.fromJson(res.data);
  });

  @override
  Future<void> logout(String accessToken) => _call(() async {
    await _dio.post<Object?>(
      '/auth/logout',
      // `auth: false`: the header interceptor leaves this explicit token alone.
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}, extra: {'auth': false}),
    );
  });
}
