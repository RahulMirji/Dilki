import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 17 Outbound Ringing shows.
enum RingingPhase {
  /// `POST /calls` is in flight (16 opened 17 with a host, not a call).
  placing,

  /// The host's phone rings (Ringing-Video, Ringing-Voice).
  ringing,

  /// The host picked up; media connects (Connecting).
  connecting,

  /// Media is up: the screen opens 19 or 20.
  connected,

  /// The host is on another call (Host-Busy).
  busy,

  /// Nobody answered, the host declined or went away (Host-Unavailable).
  unavailable,

  /// A block prevents contact; no call can be created or resumed.
  blocked,

  /// The network or the server failed (Connection-Dropped).
  dropped,

  /// The balance does not cover a minute: the screen opens 30 Recharge Store.
  insufficientBalance,

  /// Cancel Call was tapped and the server is told.
  cancelling,

  /// The caller cancelled: the screen leaves.
  cancelled;

  /// Still trying to reach the host.
  bool get live => this == placing || this == ringing || this == connecting;

  /// One of the end states drawn with Back to profile.
  bool get failed => this == unavailable || this == dropped || this == blocked;
}

/// Who 17 calls: a call that already rings ([callId], from 15 Radar) or a host to ring
/// ([hostId], from 16 Host Profile), in [kind]. A record, so equal args share a controller.
typedef RingingArgs = ({String? callId, String? hostId, CallKind kind});

class RingingState {
  const RingingState({required this.phase, this.call, this.muted = false, this.speaker = false});

  final RingingPhase phase;

  /// The call once the server answered; null while [RingingPhase.placing] or when placing it
  /// failed.
  final CallSession? call;
  final bool muted;
  final bool speaker;

  RingingState copyWith({RingingPhase? phase, CallSession? call, bool? muted, bool? speaker}) => RingingState(
    phase: phase ?? this.phase,
    call: call ?? this.call,
    muted: muted ?? this.muted,
    speaker: speaker ?? this.speaker,
  );
}

/// 17: places or follows the call, polls `GET /calls/{id}` (and listens to [CallEvents]) until
/// the host picks up, declines or the ring times out, and cancels on request.
class RingingController extends Notifier<RingingState> {
  RingingController(this.args);

  final RingingArgs args;

  static const pollEvery = Duration(seconds: 2);

  /// Extra wait past the server's ring timeout before the app gives up on its own.
  static const timeoutGrace = Duration(seconds: 5);

  Timer? _poll;
  StreamSubscription<CallEvent>? _events;
  DateTime? _ringingSince;
  bool _cancelRequested = false;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  DateTime get _now => ref.read(clockProvider)();

  @override
  RingingState build() {
    final repository = _repo;
    final hostId = args.hostId;
    final attempt = repository is CallAttemptLifecycle && args.callId == null && hostId != null
        ? (repository as CallAttemptLifecycle).beginStartAttempt(hostId: hostId, kind: args.kind)
        : null;
    ref.onDispose(() {
      _stop();
      if (attempt != null) (repository as CallAttemptLifecycle).endStartAttempt(attempt);
    });
    unawaited(Future.microtask(start));
    return const RingingState(phase: RingingPhase.placing);
  }

  void _stop() {
    _poll?.cancel();
    _poll = null;
    unawaited(_events?.cancel());
    _events = null;
  }

  /// Places the call (or fetches the given one) and starts following it.
  Future<void> start() async {
    _stop();
    _cancelRequested = false;
    _ringingSince = null;
    state = RingingState(phase: RingingPhase.placing, muted: state.muted, speaker: state.speaker);
    final callId = args.callId;
    final hostId = args.hostId;
    final repository = _repo;
    final dismissals = ref.read(callDismissalsProvider);
    try {
      if (callId == null && ref.read(appEnvironmentProvider).voiceCalls) {
        final permissions = ref.read(devicePermissionsProvider);
        var access = await permissions.status(AppPermission.microphone);
        if (access == PermissionAnswer.denied) access = await permissions.request(AppPermission.microphone);
        if (!ref.mounted) return;
        if (access != PermissionAnswer.granted) {
          state = state.copyWith(phase: RingingPhase.dropped);
          return;
        }
      }
      if (callId == null && args.kind == CallKind.video && ref.read(appEnvironmentProvider).voiceCalls) {
        final permissions = ref.read(devicePermissionsProvider);
        var access = await permissions.status(AppPermission.camera);
        if (access == PermissionAnswer.denied) access = await permissions.request(AppPermission.camera);
        if (!ref.mounted) return;
        if (access != PermissionAnswer.granted) {
          state = state.copyWith(phase: RingingPhase.dropped);
          return;
        }
      }
      final CallSession call;
      if (callId != null) {
        call = await repository.get(callId);
      } else if (hostId != null) {
        call = await repository.start(hostId: hostId, kind: args.kind);
      } else {
        throw const ContractFailure('17 needs a call or a host route param');
      }
      if (!ref.mounted) {
        if (call.nonBillable || call.paid) {
          dismissals[call.id] = CallEndReason.cancelled;
          unawaited(
            repository.end(call.id, reason: CallEndReason.cancelled).then<void>((_) {}, onError: (Object _) {}),
          );
        }
        return;
      }
      if (_cancelRequested) {
        // Cancel Call was tapped while the call was being placed.
        await _endCancelled(call.id, nonBillable: call.nonBillable || call.paid);
        return;
      }
      _apply(call);
      if (state.phase.live) _follow(call.id);
    } on ApiFailure catch (e) {
      if (ref.mounted) state = state.copyWith(phase: _phaseOfError(e.code));
    } on AppFailure {
      if (ref.mounted) state = state.copyWith(phase: RingingPhase.dropped);
    }
  }

  static RingingPhase _phaseOfError(String code) => switch (code) {
    'CALL_HOST_BUSY' => RingingPhase.busy,
    'CALL_HOST_UNAVAILABLE' => RingingPhase.unavailable,
    'INTERACTION_BLOCKED' => RingingPhase.blocked,
    'CALL_INSUFFICIENT_BALANCE' => RingingPhase.insufficientBalance,
    _ => RingingPhase.dropped,
  };

  void _follow(String id) {
    _poll = Timer.periodic(pollEvery, (_) => unawaited(poll()));
    _events = ref.read(callEventsProvider).of(id).listen(_onEvent);
  }

  void _onEvent(CallEvent event) {
    if (!ref.mounted || !state.phase.live) return;
    switch (event) {
      case CallAccepted():
        state = state.copyWith(phase: RingingPhase.connecting);
      case CallEnded(:final reason):
        _stop();
        state = state.copyWith(phase: _phaseOfEnd(reason));
      case CallIncoming() || ModerationWarning() || CallBilling() || CallUpgradeChanged():
        break;
    }
  }

  /// One poll of the call; also gives up when the ring outlasts the server's timeout.
  Future<void> poll() async {
    final id = state.call?.id;
    if (id == null || !state.phase.live) return;
    final since = _ringingSince;
    final timeout = state.call?.ringTimeout;
    if (state.phase == RingingPhase.ringing &&
        since != null &&
        timeout != null &&
        _now.difference(since) >= timeout + timeoutGrace) {
      _stop();
      state = state.copyWith(phase: RingingPhase.unavailable);
      unawaited(_repo.end(id, reason: CallEndReason.noAnswer).then<void>((_) {}, onError: (Object _) {}));
      return;
    }
    try {
      final call = await _repo.get(id);
      if (!ref.mounted || !state.phase.live) return;
      _apply(call);
    } on AppFailure {
      // A missed poll is not the end of the call: the next one (or the timeout) decides.
    }
  }

  void _apply(CallSession call) {
    final phase = switch (call.status) {
      CallStatus.ringing => RingingPhase.ringing,
      CallStatus.connecting => RingingPhase.connecting,
      CallStatus.active => RingingPhase.connected,
      CallStatus.ended => _phaseOfEnd(call.endReason ?? CallEndReason.other),
    };
    if (phase == RingingPhase.ringing) _ringingSince ??= _now;
    if (!phase.live) _stop();
    state = state.copyWith(phase: phase, call: call);
  }

  static RingingPhase _phaseOfEnd(CallEndReason reason) => switch (reason) {
    CallEndReason.busy => RingingPhase.busy,
    CallEndReason.blocked => RingingPhase.blocked,
    CallEndReason.noAnswer || CallEndReason.declined || CallEndReason.unavailable => RingingPhase.unavailable,
    CallEndReason.cancelled => RingingPhase.cancelled,
    CallEndReason.balanceExhausted => RingingPhase.insufficientBalance,
    _ => RingingPhase.dropped,
  };

  /// Cancel Call (and Back): Cancelling until the server confirms, then Cancelled.
  Future<void> cancel() async {
    if (state.phase == RingingPhase.cancelling || state.phase == RingingPhase.cancelled) return;
    if (!state.phase.live) {
      state = state.copyWith(phase: RingingPhase.cancelled);
      return;
    }
    _stop();
    final id = state.call?.id;
    state = state.copyWith(phase: RingingPhase.cancelling);
    if (id == null) {
      // start() ends the call as soon as the server returns it.
      _cancelRequested = true;
      state = state.copyWith(phase: RingingPhase.cancelled);
      return;
    }
    await _endCancelled(id);
  }

  Future<void> _endCancelled(String id, {bool nonBillable = false}) async {
    if (nonBillable || (state.call?.nonBillable ?? false) || (state.call?.paid ?? false)) {
      ref.read(callDismissalsProvider)[id] = CallEndReason.cancelled;
    }
    try {
      await _repo.end(id, reason: CallEndReason.cancelled);
    } on AppFailure {
      // The server ends an abandoned ring on its own (ring timeout).
    } finally {
      if (ref.mounted) state = state.copyWith(phase: RingingPhase.cancelled);
    }
  }

  void toggleMute() => state = state.copyWith(muted: !state.muted);

  void toggleSpeaker() => state = state.copyWith(speaker: !state.speaker);
}

final ringingControllerProvider = NotifierProvider.autoDispose.family<RingingController, RingingState, RingingArgs>(
  RingingController.new,
);
