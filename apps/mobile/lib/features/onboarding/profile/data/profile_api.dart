import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 06 Basic Profile endpoints (`tool/mock_api/modules/profile.md`). Every method throws an
/// [AppFailure].
class ProfileApi {
  ProfileApi(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  /// Server-confirmed identity scopes the local avatar draft across account switches.
  Future<String> accountId() => _call(() async => Json.of(await _client.usersGetMe()).str('id'));

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// The form's limits and localized lists (`GET /profile/options`, Appendix B items 1 and 2).
  Future<ProfileOptions> options() => _call(() async {
    return ProfileOptions.fromJson(await _client.profileGetOptions());
  });

  /// The server's nickname filter (`POST /users/nickname/check`). Completes when the
  /// nickname passes; throws `PROFILE_NICKNAME_REJECTED` or `PROFILE_NICKNAME_INVALID` otherwise.
  Future<void> checkNickname(String nickname) => _call(() async {
    await _client.usersCheckNickname({'nickname': nickname});
  });

  /// `POST /users/profile`. Returns the next session.
  Future<SessionInfo> save(ProfileSubmission profile) => _call(() async {
    final body = await _client.usersCreateProfile(profile.toJson());
    return SessionInfo.fromJson(Json.of(body).obj('session'));
  });
}

final profileApiProvider = Provider<ProfileApi>((ref) => ProfileApi(ref.watch(dioProvider)));

/// The options for the open 06 screen (loaded again on `ref.invalidate`, the screen's retry).
final profileOptionsProvider = FutureProvider.autoDispose<ProfileOptions>((ref) {
  ref.watch(localeControllerProvider);
  return ref.watch(profileApiProvider).options();
});
