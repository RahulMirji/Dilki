import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the step-up protects; the server scopes the token to it.
enum StepUpPurpose {
  withdrawal('WITHDRAWAL'),
  payoutMethodChange('PAYOUT_METHOD_CHANGE'),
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
    final id = j.str('challenge_id'), destination = j.str('masked_destination');
    if (id.isEmpty || destination.trim().isEmpty) throw const ContractFailure('Invalid step-up challenge');
    return StepUpChallenge(
      id: id,
      maskedDestination: destination,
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

/// A sheet can retire immediately when the authenticated account behind its API changes.
abstract interface class AccountBoundStepUpApi implements StepUpApi {
  String? get accountId;
  bool get isActive;
  Stream<void> get retired;
}

class StepUpRemote implements AccountBoundStepUpApi {
  StepUpRemote(this._dio, this.purpose, {this.accountId, this.intentId, this.isCurrentAccount});

  final Dio _dio;
  final StepUpPurpose purpose;
  @override
  final String? accountId;
  final String? intentId;
  final bool Function()? isCurrentAccount;
  final _retired = StreamController<void>.broadcast(sync: true);
  bool _closed = false;

  @override
  bool get isActive => !_closed && accountId != null && accountId!.isNotEmpty && (isCurrentAccount?.call() ?? true);
  @override
  Stream<void> get retired => _retired.stream;

  Options get _options => Options(extra: {'expectedAccountId': accountId});
  Map<String, Object?> get _binding => {
    'purpose': purpose.wire,
    if (purpose != StepUpPurpose.accountDeletion) 'intent_id': intentId,
  };

  void _assertAccount() {
    if (!isActive) throw const CancelledFailure();
    if (purpose != StepUpPurpose.accountDeletion && (intentId == null || intentId!.isEmpty)) {
      throw const ContractFailure('Financial step-up requires a prepared intent');
    }
  }

  StepUpChallenge _challenge(Json json) {
    if (purpose != StepUpPurpose.accountDeletion && json.str('intent_id') != intentId) {
      throw const ContractFailure('Step-up challenge belongs to another intent');
    }
    return StepUpChallenge.fromJson(json.obj('challenge'));
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      _assertAccount();
      final result = await run();
      _assertAccount();
      return result;
    } on Object catch (e) {
      _assertAccount();
      throw AppFailure.from(e);
    }
  }

  @override
  Future<StepUpChallenge> send() => _call(() async {
    try {
      final res = await _dio.post<Object?>('/auth/step-up/send', data: _binding, options: _options);
      return _challenge(Json.of(res.data));
    } on Object catch (error) {
      final failure = AppFailure.from(error);
      // An uncertain SMS send can still arrive. Only the server's validated, intent-bound
      // challenge metadata permits verification; no challenge is invented after a timeout.
      if (failure is ApiFailure && failure.code == 'AUTH_OTP_SEND_FAILED' && failure.details['challenge'] != null) {
        return _challenge(Json.of(failure.details));
      }
      throw failure;
    }
  });

  @override
  Future<String> verify(String challengeId, String code) => _call(() async {
    final res = await _dio.post<Object?>(
      '/auth/step-up/verify',
      data: {..._binding, 'challenge_id': challengeId, 'code': code},
      options: _options,
    );
    final token = Json.of(res.data).str('step_up_token');
    if (token.isEmpty) throw const ContractFailure('"step_up_token" must not be empty');
    return token;
  });

  void dispose() {
    if (_closed) return;
    _closed = true;
    _retired.add(null);
    unawaited(_retired.close());
  }
}

StepUpApi _boundStepUp(Ref ref, StepUpPurpose purpose, {String? intentId}) {
  final account = ref.watch(chatAccountProvider);
  final remote = StepUpRemote(
    ref.watch(dioProvider),
    purpose,
    accountId: account,
    intentId: intentId,
    isCurrentAccount: () => ref.read(chatAccountProvider) == account,
  );
  ref.onDispose(remote.dispose);
  return remote;
}

final stepUpApiProvider = Provider.family<StepUpApi, StepUpPurpose>((ref, purpose) => _boundStepUp(ref, purpose));

typedef StepUpIntent = ({StepUpPurpose purpose, String intentId});

/// Financial confirmations use the immutable intent prepared before opening the OTP sheet.
final intentStepUpApiProvider = Provider.family<StepUpApi, StepUpIntent>(
  (ref, action) => _boundStepUp(ref, action.purpose, intentId: action.intentId),
);

/// No biometric step-up ships in Launch (no device-key enrolment yet); a build that adds one overrides this.
final biometricStepUpProvider = Provider<BiometricStepUp?>((ref) => null);
