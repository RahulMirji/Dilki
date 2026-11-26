import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `POST /users/permissions`: which permissions the user granted on 12, so the server records
/// them and advances onboarding to `DONE`. Throws an [AppFailure].
class PermissionsApi {
  PermissionsApi(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  /// Sends one flag per permission (`camera`, `microphone`, `notifications`), true for the
  /// [granted] ones. Answers with the next session.
  Future<SessionInfo> save(Set<AppPermission> granted) async {
    try {
      final body = await _client.usersSavePermissions({
        for (final p in AppPermission.values) p.name: granted.contains(p),
      });
      return SessionInfo.fromJson(Json.of(body).obj('session'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final permissionsApiProvider = Provider<PermissionsApi>((ref) => PermissionsApi(ref.watch(dioProvider)));
