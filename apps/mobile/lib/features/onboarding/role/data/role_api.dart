import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How a woman wants to use Dilki (05), stored as `intended_role` (`architecture.md` §21).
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
  RoleApi(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  /// Saves the choice. Answers with the next session (06, the profile, for both roles).
  Future<SessionInfo> save(IntendedRole role) async {
    try {
      final body = await _client.usersSetRole({'role': role.wire});
      return SessionInfo.fromJson(Json.of(body).obj('session'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final roleApiProvider = Provider<RoleApi>((ref) => RoleApi(ref.watch(dioProvider)));
