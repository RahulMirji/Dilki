import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 18 Incoming Call shows.
sealed class IncomingState {
  const IncomingState();
}

/// `GET /calls/{id}` is in flight.
class IncomingLoading extends IncomingState {
  const IncomingLoading();
}

/// The call could not be loaded (or it ended before it showed): the screen leaves.
class IncomingGone extends IncomingState {
  const IncomingGone();
}

/// The call rings on this phone.
class IncomingRinging extends IncomingState {
  const IncomingRinging({
    required this.call,
    required this.deadline,
    this.accepting = false,
    this.blocked,
    this.failed = false,
  });

  final CallSession call;

  /// When the countdown reaches 0 (from the call's ring timeout).
  final DateTime deadline;

  /// Accept is in flight (18 Accepting).
  final bool accepting;

  /// A permission the call needs is off: the dialog asks to open the settings (camera: 18
  /// Camera-Permission-Missing).
  final AppPermission? blocked;

  /// Accept or Decline failed: a toast says so; the call still rings.
  final bool failed;

  IncomingRinging copyWith({bool? accepting, AppPermission? blocked, bool clearBlocked = false, bool? failed}) =>
      IncomingRinging(
        call: call,
        deadline: deadline,
        accepting: accepting ?? this.accepting,
        blocked: clearBlocked ? null : blocked ?? this.blocked,
        failed: failed ?? this.failed,
      );
}

/// The countdown ran out (or the caller gave up): 18 Auto-Declined.
class IncomingMissed extends IncomingState {
  const IncomingMissed(this.call);

  final CallSession call;
}

/// Picked up: the screen opens 19 (video) or 20 (voice).
class IncomingAccepted extends IncomingState {
  const IncomingAccepted(this.call);

  final CallSession call;
}

/// Declined by the user: the screen leaves.
class IncomingDeclined extends IncomingState {
  const IncomingDeclined();
}

/// 18: loads the call, runs out the ring timeout, accepts in the call's own kind after the
/// needed permissions, declines, and follows `call.ended` from the caller.
class IncomingController extends Notifier<IncomingState> {
  IncomingController(this.callId);

  final String callId;

  Timer? _timeout;
  StreamSubscription<CallEvent>? _events;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  DevicePermissions get _permissions => ref.read(devicePermissionsProvider);
  DateTime get _now => ref.read(clockProvider)();

  @override
  IncomingState build() {
    ref.onDispose(_stop);
    unawaited(Future.microtask(load));
    return const IncomingLoading();
  }

  void _stop() {
    _timeout?.cancel();
    _timeout = null;
    unawaited(_events?.cancel());
    _events = null;
  }

  Future<void> load() async {
    _stop();
    state = const IncomingLoading();
    try {
      final call = await _repo.get(callId);
      if (!ref.mounted) return;
      if (call.ended || call.status != CallStatus.ringing) {
        state = call.ended ? IncomingMissed(call) : const IncomingGone();
        return;
      }
      final remaining = call.ringExpiresAt != null && call.serverTime != null
          ? call.ringExpiresAt!.difference(call.serverTime!)
          : call.ringTimeout;
      final wait = remaining.isNegative ? Duration.zero : remaining;
      final deadline = _now.add(wait);
      state = IncomingRinging(call: call, deadline: deadline);
      _timeout = Timer(wait, () => unawaited(timedOut()));
      _events = ref.read(callEventsProvider).of(callId).listen(_onEvent);
    } on AppFailure {
      if (ref.mounted) state = const IncomingGone();
    }
  }

  void _onEvent(CallEvent event) {
    final s = state;
    if (!ref.mounted || s is! IncomingRinging) return;
    if (event is CallEnded) {
      _stop();
      state = IncomingMissed(s.call);
    }
  }

  /// The countdown reached 0: tell the server NO_ANSWER and show Auto-Declined.
  Future<void> timedOut() async {
    final s = state;
    if (s is! IncomingRinging || s.accepting) return;
    _stop();
    state = IncomingMissed(s.call);
    if (s.call.nonBillable || s.call.paid) ref.read(callDismissalsProvider)[callId] = CallEndReason.noAnswer;
    try {
      await _repo.decline(callId, reason: CallEndReason.noAnswer);
    } on AppFailure {
      // The server times the ring out on its own.
    }
  }

  /// Accept, in the call's own kind: a video call cannot be answered as voice.
  Future<void> accept() async {
    final s = state;
    if (s is! IncomingRinging || s.accepting) return;
    final video = s.call.kind == CallKind.video;
    state = s.copyWith(accepting: true, failed: false, clearBlocked: true);
    try {
      final needed = [AppPermission.microphone, if (video) AppPermission.camera];
      for (final permission in needed) {
        var answer = await _permissions.status(permission);
        final requested = answer == PermissionAnswer.denied;
        if (requested) answer = await _permissions.request(permission);
        if (!ref.mounted || state is! IncomingRinging) return;
        if (!_visible && (!requested || !await _resumeAfterPermission())) {
          final now = state;
          if (now is IncomingRinging) {
            state = now.copyWith(accepting: false);
            if (!_now.isBefore(now.deadline)) await timedOut();
          }
          return;
        }
        if (answer != PermissionAnswer.granted) {
          final now = state;
          if (now is IncomingRinging) state = now.copyWith(accepting: false, blocked: permission);
          return;
        }
      }
      if (!ref.mounted || state is! IncomingRinging || !_visible) return;
      if (!_now.isBefore(s.deadline)) {
        state = s.copyWith(accepting: false);
        await timedOut();
        return;
      }
      final call = await _repo.accept(callId);
      if (!ref.mounted) return;
      _stop();
      state = IncomingAccepted(call);
    } on ApiFailure catch (e) {
      if (!ref.mounted) return;
      if (e.code == 'CALL_ALREADY_ENDED' || e.code == 'CALL_NOT_FOUND') {
        _stop();
        state = IncomingMissed(s.call);
      } else {
        _failed();
      }
    } on AppFailure {
      if (ref.mounted) _failed();
    }
  }

  bool get _visible => !{
    AppLifecycleState.inactive,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  }.contains(WidgetsBinding.instance.lifecycleState);

  Future<bool> _resumeAfterPermission() async {
    if (_visible) return true;
    final resumed = Completer<bool>();
    final listener = AppLifecycleListener(
      onResume: () {
        if (!resumed.isCompleted) resumed.complete(true);
      },
    );
    final timeout = Timer(const Duration(seconds: 2), () {
      if (!resumed.isCompleted) resumed.complete(false);
    });
    ref.onDispose(() {
      if (!resumed.isCompleted) resumed.complete(false);
    });
    try {
      return await resumed.future && ref.mounted && _visible;
    } finally {
      timeout.cancel();
      listener.dispose();
    }
  }

  void _failed() {
    final now = state;
    if (now is IncomingRinging) state = now.copyWith(accepting: false, failed: true);
  }

  /// Decline: the call is declined at once on screen; the server is told in the background.
  Future<void> decline() async {
    final s = state;
    if (s is! IncomingRinging || s.accepting) return;
    _stop();
    state = const IncomingDeclined();
    if (s.call.nonBillable || s.call.paid) ref.read(callDismissalsProvider)[callId] = CallEndReason.declined;
    try {
      await _repo.decline(callId);
    } on AppFailure {
      // The ring times out on the server if this never arrives.
    }
  }

  /// Not now on the permission dialog: back to the ringing call.
  void dismissPermission() {
    final s = state;
    if (s is IncomingRinging) state = s.copyWith(clearBlocked: true);
  }

  /// Open Settings on the permission dialog.
  Future<void> openSettings() async {
    dismissPermission();
    await _permissions.openSettings();
  }

  void clearFailure() {
    final s = state;
    if (s is IncomingRinging && s.failed) state = s.copyWith(failed: false);
  }
}

final incomingControllerProvider = NotifierProvider.autoDispose.family<IncomingController, IncomingState, String>(
  IncomingController.new,
);
