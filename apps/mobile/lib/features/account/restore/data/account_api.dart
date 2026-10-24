import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_providers.dart';
import '../../../../core/network/app_failure.dart';
import '../../../../core/network/json.dart';
import '../../../auth/data/auth_models.dart';
import 'account_deletion.dart';

/// The 03A endpoints. `POST /account/restore` is in `architecture.md` §7.3; the deletion
/// details endpoint is a proposal (`tool/mock_api/modules/account.md`). Every method throws
/// an [AppFailure].
class AccountApi {
  AccountApi(this._dio);

  final Dio _dio;

  /// The account cannot be restored again (`POST /account/restore`, 403).
  static const restoreLimitCode = 'ACCOUNT_RESTORE_LIMIT';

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
