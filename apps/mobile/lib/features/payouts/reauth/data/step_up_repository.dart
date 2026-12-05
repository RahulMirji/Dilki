import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the step-up protects; the server scopes the token to it.
enum StepUpPurpose {
  withdrawal('WITHDRAWAL'),
  accountDeletion('ACCOUNT_DELETION');

  const StepUpPurpose(this.wire);

  final String wire;
}

/// A code sent for one step-up: where it went (masked by the server), its length and when a new
/// one may be requested.
class StepUpChallenge {
  const StepUpChallenge({
    required this.id,
    required this.maskedDestination,
    required this.codeLength,
    required this.resendAfter,
  });

  factory StepUpChallenge.fromJson(Json j) {
    final length = j.integer('code_length');
    if (length < 4 || length > 8) throw ContractFailure('"code_length" is out of range: $length');
    final resend = j.integer('resend_after_seconds');
    if (resend < 0) throw const ContractFailure('"resend_after_seconds" must not be negative');
    return StepUpChallenge(
      id: j.str('challenge_id'),
      maskedDestination: j.str('masked_destination'),
      codeLength: length,
      resendAfter: Duration(seconds: resend),
    );
  }

  final String id;
  final String maskedDestination;
  final int codeLength;
  final Duration resendAfter;
}

/// The step-up calls the sheet needs. Screens that protect an action (34, 42) pass one in.
abstract interface class StepUpApi {
  Future<StepUpChallenge> send();

  /// The step-up token for the protected request. Throws [ApiFailure] `AUTH_OTP_INVALID` (with
  /// `attempts_left`), `AUTH_OTP_EXPIRED` or `AUTH_OTP_LOCKED`.
  Future<String> verify(String challengeId, String code);
}

/// A device biometric check that ends in a step-up token. Null from [authenticate] means the
/// person cancelled or the sensor failed; the sheet then falls back to the code.
abstract interface class BiometricStepUp {
  Future<String?> authenticate();
}

class StepUpRemote implements StepUpApi {
  StepUpRemote(this._dio, this.purpose);

  final Dio _dio;
  final StepUpPurpose purpose;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<StepUpChallenge> send() => _call(() async {
    final res = await _dio.post<Object?>('/auth/step-up/send', data: {'purpose': purpose.wire});
    return StepUpChallenge.fromJson(Json.of(res.data).obj('challenge'));
  });

  @override
  Future<String> verify(String challengeId, String code) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/step-up/verify',
      data: {'purpose': purpose.wire, 'challenge_id': challengeId, 'code': code},
    );
    final token = Json.of(res.data).str('step_up_token');
    if (token.isEmpty) throw const ContractFailure('"step_up_token" must not be empty');
    return token;
  });
}

final stepUpApiProvider = Provider.family<StepUpApi, StepUpPurpose>(
  (ref, purpose) => StepUpRemote(ref.watch(dioProvider), purpose),
);

/// No biometric step-up ships in Launch (no device-key enrolment yet); a build that adds one overrides this.
final biometricStepUpProvider = Provider<BiometricStepUp?>((ref) => null);
