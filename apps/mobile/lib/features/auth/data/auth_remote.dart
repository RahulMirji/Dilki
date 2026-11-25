import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dio/dio.dart';

/// [AuthRepository] over the API client.
class AuthRemote implements AuthRepository {
  AuthRemote(Dio dio, {this.device}) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;
  final Future<Map<String, Object?>> Function()? device;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<SessionInfo> getSession() => _call(() async {
    final body = await _client.authGetSession();
    final json = Json.of(body);
    return SessionInfo.fromJson(json.objOrNull('session') ?? json);
  });

  @override
  Future<OtpSent> sendOtp(String e164) => _call(() async {
    return OtpSent.fromJson(await _client.authSendOtp({'phone': e164}));
  });

  @override
  Future<OtpVerified> verifyOtp(String e164, String code) => _call(() async {
    return OtpVerified.fromJson(
      await _client.authVerifyOtp({'phone': e164, 'code': code, if (device != null) 'device': await device!()}),
    );
  });

  @override
  Future<void> logout(String accessToken, {String? refreshToken}) => _call(() async {
    // `auth: false`: the header interceptor leaves this explicit token alone.
    await _client.authLogout({'refresh_token': ?refreshToken}, headers: {'Authorization': 'Bearer $accessToken'});
  });
}
