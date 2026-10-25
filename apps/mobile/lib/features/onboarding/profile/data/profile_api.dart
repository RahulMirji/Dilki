import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_models.dart';

/// The 06 Basic Profile endpoints (`tool/mock_api/modules/profile.md`). Every method throws an
/// [AppFailure].
class ProfileApi {
  ProfileApi(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// The form's limits and lists (proposed `GET /profile/options`, Appendix B items 1 and 2).
  Future<ProfileOptions> options() => _call(() async {
    final res = await _dio.get<Object?>('/profile/options');
    return ProfileOptions.fromJson(res.data);
  });

  /// The server's nickname filter (proposed `POST /users/nickname/check`). Completes when the
  /// nickname passes; throws `PROFILE_NICKNAME_REJECTED` or `PROFILE_NICKNAME_INVALID` otherwise.
  Future<void> checkNickname(String nickname) => _call(() async {
    await _dio.post<Object?>('/users/nickname/check', data: {'nickname': nickname});
  });

  /// `POST /users/profile`. Returns the next session.
  Future<SessionInfo> save(ProfileSubmission profile) => _call(() async {
    final res = await _dio.post<Object?>('/users/profile', data: profile.toJson());
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });
}

final profileApiProvider = Provider<ProfileApi>((ref) => ProfileApi(ref.watch(dioProvider)));

/// The options for the open 06 screen (loaded again on `ref.invalidate`, the screen's retry).
final profileOptionsProvider = FutureProvider.autoDispose<ProfileOptions>(
  (ref) => ref.watch(profileApiProvider).options(),
);
