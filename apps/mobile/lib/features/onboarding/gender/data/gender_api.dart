import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The gender saved on the account (`MALE` / `FEMALE` on the wire). It never changes once
/// saved (PRD §7.3).
enum Gender {
  female('FEMALE'),
  male('MALE');

  const Gender(this.wire);

  final String wire;

  static Gender fromWire(String value) {
    for (final g in values) {
      if (g.wire == value) return g;
    }
    throw ContractFailure('unknown gender "$value"');
  }
}

/// `POST /users/gender` and `GET /users/me` (`architecture.md` §7.3; contract in
/// `tool/mock_api/modules/onboarding.md`). Every method throws an [AppFailure].
class GenderApi {
  GenderApi(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// Saves [gender] for good. Answers with the next session (05 for women, 06 for men).
  Future<SessionInfo> save(Gender gender) => _call(() async {
    final body = await _client.usersSetGender({'gender': gender.wire});
    return SessionInfo.fromJson(Json.of(body).obj('session'));
  });

  /// The gender saved on the account, null while none is saved. `gender` is a required
  /// field of `GET /users/me` that is null until 04 saves it.
  Future<Gender?> savedGender() => _call(() async {
    final me = Json.of(await _client.usersGetMe());
    if (!me.raw.containsKey('gender')) throw const ContractFailure('"gender" is missing');
    final wire = me.strOrNull('gender');
    return wire == null ? null : Gender.fromWire(wire);
  });
}

final genderApiProvider = Provider<GenderApi>((ref) => GenderApi(ref.watch(dioProvider)));
