import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';

/// `POST /users/permissions` (draft contract in `tool/mock_api/modules/onboarding.md`): which
/// permissions the user granted on 12, so the server can track them and close the step.
/// Throws an [AppFailure].
class PermissionsApi {
  PermissionsApi(this._dio);

  final Dio _dio;

  /// Sends one flag per permission (`camera`, `microphone`, `notifications`), true for the
  /// [granted] ones. Answers with the next session.
  Future<SessionInfo> save(Set<AppPermission> granted) async {
    try {
      final res = await _dio.post<Object?>(
        '/users/permissions',
        data: {for (final p in AppPermission.values) p.name: granted.contains(p)},
      );
      return SessionInfo.fromJson(Json.of(res.data).obj('session'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final permissionsApiProvider = Provider<PermissionsApi>((ref) => PermissionsApi(ref.watch(dioProvider)));
