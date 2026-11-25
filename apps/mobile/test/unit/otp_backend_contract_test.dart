import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/auth/data/auth_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_remote.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const session = {
  'status': 'ACTIVE',
  'role': 'USER',
  'onboarding_step': 'GENDER',
  'legal_acceptance_required': true,
  'strike_pending': false,
  'restriction': null,
  'deletion': null,
};

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);
  Object? body;
  RequestOptions? sent;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('logout sends the saved refresh token without starting a refresh request', () async {
    final adapter = _Adapter(null);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/v1'))..httpClientAdapter = adapter;
    await AuthRemote(dio).logout('expired-access', refreshToken: 'saved-refresh');
    expect(adapter.sent!.path, '/auth/logout');
    expect(adapter.sent!.data, {'refresh_token': 'saved-refresh'});
    expect(adapter.sent!.extra['auth'], isFalse);
  });

  test('real verification submits device metadata and parses the nested session', () async {
    final adapter = _Adapter({
      'access_token': 'test-access',
      'refresh_token': 'test-refresh',
      'expires_in': 900,
      'is_new_user': true,
      'session': session,
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/v1'))..httpClientAdapter = adapter;
    final api = AuthRemote(
      dio,
      device: () async => {'id': 'install-id', 'platform': 'ANDROID', 'app_version': '1.0.0'},
    );
    final result = await api.verifyOtp('+919876543210', '000123');
    expect((adapter.sent!.data as Map)['device'], {'id': 'install-id', 'platform': 'ANDROID', 'app_version': '1.0.0'});
    expect(adapter.sent!.extra['auth'], isFalse);
    expect(result.session.legalAcceptanceRequired, isTrue);
    adapter.body = {
      'user': {'id': 'user-id'},
      'session': session,
    };
    expect((await api.getSession()).onboardingStep.name, 'gender');
    adapter.body = session;
    expect((await api.getSession()).status.name, 'active');
  });

  test('server deadlines compensate for device clock skew', () {
    final sent = OtpSent.fromJson({
      'resend_after': 60,
      'expires_in': 300,
      'server_time': '2026-11-25T00:00:10.000Z',
      'resend_at': '2026-11-25T00:01:00.000Z',
      'expires_at': '2026-11-25T00:05:00.000Z',
    });
    final local = DateTime.utc(2026, 11, 25, 2);
    expect(sent.resendDeadline(local), local.add(const Duration(seconds: 50)));
  });

  test('both real and mock OTP errors expose attempts remaining', () {
    ApiFailure failure(Map<String, Object?> fields) => ApiFailure.fromResponse(
      Response<Object?>(
        requestOptions: RequestOptions(path: '/auth/otp/verify'),
        statusCode: 422,
        data: {
          'error': {'code': 'AUTH_OTP_INVALID', ...fields},
        },
      ),
    );
    expect(
      failure({
        'details': {'attempts_left': 3},
      }).attemptsLeft,
      3,
    );
    expect(failure({'attempts_left': 2}).attemptsLeft, 2);
  });

  test('invalid generated transport responses remain contract failures', () async {
    final adapter = _Adapter({'wrong': 'shape'});
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/v1'))..httpClientAdapter = adapter;
    expect(AuthRemote(dio).getSession(), throwsA(isA<ContractFailure>()));
  });
}
