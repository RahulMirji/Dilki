import 'package:dio/dio.dart';

import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';

/// The auth and app-config endpoints of `architecture.md` §7.3 used by UI Phase 1.
/// Every method throws an [AppFailure].
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  Future<RemoteConfig> getConfig() => _call(() async {
    final res = await _dio.get<Object?>('/config', options: Options(extra: {'auth': false}));
    return RemoteConfig.fromJson(res.data);
  });

  Future<SessionInfo> getSession() => _call(() async {
    final res = await _dio.get<Object?>('/auth/session');
    return SessionInfo.fromJson(Json.of(res.data));
  });

  Future<OtpSent> sendOtp(String e164) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/otp/send',
      data: {'phone': e164},
      options: Options(extra: {'auth': false}),
    );
    return OtpSent.fromJson(res.data);
  });

  Future<OtpVerified> verifyOtp(String e164, String code) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/otp/verify',
      data: {'phone': e164, 'code': code},
      options: Options(extra: {'auth': false}),
    );
    return OtpVerified.fromJson(res.data);
  });

  Future<void> logout() => _call(() async {
    await _dio.post<Object?>('/auth/logout');
  });
}
