import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/account/strike/data/strike_api.dart';
import 'package:dilki_mobile/features/account/strike/data/strike_models.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 57 shows.
sealed class StrikeNoticeState {
  const StrikeNoticeState();
}

/// `GET /strikes/pending` is in flight.
class StrikeLoading extends StrikeNoticeState {
  const StrikeLoading();
}

/// The notice could not be loaded (network, server or contract error).
class StrikeLoadFailed extends StrikeNoticeState {
  const StrikeLoadFailed([this.failure]);

  final AppFailure? failure;
}

/// The notice: Warning, Strike-1, Strike-2-Thumbnail or Final-Warning; Acknowledging while
/// [acknowledging]. [ackFailed] shows the error line after a failed acknowledgement.
class StrikeShown extends StrikeNoticeState {
  const StrikeShown(this.strike, {this.acknowledging = false, this.ackFailed = false, this.failure});

  final PendingStrike strike;
  final bool acknowledging;
  final bool ackFailed;
  final AppFailure? failure;
}

/// Nothing is left to acknowledge (it was done on another device): open [session]'s screen.
class StrikeCleared extends StrikeNoticeState {
  const StrikeCleared(this.session);

  final SessionInfo session;
}

class StrikeNoticeController extends Notifier<StrikeNoticeState> {
  @override
  StrikeNoticeState build() {
    // After build has returned, so no outcome can be overwritten by the initial state.
    scheduleMicrotask(_load);
    return const StrikeLoading();
  }

  Future<void> retry() async {
    if (state is! StrikeLoadFailed) return;
    state = const StrikeLoading();
    await _load();
  }

  /// I Understand. Returns the next session when the user may move on (the screen opens it);
  /// null while another notice waits (it is loaded and shown) or when the call failed.
  Future<SessionInfo?> acknowledge() async {
    final s = state;
    if (s is! StrikeShown || s.acknowledging) return null;
    state = StrikeShown(s.strike, acknowledging: true);
    try {
      final next = await ref.read(strikeApiProvider).acknowledge(s.strike.id);
      if (!ref.mounted) return null;
      if (!next.strikePending) return next;
      ref.read(sessionProvider.notifier).set(next);
      state = const StrikeLoading();
      await _load();
    } on AppFailure catch (failure) {
      if (ref.mounted) state = StrikeShown(s.strike, ackFailed: failure is! CancelledFailure, failure: failure);
    }
    return null;
  }

  Future<void> _load() async {
    if (!ref.mounted) return;
    try {
      final strike = await ref.read(strikeApiProvider).pending();
      if (!ref.mounted) return;
      if (strike != null) {
        state = StrikeShown(strike);
        return;
      }
      final session = await ref.read(authRepositoryProvider).getSession();
      if (!ref.mounted) return;
      // Still flagged with nothing to show would loop between 57 and itself.
      state = session.strikePending ? const StrikeLoadFailed() : StrikeCleared(session);
    } on AppFailure catch (failure) {
      if (ref.mounted) state = StrikeLoadFailed(failure);
    }
  }
}

final strikeNoticeControllerProvider = NotifierProvider.autoDispose<StrikeNoticeController, StrikeNoticeState>(
  StrikeNoticeController.new,
);
