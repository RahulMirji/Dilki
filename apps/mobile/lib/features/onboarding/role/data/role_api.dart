import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';

/// How a woman wants to use Frndu (05), stored as `intended_role` (`architecture.md` §21).
/// `USER` / `HOST` on the wire.
enum IntendedRole {
  user('USER'),
  host('HOST');

  const IntendedRole(this.wire);

  final String wire;
}

/// `POST /users/role` (draft contract in `tool/mock_api/modules/onboarding.md`). Throws an
/// [AppFailure].
class RoleApi {
  RoleApi(this._dio);

  final Dio _dio;

  /// Saves the choice. Answers with the next session (06, the profile, for both roles).
  Future<SessionInfo> save(IntendedRole role) async {
    try {
      final res = await _dio.post<Object?>('/users/role', data: {'role': role.wire});
      return SessionInfo.fromJson(Json.of(res.data).obj('session'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final roleApiProvider = Provider<RoleApi>((ref) => RoleApi(ref.watch(dioProvider)));
