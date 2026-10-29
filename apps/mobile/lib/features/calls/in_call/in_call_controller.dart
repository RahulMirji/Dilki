import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';

sealed class InCallState {
  const InCallState();
}

class InCallLoading extends InCallState {
  const InCallLoading();
}

class InCallFailed extends InCallState {
  const InCallFailed(this.failure);

  final AppFailure failure;
}

class InCallLive extends InCallState {
  const InCallLive({
    required this.call,
    required this.elapsed,
    this.media = const CallMediaState(),
    this.billing,
    this.moderation,
    this.ending = false,
    this.ended = false,
    this.weakDismissed = false,
  });

  final CallSession call;

  /// Time since media went up (the call timer).
  final Duration elapsed;
  final CallMediaState media;

  /// The latest `call.billing`; null until the first one (the banner stays hidden).
  final CallBilling? billing;

  /// A moderation warning shown over the call (38), until the user acknowledges it.
  final ModerationLevel? moderation;
  final bool ending;

  /// The call is over (hung up here, by the other side, or by the server): the screen opens 23.
  final bool ended;

  /// "Keep video" on the weak-connection card hides it until the link recovers.
  final bool weakDismissed;

  InCallLive copyWith({
    CallSession? call,
    Duration? elapsed,
    CallMediaState? media,
    CallBilling? billing,
    ModerationLevel? Function()? moderation,
    bool? ending,
    bool? ended,
    bool? weakDismissed,
  }) => InCallLive(
    call: call ?? this.call,
    elapsed: elapsed ?? this.elapsed,
    media: media ?? this.media,
    billing: billing ?? this.billing,
    moderation: moderation == null ? this.moderation : moderation(),
    ending: ending ?? this.ending,
    ended: ended ?? this.ended,
    weakDismissed: weakDismissed ?? this.weakDismissed,
  );
}

/// 19 Video Call and 20 Voice Call: the running call, its timer, the media controls, billing
/// and moderation events, and hanging up.
class InCallController extends Notifier<InCallState> {
  InCallController(this.callId);

  final String callId;

  Timer? _tick;
  StreamSubscription<CallEvent>? _events;
  StreamSubscription<CallMediaState>? _media;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  CallMedia get _mediaSession => ref.read(callMediaProvider);

  @override
  InCallState build() {
    ref.onDispose(_stop);
    unawaited(Future.microtask(load));
    return const InCallLoading();
  }

  void _stop() {
    _tick?.cancel();
    _tick = null;
    unawaited(_events?.cancel());
    unawaited(_media?.cancel());
    _events = null;
    _media = null;
  }

  DateTime _now() => ref.read(clockProvider)();

  Future<void> load() async {
    _stop();
    state = const InCallLoading();
    try {
      final call = await _repo.get(callId);
      if (!ref.mounted) return;
      if (call.ended) {
        state = InCallLive(call: call, elapsed: Duration.zero, ended: true);
        return;
      }
      state = InCallLive(call: call, elapsed: _elapsed(call));
      _follow();
    } on Object catch (e) {
      if (ref.mounted) state = InCallFailed(AppFailure.from(e));
    }
  }

  Duration _elapsed(CallSession call) {
    final started = call.startedAt;
    if (started == null) return Duration.zero;
    final d = _now().difference(started);
    return d.isNegative ? Duration.zero : d;
  }

  void _follow() {
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = state;
      if (!ref.mounted || s is! InCallLive || s.ended) return;
      state = s.copyWith(elapsed: _elapsed(s.call));
    });
    _events = ref.read(callEventsProvider).of(callId).listen(_onEvent);
    _media = _mediaSession.states(callId).listen((m) {
      final s = state;
      if (!ref.mounted || s is! InCallLive) return;
      final recovered = m.quality == CallLinkQuality.good;
      state = s.copyWith(media: m, weakDismissed: recovered ? false : s.weakDismissed);
    });
  }

  void _onEvent(CallEvent event) {
    final s = state;
    if (!ref.mounted || s is! InCallLive || s.ended) return;
    switch (event) {
      case CallBilling():
        state = s.copyWith(billing: event);
      case ModerationWarning(:final level):
        if (level == ModerationLevel.terminated) {
          _stop();
          state = s.copyWith(moderation: () => level, ended: true);
        } else {
          state = s.copyWith(moderation: () => level);
        }
      case CallEnded():
        _stop();
        state = s.copyWith(ended: true);
      case CallIncoming() || CallAccepted():
        break;
    }
  }

  void acknowledgeModeration() {
    final s = state;
    if (s is InCallLive && s.moderation != ModerationLevel.terminated) state = s.copyWith(moderation: () => null);
  }

  void keepVideo() {
    final s = state;
    if (s is InCallLive) state = s.copyWith(weakDismissed: true);
  }

  Future<void> toggleMute() => _withLive((s) => _mediaSession.setMuted(callId, muted: !s.media.muted));

  Future<void> toggleCamera() => _withLive((s) => _mediaSession.setCamera(callId, on: !s.media.cameraOn));

  Future<void> flipCamera() => _withLive((_) => _mediaSession.flipCamera(callId));

  Future<void> toggleSpeaker() =>
      _withLive((s) => _mediaSession.setSpeaker(callId, on: s.media.route != AudioRoute.speaker));

  Future<void> audioOnly() => _withLive((_) => _mediaSession.audioOnly(callId));

  Future<void> _withLive(Future<void> Function(InCallLive s) run) async {
    final s = state;
    if (s is! InCallLive || s.ended || s.ending) return;
    try {
      await run(s);
    } on Object catch (_) {
      // The media layer reports the real state through its stream; nothing to undo here.
    }
  }

  /// Hangs up. The call counts as ended even when the request fails: the server ends calls
  /// whose media is gone, and the user must never be stuck in a call they left.
  Future<void> end() async {
    final s = state;
    if (s is! InCallLive || s.ending || s.ended) return;
    state = s.copyWith(ending: true);
    try {
      await _repo.end(callId);
    } on Object catch (_) {
      // Ended locally either way (see above).
    }
    _stop();
    if (ref.mounted) state = s.copyWith(ending: false, ended: true);
  }
}

final inCallControllerProvider = NotifierProvider.autoDispose.family<InCallController, InCallState, String>(
  InCallController.new,
);
