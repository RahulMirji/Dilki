import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

// 42 Account Deletion: the step-up code and `POST /account/delete` with OTP re-auth
// (`architecture.md` §7.3 and §8; draft contract in tool/mock_api/modules/settings.md).
// The deletion details (balance, pending payout) come from the 03A `AccountApi`.

/// `POST /account/delete/otp`: a code was sent to the account's phone.
class DeletionCode {
  const DeletionCode({required this.phoneDisplay, required this.resendAfter, required this.length});

  factory DeletionCode.fromJson(Object? body) {
    final j = Json.of(body);
    final resend = j.integer('resend_after');
    final length = j.integer('length');
    if (resend < 0) throw const ContractFailure('"resend_after" must not be negative');
    if (length < 4 || length > 8) throw ContractFailure('"length" must be 4 to 8, got $length');
    final phone = j.str('phone_display');
    if (phone.trim().isEmpty) throw const ContractFailure('"phone_display" is empty');
    return DeletionCode(
      phoneDisplay: phone,
      resendAfter: Duration(seconds: resend),
      length: length,
    );
  }

  /// The masked or formatted number as the server shows it ("+91 98765 43210").
  final String phoneDisplay;

  /// How long until another code may be requested.
  final Duration resendAfter;

  /// Digits in the code.
  final int length;
}

/// `POST /account/delete`: the account is `DELETING` until [deleteAt].
class DeletionScheduled {
  const DeletionScheduled({required this.deleteAt});

  factory DeletionScheduled.fromJson(Object? body) {
    final at = Json.of(body).dateTimeOrNull('delete_at');
    if (at == null) throw const ContractFailure('"delete_at" is required');
    return DeletionScheduled(deleteAt: at);
  }

  /// When the account is permanently deleted (UTC instant).
  final DateTime deleteAt;
}

abstract interface class DeletionRepository {
  /// A pending payout blocks deletion (409).
  static const payoutPending = 'ACCOUNT_PAYOUT_PENDING';

  /// Sends a step-up code. Throws only [AppFailure]s (`AUTH_OTP_RATE_LIMITED`, `AUTH_OTP_SEND_FAILED`).
  Future<DeletionCode> sendCode();

  /// Schedules the deletion with the step-up [code]. Throws only [AppFailure]s
  /// (`AUTH_OTP_INVALID` with `attempts_left`, `AUTH_OTP_EXPIRED`, `AUTH_OTP_LOCKED`, [payoutPending]).
  Future<DeletionScheduled> delete(String code);
}

class DeletionRemote implements DeletionRepository {
  DeletionRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<DeletionCode> sendCode() => _call(() async {
    final res = await _dio.post<Object?>('/account/delete/otp');
    return DeletionCode.fromJson(res.data);
  });

  @override
  Future<DeletionScheduled> delete(String code) => _call(() async {
    final res = await _dio.post<Object?>('/account/delete', data: {'code': code});
    return DeletionScheduled.fromJson(res.data);
  });
}

final deletionRepositoryProvider = Provider<DeletionRepository>((ref) => DeletionRemote(ref.watch(dioProvider)));
