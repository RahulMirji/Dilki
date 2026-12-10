import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 03A endpoints. `POST /account/restore` is in `architecture.md` §7.3; the deletion
/// details endpoint is a proposal (`tool/mock_api/modules/account.md`). Every method throws
/// an [AppFailure].
class AccountApi {
  AccountApi(this._dio);

  final Dio _dio;

  /// The account cannot be restored again (`POST /account/restore`, 403).
  static const restoreLimitCode = 'ACCOUNT_RESTORE_LIMIT';
  static const adminRestoreCode = 'ADMIN_RESTORE_FORBIDDEN';

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  Future<AccountDeletion> getDeletion() => _call(() async {
    final res = await _dio.get<Object?>('/account/deletion');
    return AccountDeletion.fromJson(res.data);
  });

  /// Cancels the deletion and returns the account's next session.
  Future<SessionInfo> restore() => _call(() async {
    final res = await _dio.post<Object?>('/account/restore');
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });
}

final accountApiProvider = Provider<AccountApi>((ref) => AccountApi(ref.watch(dioProvider)));
