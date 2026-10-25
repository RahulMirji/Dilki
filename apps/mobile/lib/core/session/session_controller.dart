import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/session/session_info.dart';

/// The account state the server last returned: from `GET /auth/session` at launch, from
/// `POST /auth/otp/verify` at sign-in, and from every onboarding or gate call that answers
/// with the next session. Null while signed out (or before the launch checks know).
///
/// The router guard (`sessionRedirect`) follows it through `refreshListenable`, so clearing
/// it from anywhere (Log Out, a failed token refresh) sends the user to 01.
class SessionController extends Notifier<SessionInfo?> {
  @override
  SessionInfo? build() => null;

  void set(SessionInfo session) => state = session;

  /// Forgets the session only. The tokens are the caller's business (see [signOut]).
  void clear() => state = null;

  /// Signs this device out locally: the tokens and the session are gone. The server-side
  /// revoke (`POST /auth/logout`) is the auth feature's `signOut` use case.
  Future<void> signOut() async {
    try {
      await ref.read(secureStoreProvider).clearTokens();
    } finally {
      state = null;
    }
  }

  /// The API client could not refresh the tokens (it already cleared them).
  void expired() => state = null;
}

final sessionProvider = NotifierProvider<SessionController, SessionInfo?>(SessionController.new);
