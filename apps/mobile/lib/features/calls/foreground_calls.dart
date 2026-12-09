import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One authenticated foreground transport for all routes. Every event is derived from an
/// authoritative snapshot, so missed polls and API restarts require no event replay service.
class ForegroundCalls extends ConsumerStatefulWidget {
  const ForegroundCalls({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ForegroundCalls> createState() => _ForegroundCallsState();
}

class _ForegroundCallsState extends ConsumerState<ForegroundCalls> with WidgetsBindingObserver {
  Timer? _timer;
  CallSession? _known;
  CallSession? _observed;
  final _ending = <String>{};
  final _cancellingMatches = <Future<void> Function()>{};
  bool _foreground = true;
  int _generation = 0;
  int? _pollingGeneration;
  StreamSubscription<NativeCallAction>? _nativeActions;

  bool _survives(CallSession? call) {
    if (call != null &&
        call.role == CallRole.host &&
        call.status == CallStatus.ringing &&
        !ref.read(callDismissalsProvider).containsKey(call.id)) {
      return true;
    }
    final media = ref.read(callMediaProvider);
    return call != null && !call.ended && media is BackgroundCallMedia && media.readyFor(call.id);
  }

  Future<void> _nativeAction(NativeCallAction action) async {
    final call = _observed ?? _known;
    if (!mounted || !_eligible || call == null || call.ended || call.id != action.callId) return;
    try {
      switch (action.action) {
        case 'end':
        case 'stopped':
          await ref
              .read(inCallControllerProvider(call.id).notifier)
              .end(reason: action.action == 'stopped' ? CallEndReason.dropped : CallEndReason.hungUp);
        case 'mute':
          if (action.muted != null) await ref.read(callMediaProvider).setMuted(call.id, muted: action.muted!);
        case 'return':
          ref
              .read(routerProvider)
              .go(
                AppRoutes.screen(
                  call.kind == CallKind.video ? '19' : '20',
                  params: {'call': call.id, 'mode': call.kind.wire},
                ),
              );
      }
    } on Object {
      // Notification actions cannot crash the root transport; authoritative polling recovers.
    }
  }

  bool get _eligible {
    final env = ref.read(appEnvironmentProvider);
    final session = ref.read(sessionProvider);
    return env.voiceCalls &&
        env.flavor == 'dev' &&
        session != null &&
        session.status == AccountStatus.active &&
        !session.legalAcceptanceRequired &&
        ['13', '24'].contains(screenForSession(session, deferWarning: true));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (ref.read(androidBackgroundCallsProvider)) {
      _nativeActions = ref.read(callPlatformProvider).actions.listen((action) => unawaited(_nativeAction(action)));
    }
    ref.listenManual(callSessionTrackerProvider, (_, call) {
      _observed = call;
      if (call != null && !_foreground && _eligible && !_survives(call)) _dismissOnPause(call);
    }, fireImmediately: true);
    ref.listenManual(sessionProvider, (previous, next) {
      if (next == null ||
          !_eligible ||
          (previous != null && (next.role != previous.role || next.raw['account_id'] != previous.raw['account_id']))) {
        final oldId = (_observed ?? _known)?.id;
        _stop(clear: true);
        if (oldId != null) ref.invalidate(inCallControllerProvider(oldId));
        ref.read(callSessionTrackerProvider.notifier).clear();
        ref.read(callDismissalsProvider).clear();
        ref.read(callCameraConsentProvider).clear();
        ref.read(callVideoWithdrawalsProvider).clear();
        // End an uncertain create retry with the account that owned it.
        ref.invalidate(callsRepositoryProvider);
        ref.invalidate(pendingQuickMatchesProvider);
        ref.invalidate(pendingQuickMatchCancellationsProvider);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  void _start() {
    if (!_foreground || !_eligible || _timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => unawaited(_poll()));
    unawaited(_poll());
  }

  void _stop({bool clear = false, bool disconnect = true}) {
    _generation++;
    _timer?.cancel();
    _timer = null;
    if (clear) {
      _known = null;
      _observed = null;
    }
    final media = ref.read(callMediaProvider);
    if (disconnect && media is ManagedCallMedia) unawaited(media.disconnect().catchError((Object _) {}));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      _start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      final call = _observed ?? _known;
      final survives = _eligible && _survives(call);
      _stop(disconnect: !survives);
      if (call != null && _eligible && !survives) _dismissOnPause(call);
    }
  }

  void _dismissOnPause(CallSession call) {
    if (call.ended || !_ending.add(call.id)) return;
    final dismissals = ref.read(callDismissalsProvider);
    final reason = dismissals.putIfAbsent(call.id, () => CallEndReason.dropped);
    final repository = ref.read(callsRepositoryProvider);
    final operation = reason == CallEndReason.declined || reason == CallEndReason.noAnswer
        ? repository.decline(call.id, reason: reason)
        : repository.end(call.id, reason: reason).then<void>((_) {});
    unawaited(operation.then<void>((_) {}, onError: (Object _) {}).whenComplete(() => _ending.remove(call.id)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_nativeActions?.cancel());
    _generation++;
    super.dispose();
  }

  void _retryMatchCancellations() {
    final cancellations = ref.read(pendingQuickMatchCancellationsProvider);
    final allocations = ref.read(pendingQuickMatchesProvider);
    for (final entry in cancellations.entries.toList()) {
      if (!_cancellingMatches.add(entry.value)) continue;
      unawaited(() async {
        try {
          try {
            await entry.value();
          } on Object catch (error) {
            if (!terminalQuickMatchCancellation(error)) return;
          }
          if (identical(cancellations[entry.key], entry.value)) {
            cancellations.remove(entry.key);
            allocations.remove(entry.key);
          }
        } finally {
          _cancellingMatches.remove(entry.value);
        }
      }());
    }
  }

  Future<void> _poll() async {
    final generation = _generation;
    if (_pollingGeneration == generation || !_foreground || !_eligible) return;
    final repository = ref.read(callsRepositoryProvider);
    if (repository is! ActiveCallsRepository) return;
    _pollingGeneration = generation;
    try {
      // A response already in flight may predate successful cancellation. Keep
      // ownership for this poll; the next discovery reads the terminal decision.
      final allocating = {...ref.read(pendingQuickMatchesProvider)};
      _retryMatchCancellations();
      var call = await (repository as ActiveCallsRepository).active();
      if (!mounted || generation != _generation || !_foreground || !_eligible) return;
      final previous = _known;
      // Active discovery releases its reservation on end. Fetch the previous call once to
      // deliver the authoritative terminal reason instead of inventing a local one.
      if (call == null && previous != null && !previous.ended) call = await repository.get(previous.id);
      if (!mounted || generation != _generation || !_foreground || !_eligible || call == null) return;
      if (previous?.id == call.id && previous!.version > call.version) return;
      _known = call;
      final dismissed = ref.read(callDismissalsProvider)[call.id];
      if (dismissed != null && !call.ended) {
        if (dismissed == CallEndReason.declined || dismissed == CallEndReason.noAnswer) {
          await repository.decline(call.id, reason: dismissed);
        } else {
          await repository.end(call.id, reason: dismissed);
        }
        return;
      }
      // Retain a terminal tombstone for this account session. An older GET/join that
      // finishes later must not reopen the microphone after the terminal event.
      if (call.ended) ref.read(callDismissalsProvider)[call.id] = call.endReason ?? CallEndReason.other;
      final bus = ref.read(callEventsProvider);
      if (bus is CallEventBus && (previous?.id != call.id || previous?.version != call.version)) {
        switch (call.status) {
          case CallStatus.ringing:
            if (call.role == CallRole.host) bus.add(CallIncoming(call));
          case CallStatus.connecting || CallStatus.active:
            bus.add(CallAccepted(call.id));
          case CallStatus.ended:
            bus.add(CallEnded(call.id, call.endReason ?? CallEndReason.other));
        }
      }
      final router = ref.read(routerProvider);
      final uri = router.state.uri;
      final screen = AppRoutes.screenIdOf(uri);
      final currentId = uri.queryParameters['call'];
      if (call.ended) {
        final media = ref.read(callMediaProvider);
        if (media is ManagedCallMedia) await media.disconnect(call.id);
        return;
      }
      if (call.role == CallRole.user &&
          (allocating.contains(call.quickMatchAttemptId) ||
              ref.read(pendingQuickMatchesProvider).contains(call.quickMatchAttemptId))) {
        return;
      }
      if (call.status == CallStatus.ringing) {
        final target = call.role == CallRole.host ? '18' : '17';
        if (screen == target && (currentId == call.id || target == '17')) return;
        router.go(
          AppRoutes.screen(
            target,
            params: {
              'call': call.id,
              'mode': call.kind.wire,
              if (call.matchResult != null) 'match_result': call.matchResult!,
            },
          ),
        );
      } else if (screen != (call.kind == CallKind.video ? '19' : '20') || currentId != call.id) {
        if (screen == '39' && currentId == call.id) return;
        if (previous?.id == call.id && previous?.status != CallStatus.ringing && screen != '17' && screen != '18') {
          return;
        }
        // Join from CONNECTING. Waiting for ACTIVE here would deadlock media readiness.
        router.go(
          AppRoutes.screen(
            call.kind == CallKind.video ? '19' : '20',
            params: {'call': call.id, 'mode': call.kind.wire},
          ),
        );
      }
    } on Object {
      // Existing Dio owns authentication refresh. A missed poll is retried while foreground.
    } finally {
      if (_pollingGeneration == generation) _pollingGeneration = null;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
