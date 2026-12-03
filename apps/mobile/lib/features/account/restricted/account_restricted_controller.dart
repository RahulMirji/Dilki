import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/account/restricted/data/restriction.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 56 shows. [busy] is true while the session is read again.
sealed class RestrictedState {
  const RestrictedState({this.busy = false});

  final bool busy;
}

/// The restriction details: Suspended-Temporary, Suspended-Host or Banned-Permanent.
class RestrictedReady extends RestrictedState {
  const RestrictedReady(this.restriction, {super.busy});

  final Restriction restriction;
}

/// The session has no usable restriction details (a contract error).
class RestrictedError extends RestrictedState {
  const RestrictedError({super.busy, this.failure});

  final AppFailure? failure;
}

/// Where 56 sends the user once the account state has changed.
sealed class RestrictedExit {
  const RestrictedExit();
}

/// The account is no longer restricted: open the screen [session] belongs on.
class RestrictionLifted extends RestrictedExit {
  const RestrictionLifted(this.session);

  final SessionInfo session;
}

/// The sign-in is gone (signed out, or the session expired): back to 01.
class RestrictedSignedOut extends RestrictedExit {
  const RestrictedSignedOut();
}

class AccountRestrictedController extends Notifier<RestrictedState> {
  @override
  RestrictedState build() => _stateFor(ref.read(sessionProvider));

  static RestrictedState _stateFor(SessionInfo? session) {
    if (session == null) return const RestrictedError();
    try {
      return RestrictedReady(Restriction.fromSession(session));
    } on ContractFailure catch (failure) {
      return RestrictedError(failure: failure);
    }
  }

  static bool _restricted(SessionInfo s) => s.status == AccountStatus.suspended || s.status == AccountStatus.banned;

  /// Reads the session again (Try again, or when a suspension has run out). Returns where to
  /// go when the account state changed, null to stay (still restricted, or the call failed).
  Future<RestrictedExit?> refresh() async {
    final before = state;
    if (before.busy) return null;
    state = switch (before) {
      RestrictedReady(:final restriction) => RestrictedReady(restriction, busy: true),
      RestrictedError(:final failure) => RestrictedError(busy: true, failure: failure),
    };
    try {
      final session = await ref.read(authRepositoryProvider).getSession();
      if (!ref.mounted) return null;
      if (!_restricted(session)) return RestrictionLifted(session);
      ref.read(sessionProvider.notifier).set(session);
      state = _stateFor(session);
    } on ApiFailure catch (f) {
      if (!ref.mounted) return null;
      if (f.status == 401) {
        await signOut();
        return const RestrictedSignedOut();
      }
      state = before is RestrictedError ? RestrictedError(failure: f) : before;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = before is RestrictedError ? RestrictedError(failure: failure) : before;
    }
    return null;
  }

  /// Log Out: forgets the tokens and the session (and revokes it, [signOutProvider]); the
  /// launch checks run again on 01.
  Future<void> signOut() => ref.read(signOutProvider)();
}

final accountRestrictedControllerProvider = NotifierProvider.autoDispose<AccountRestrictedController, RestrictedState>(
  AccountRestrictedController.new,
);
