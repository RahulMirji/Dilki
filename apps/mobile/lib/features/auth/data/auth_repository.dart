import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_remote.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The sign-in and session endpoints of `architecture.md` §7.3 used by UI Phase 1.
/// Every method throws only [AppFailure]s.
abstract interface class AuthRepository {
  /// `GET /auth/session`: the account state of the signed-in device.
  Future<SessionInfo> getSession();

  /// `POST /auth/otp/send`.
  Future<OtpSent> sendOtp(String e164);

  /// `POST /auth/otp/verify`.
  Future<OtpVerified> verifyOtp(String e164, String code);

  /// `POST /auth/logout` with [accessToken]: revokes the session on the server. The token is
  /// passed in because the device signs out locally at the same moment.
  Future<void> logout(String accessToken, {String? refreshToken});
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRemote(
    ref.watch(dioProvider),
    device: () async => {
      'id': await ref.read(secureStoreProvider).deviceId(),
      'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID',
      'app_version': ref.read(appVersionProvider),
    },
  ),
);

/// Log Out (56, 06.1, 03A Continue with Deletion): the device is signed out at once and the
/// router guard opens 01; the server-side revoke is sent at the same time and nobody waits
/// for it (none of these screens has a loading state for it). A revoke that fails leaves a
/// session the server expires on its own.
final signOutProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final tokens = await ref.read(secureStoreProvider).readTokens();
    // Local first: nothing about the revoke may keep this device signed in.
    await ref.read(sessionProvider.notifier).signOut();
    if (tokens == null) return;
    Future<void> revoke() async {
      try {
        await ref.read(authRepositoryProvider).logout(tokens.accessToken, refreshToken: tokens.refreshToken);
      } on Object {
        // Best effort (see above).
      }
    }

    unawaited(revoke());
  };
});
