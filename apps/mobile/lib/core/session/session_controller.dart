import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/features/auth/data/auth_models.dart';

/// The account state the server last returned: from `GET /auth/session` at launch, from
/// `POST /auth/otp/verify` at sign-in, and from every onboarding or gate call that answers
/// with the next session. Screens read it; nothing here invents a value.
class SessionController extends Notifier<SessionInfo?> {
  @override
  SessionInfo? build() => null;

  void set(SessionInfo session) => state = session;

  void clear() => state = null;
}

final sessionProvider = NotifierProvider<SessionController, SessionInfo?>(SessionController.new);
