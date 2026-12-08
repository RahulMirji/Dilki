import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 42 Account Deletion: `POST /account/delete` with OTP re-auth (`architecture.md` §9.13). The re-auth
// is the shared step-up of 34.1 (`StepUpApi`, purpose `ACCOUNT_DELETION`; tool/mock_api/modules/step_up.md),
// whose token this call sends. The deletion details (balance, pending payout) come from the 03A `AccountApi`.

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
  static const earningsUnpaid = 'ACCOUNT_EARNINGS_UNPAID';

  /// The step-up token is missing, expired or of another purpose (403).
  static const stepUpInvalid = 'STEP_UP_INVALID';

  /// Schedules the deletion with the token of a passed `ACCOUNT_DELETION` step-up. Throws only
  /// [AppFailure]s ([payoutPending], [stepUpInvalid]).
  Future<DeletionScheduled> delete({required String stepUpToken});
}

class DeletionRemote implements DeletionRepository {
  DeletionRemote(this._dio);

  final Dio _dio;

  @override
  Future<DeletionScheduled> delete({required String stepUpToken}) async {
    try {
      final res = await _dio.post<Object?>(
        '/account/delete',
        options: Options(headers: {'X-Step-Up-Token': stepUpToken}),
      );
      return DeletionScheduled.fromJson(res.data);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final deletionRepositoryProvider = Provider<DeletionRepository>((ref) => DeletionRemote(ref.watch(dioProvider)));
