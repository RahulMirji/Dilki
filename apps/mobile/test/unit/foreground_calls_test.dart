import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/foreground_calls.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

CallSession _call({
  String id = 'call-1',
  CallStatus status = CallStatus.ringing,
  CallRole role = CallRole.host,
  int version = 1,
  CallKind kind = CallKind.voice,
  String? attemptId,
  String? matchResult,
}) => CallSession(
  id: id,
  kind: kind,
  status: status,
  peer: const CallPeer(id: 'peer-1', name: 'Other participant'),
  ringTimeout: const Duration(seconds: 30),
  role: role,
  nonBillable: true,
  version: version,
  quickMatchAttemptId: attemptId,
  matchResult: matchResult,
);

class _Calls extends Fake implements CallsRepository, ActiveCallsRepository {
  CallSession? current;
  Completer<CallSession?>? activeGate;
  int discoveries = 0;
  bool failEnd = false;
  final endings = <({String id, CallEndReason reason})>[];
  final declines = <({String id, CallEndReason reason})>[];

  @override
  Future<CallSession?> active() async {
    discoveries++;
    return activeGate == null ? current : activeGate!.future;
  }

  @override
  Future<CallSession> get(String id) async => current!;

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    endings.add((id: id, reason: reason));
    if (failEnd) throw const NetworkFailure();
    return current!;
  }

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) async =>
      declines.add((id: id, reason: reason));
}

class _Media extends Fake implements ManagedCallMedia {
  final disconnects = <String?>[];

  @override
  Future<void> disconnect([String? callId]) async => disconnects.add(callId);
}

class _Navigation extends NavigatorObserver {
  int mutations = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => mutations++;

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => mutations++;

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => mutations++;
}

class _Harness {
  _Harness({required String initialScreen, bool host = true}) {
    router = GoRouter(
      initialLocation: '/screen/$initialScreen',
      observers: [navigation],
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => Scaffold(body: Text('screen ${state.pathParameters['id']}')),
        ),
      ],
    );
    container = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(
          const AppEnvironment(flavor: 'dev', apiBaseUrl: 'http://localhost/v1', voiceCalls: true),
        ),
        callsRepositoryProvider.overrideWithValue(calls),
        callMediaProvider.overrideWithValue(media),
        callEventsProvider.overrideWithValue(events),
        routerProvider.overrideWithValue(router),
      ],
    );
    container
        .read(sessionProvider.notifier)
        .set(
          SessionInfo(
            status: AccountStatus.active,
            role: host ? UserRole.host : UserRole.user,
            onboardingStep: OnboardingStep.done,
            legalAcceptanceRequired: false,
            strikePending: false,
            hostStage: host ? HostOnboardingStage.active : null,
          ),
        );
    subscription = events.events.listen(delivered.add);
  }

  final calls = _Calls();
  final media = _Media();
  final events = CallEventBus();
  final navigation = _Navigation();
  final delivered = <CallEvent>[];
  late final GoRouter router;
  late final ProviderContainer container;
  late final StreamSubscription<CallEvent> subscription;

  String get screen => router.state.uri.path;

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ForegroundCalls(child: MaterialApp.router(routerConfig: router)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    router.dispose();
    await subscription.cancel();
    await events.close();
  }
}

void main() {
  testWidgets('warning keeps current media and terminal recovery alive; a ban still disconnects', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    final active = _call(status: CallStatus.active, role: CallRole.user);
    h.calls.current = active;
    h.container.read(callSessionTrackerProvider.notifier).record(active);
    await h.mount(tester);
    h.container
        .read(sessionProvider.notifier)
        .set(
          const SessionInfo(
            status: AccountStatus.active,
            role: UserRole.user,
            onboardingStep: OnboardingStep.done,
            legalAcceptanceRequired: false,
            strikePending: true,
          ),
        );
    await tester.pumpAndSettle();
    expect(h.media.disconnects, isEmpty);
    h.calls.current = _call(status: CallStatus.ended, role: CallRole.user, version: 2);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(h.delivered.whereType<CallEnded>(), hasLength(1));
    expect(h.media.disconnects, contains('call-1'));
    h.media.disconnects.clear();
    h.container
        .read(sessionProvider.notifier)
        .set(
          const SessionInfo(
            status: AccountStatus.banned,
            role: UserRole.user,
            onboardingStep: OnboardingStep.done,
            legalAcceptanceRequired: false,
            strikePending: true,
          ),
        );
    await tester.pumpAndSettle();
    expect(h.media.disconnects, contains(null));
  });
  testWidgets('a ringing host without push registration survives screen lock until the server deadline', (
    tester,
  ) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    h.calls.current = _call();
    await h.mount(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 3));
    expect(h.calls.endings, isEmpty);
    expect(h.calls.declines, isEmpty);
    expect(h.media.disconnects, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });
  testWidgets('foreground recovery retries a disposed Quick Match cancellation before navigation', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    final allocations = h.container.read(pendingQuickMatchesProvider)..add('attempt-1');
    var cancellations = 0;
    h.container.read(pendingQuickMatchCancellationsProvider)['attempt-1'] = () async {
      cancellations++;
      if (cancellations == 1) throw const NetworkFailure();
    };
    await h.mount(tester);
    expect(cancellations, 1);
    expect(allocations, contains('attempt-1'));
    expect(h.screen, '/screen/13');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(cancellations, 2);
    expect(allocations, isEmpty);
    expect(h.container.read(pendingQuickMatchCancellationsProvider), isEmpty);
  });
  for (final host in [false, true]) {
    testWidgets('persistent cleanup failure does not block ${host ? 'incoming' : 'unrelated outgoing'} discovery', (
      tester,
    ) async {
      final h = _Harness(initialScreen: host ? '24' : '13', host: host);
      addTearDown(() => h.close(tester));
      h.container.read(pendingQuickMatchesProvider).add('abandoned');
      var attempts = 0;
      h.container.read(pendingQuickMatchCancellationsProvider)['abandoned'] = () async {
        attempts++;
        throw const NetworkFailure();
      };
      h.calls.current = _call(role: host ? CallRole.host : CallRole.user);
      await h.mount(tester);
      expect(h.screen, host ? '/screen/18' : '/screen/17');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(h.calls.discoveries, 2);
      h.calls.current = _call(status: CallStatus.ended, version: 2, role: host ? CallRole.host : CallRole.user);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(h.delivered.whereType<CallEnded>(), hasLength(1));
      expect(h.media.disconnects, contains('call-1'));
    });
  }
  testWidgets('hung cleanup neither blocks discovery nor starts overlapping retries', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    final pending = Completer<void>();
    var attempts = 0;
    h.container.read(pendingQuickMatchCancellationsProvider)['abandoned'] = () {
      attempts++;
      return pending.future;
    };
    h.calls.current = _call();
    await h.mount(tester);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/18');
    expect(h.calls.discoveries, greaterThan(1));
    expect(attempts, 1);
    pending.complete();
    await tester.pump();
  });
  for (final status in [404, 429, 503]) {
    testWidgets('cleanup HTTP $status ${status == 404 ? 'is dropped' : 'remains retryable'}', (tester) async {
      final h = _Harness(initialScreen: '13', host: false);
      addTearDown(() => h.close(tester));
      h.container.read(pendingQuickMatchesProvider).add('attempt-1');
      h.container.read(pendingQuickMatchCancellationsProvider)['attempt-1'] = () async {
        throw ApiFailure(status: status, code: 'CANCEL_FAILED');
      };
      await h.mount(tester);
      expect(h.calls.discoveries, 1);
      expect(h.container.read(pendingQuickMatchCancellationsProvider).isEmpty, status == 404);
      expect(h.container.read(pendingQuickMatchesProvider).isEmpty, status == 404);
    });
  }
  testWidgets('recovered Quick Match preserves language fallback without route memory', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    h.calls.current = _call(role: CallRole.user, attemptId: 'attempt-1', matchResult: 'FALLBACK');
    await h.mount(tester);
    expect(h.screen, '/screen/17');
    expect(h.router.state.uri.queryParameters['match_result'], 'FALLBACK');
  });
  testWidgets('a discovery started before cancellation cannot reopen the cancelled match', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    h.container.read(pendingQuickMatchesProvider).add('attempt-1');
    h.container.read(pendingQuickMatchCancellationsProvider)['attempt-1'] = () async {};
    final discovery = Completer<CallSession?>();
    h.calls.activeGate = discovery;
    await h.mount(tester);
    expect(h.container.read(pendingQuickMatchesProvider), isEmpty);
    discovery.complete(_call(role: CallRole.user, attemptId: 'attempt-1'));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/13');
    h.calls.activeGate = null;
    h.calls.current = _call(role: CallRole.user, status: CallStatus.ended, version: 2, attemptId: 'attempt-1');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/13');
    expect(h.delivered.whereType<CallEnded>(), hasLength(1));
  });
  testWidgets('Quick Match owns outgoing navigation until its allocation finishes', (tester) async {
    final h = _Harness(initialScreen: '15', host: false);
    addTearDown(() => h.close(tester));
    h.container.read(pendingQuickMatchesProvider).add('attempt-1');
    h.calls.current = _call(role: CallRole.user, attemptId: 'attempt-1');
    await h.mount(tester);
    expect(h.screen, '/screen/15');
    h.container.read(pendingQuickMatchesProvider).remove('attempt-1');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/17');
  });
  testWidgets('discovery preserves a pushed outgoing screen while its create is in flight', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    await h.mount(tester);
    unawaited(h.router.push('/screen/17?host=peer-1&mode=voice'));
    await tester.pumpAndSettle();
    final mutations = h.navigation.mutations;
    h.calls.current = _call(role: CallRole.user);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/17');
    expect(h.router.state.uri.queryParameters['host'], 'peer-1');
    expect(h.navigation.mutations, mutations);
  });
  for (final route in ['24', '51']) {
    testWidgets('approved host receives foreground ringing from screen $route', (tester) async {
      final h = _Harness(initialScreen: route);
      addTearDown(() => h.close(tester));
      h.calls.current = _call();
      await h.mount(tester);

      expect(h.screen, '/screen/18');
      expect(h.router.routerDelegate.currentConfiguration.uri.queryParameters['call'], 'call-1');
      expect(h.delivered.whereType<CallIncoming>(), hasLength(1));
    });
  }

  testWidgets('CONNECTING recovers the caller into the voice screen before ACTIVE', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    h.calls.current = _call(status: CallStatus.connecting, role: CallRole.user);
    await h.mount(tester);

    expect(h.screen, '/screen/20');
    expect(h.delivered.single, isA<CallAccepted>());
  });

  testWidgets('CONNECTING direct video recovers into the video screen', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    h.calls.current = _call(status: CallStatus.connecting, role: CallRole.user, kind: CallKind.video);
    await h.mount(tester);
    expect(h.screen, '/screen/19');
    expect(h.router.state.uri.queryParameters['mode'], 'video');
  });

  testWidgets('repeated snapshots do not duplicate incoming screens or events', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    h.calls.current = _call();
    await h.mount(tester);
    final mutations = h.navigation.mutations;

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(h.calls.discoveries, greaterThanOrEqualTo(3));
    expect(h.navigation.mutations, mutations);
    expect(h.delivered.whereType<CallIncoming>(), hasLength(1));
    expect(h.screen, '/screen/18');
  });

  testWidgets('logout discards an in-flight active discovery result', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    final pending = Completer<CallSession?>();
    h.calls.activeGate = pending;
    await h.mount(tester);
    expect(h.calls.discoveries, 1);

    h.container.read(sessionProvider.notifier).clear();
    await tester.pump();
    pending.complete(_call());
    await tester.pumpAndSettle();

    expect(h.screen, '/screen/24');
    expect(h.delivered, isEmpty);
    expect(h.media.disconnects, contains(null));
    await tester.pump(const Duration(seconds: 6));
    expect(h.calls.discoveries, 1);
  });

  testWidgets('pause disconnects and retries end without reopening a dismissed call on resume', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    h.calls.current = _call(status: CallStatus.active);
    h.calls.failEnd = true;
    await h.mount(tester);
    expect(h.screen, '/screen/20');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(h.media.disconnects, contains(null));
    expect(h.calls.endings.single, (id: 'call-1', reason: CallEndReason.dropped));
    expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.dropped);

    h.router.go('/screen/23?call=call-1');
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(h.calls.endings.length, greaterThan(1));
    expect(h.screen, '/screen/23');
  });

  for (final status in [CallStatus.ringing, CallStatus.connecting]) {
    testWidgets('pause ends a $status response before the first discovery interval', (tester) async {
      final h = _Harness(initialScreen: '13', host: false);
      addTearDown(() => h.close(tester));
      await h.mount(tester);
      expect(h.calls.discoveries, 1);
      final call = _call(status: status, role: CallRole.user);
      h.calls.current = call;
      // POST /calls or /accept reports its committed result before the next poll.
      h.container.read(callSessionTrackerProvider.notifier).record(call);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(h.calls.discoveries, 1);
      expect(h.calls.endings.single, (id: 'call-1', reason: CallEndReason.dropped));
      expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.dropped);
      expect(h.screen, '/screen/13');
      expect(h.delivered, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(h.screen, '/screen/13');
    });
  }

  testWidgets('a delayed committed response after pause is ended without navigating', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    final pending = Completer<CallSession?>();
    h.calls.activeGate = pending;
    await h.mount(tester);
    final mutations = h.navigation.mutations;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(h.calls.endings, isEmpty);
    final call = _call(status: CallStatus.connecting, role: CallRole.user);
    h.calls.current = call;
    // The repository records a POST response even when its screen has paused.
    h.container.read(callSessionTrackerProvider.notifier).record(call);
    pending.complete(call);
    await tester.pumpAndSettle();

    expect(h.calls.endings.single, (id: 'call-1', reason: CallEndReason.dropped));
    expect(h.screen, '/screen/13');
    expect(h.navigation.mutations, mutations);
    expect(h.delivered, isEmpty);
    expect(h.media.disconnects, contains(null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/13');
  });

  testWidgets('terminal and old responses cannot make pause end the wrong call', (tester) async {
    final h = _Harness(initialScreen: '13', host: false);
    addTearDown(() => h.close(tester));
    await h.mount(tester);
    final tracker = h.container.read(callSessionTrackerProvider.notifier);
    tracker.record(_call(status: CallStatus.active, version: 3));
    tracker.record(_call(id: 'call-2', status: CallStatus.active, role: CallRole.user));
    tracker.record(_call(status: CallStatus.active, version: 3));
    expect(h.container.read(callSessionTrackerProvider)?.id, 'call-2');
    tracker.record(_call(status: CallStatus.ended, version: 4));
    tracker.record(_call(status: CallStatus.active, version: 3));
    tracker.record(_call(id: 'call-2', status: CallStatus.active, role: CallRole.user));
    tracker.record(_call(status: CallStatus.ended, version: 5));
    h.calls.current = _call(id: 'call-2', status: CallStatus.active, role: CallRole.user);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(h.calls.endings.single, (id: 'call-2', reason: CallEndReason.dropped));
    expect(h.container.read(callDismissalsProvider).containsKey('call-1'), isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  for (final reason in [CallEndReason.declined, CallEndReason.noAnswer]) {
    testWidgets('pause preserves an already dismissed incoming reason $reason', (tester) async {
      final h = _Harness(initialScreen: '24');
      addTearDown(() => h.close(tester));
      await h.mount(tester);
      h.container.read(callSessionTrackerProvider.notifier).record(_call());
      h.container.read(callDismissalsProvider)['call-1'] = reason;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(h.calls.declines.single, (id: 'call-1', reason: reason));
      expect(h.calls.endings, isEmpty);
      expect(h.container.read(callDismissalsProvider)['call-1'], reason);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a report route above the same active call survives foreground polls', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    h.calls.current = _call(status: CallStatus.active);
    await h.mount(tester);
    unawaited(h.router.push<void>('/screen/39?call=call-1'));
    await tester.pumpAndSettle();
    expect(h.screen, '/screen/39');

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(h.calls.discoveries, greaterThan(1));
    expect(h.screen, '/screen/39');
    expect(find.text('screen 39'), findsOneWidget);
  });

  testWidgets('an older ringing snapshot cannot replace an active call screen', (tester) async {
    final h = _Harness(initialScreen: '24');
    addTearDown(() => h.close(tester));
    h.calls.current = _call(status: CallStatus.active, version: 3);
    await h.mount(tester);

    h.calls.current = _call(version: 2);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(h.screen, '/screen/20');
    expect(h.delivered.whereType<CallIncoming>(), isEmpty);
  });
}
