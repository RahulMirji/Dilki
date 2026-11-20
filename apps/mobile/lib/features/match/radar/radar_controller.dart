import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 15 Matching Radar shows.
enum RadarPhase { searching, stillLooking, noHosts, cancelling, cancelled, matched }

class RadarState {
  const RadarState({required this.phase, this.matchId, this.callId, this.failed = false});

  final RadarPhase phase;
  final String? matchId;

  /// Set once a host accepted (the screen opens 17 with it).
  final String? callId;

  /// Starting the match failed (shown like No-Hosts with Try again).
  final bool failed;

  RadarState copyWith({RadarPhase? phase, String? matchId, String? callId, bool? failed}) => RadarState(
    phase: phase ?? this.phase,
    matchId: matchId ?? this.matchId,
    callId: callId ?? this.callId,
    failed: failed ?? this.failed,
  );
}

/// 15: starts a match in [mode], polls it, switches to Still-Looking after [stillAfter] and
/// gives up with No-Hosts when the server says so (or after [giveUpAfter]).
class RadarController extends Notifier<RadarState> {
  RadarController(this.mode);

  final MatchMode mode;

  static const pollEvery = Duration(seconds: 2);
  static const stillAfter = Duration(seconds: 10);
  static const giveUpAfter = Duration(seconds: 30);

  Timer? _poll;
  DateTime? _started;

  MatchRepository get _repo => ref.read(matchRepositoryProvider);
  DateTime get _now => ref.read(clockProvider)();

  @override
  RadarState build() {
    ref.onDispose(() => _poll?.cancel());
    unawaited(Future.microtask(start));
    return const RadarState(phase: RadarPhase.searching);
  }

  Future<void> start() async {
    _poll?.cancel();
    state = const RadarState(phase: RadarPhase.searching);
    _started = _now;
    try {
      final id = await _repo.start(mode, matchLanguages: true);
      if (!ref.mounted) return;
      state = state.copyWith(matchId: id);
      _poll = Timer.periodic(pollEvery, (_) => unawaited(poll()));
    } on AppFailure {
      if (ref.mounted) state = const RadarState(phase: RadarPhase.noHosts, failed: true);
    }
  }

  Future<void> poll() async {
    final id = state.matchId;
    if (id == null || state.phase != RadarPhase.searching && state.phase != RadarPhase.stillLooking) return;
    final elapsed = _now.difference(_started ?? _now);
    try {
      final status = await _repo.status(id);
      if (!ref.mounted) return;
      switch (status) {
        case MatchFound(:final callId):
          _poll?.cancel();
          state = state.copyWith(phase: RadarPhase.matched, callId: callId);
        case MatchNoHosts():
          _poll?.cancel();
          state = state.copyWith(phase: RadarPhase.noHosts);
        case MatchCancelled():
          _poll?.cancel();
          state = state.copyWith(phase: RadarPhase.cancelled);
        case MatchSearching():
          if (elapsed >= giveUpAfter) {
            _poll?.cancel();
            unawaited(_repo.cancel(id).then<void>((_) {}, onError: (Object _) {}));
            state = state.copyWith(phase: RadarPhase.noHosts);
          } else if (elapsed >= stillAfter) {
            state = state.copyWith(phase: RadarPhase.stillLooking);
          }
      }
    } on AppFailure {
      // Offline or a server hiccup: keep looking; the banner shows connectivity.
    }
  }

  /// Cancel Match: Cancelling until the server confirms, then Cancelled (the screen leaves).
  Future<void> cancel() async {
    _poll?.cancel();
    final id = state.matchId;
    state = state.copyWith(phase: RadarPhase.cancelling);
    try {
      if (id != null) await _repo.cancel(id);
    } on AppFailure {
      // The server ends an abandoned match on its own.
    } finally {
      if (ref.mounted) state = state.copyWith(phase: RadarPhase.cancelled);
    }
  }
}

final radarControllerProvider = NotifierProvider.autoDispose.family<RadarController, RadarState, MatchMode>(
  RadarController.new,
);
