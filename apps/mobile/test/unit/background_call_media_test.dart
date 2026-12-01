import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/foreground_calls.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

CallSession _call({String id = 'call-1', CallStatus status = CallStatus.active}) => CallSession(
  id: id,
  kind: CallKind.video,
  status: status,
  peer: const CallPeer(id: 'peer', name: 'Peer'),
  ringTimeout: const Duration(seconds: 30),
  role: CallRole.user,
  nonBillable: true,
  rtc: const CallRtcCredentials(url: 'ws://localhost', token: 'test', identity: 'me', room: 'room'),
);

class _Permissions extends Fake implements DevicePermissions {
  PermissionAnswer answer = PermissionAnswer.granted;
  PermissionAnswer notifications = PermissionAnswer.blocked;
  Completer<PermissionAnswer>? gate;
  @override
  Future<PermissionAnswer> status(AppPermission permission) async => permission == AppPermission.notifications
      ? notifications
      : gate == null
      ? answer
      : gate!.future;
}

class _Platform extends Fake implements CallPlatform {
  final events = StreamController<NativeCallAction>.broadcast();
  bool available = true;
  String? current;
  final starts = <String>[];
  final stops = <String?>[];
  Future<void> close() => events.close();
  @override
  Stream<NativeCallAction> get actions => events.stream;
  @override
  bool readyFor(String callId) => available && current == callId;
  @override
  Future<bool> start(CallSession call) async {
    starts.add(call.id);
    current = call.id;
    return available;
  }

  @override
  Future<void> stop([String? callId]) async {
    stops.add(callId);
    if (callId == null || current == callId) current = null;
  }

  @override
  Future<void> update(String callId, {required bool muted}) async {}
}

class _Media extends Fake implements ManagedCallMedia {
  final connections = <String>[];
  final disconnects = <String?>[];
  final cameras = <bool>[];
  final mutes = <bool>[];
  Completer<void>? joinGate;
  Completer<void>? leaveGate;
  @override
  Future<void> connect(CallSession call) async {
    connections.add(call.id);
    await joinGate?.future;
  }

  @override
  Future<void> disconnect([String? callId]) async {
    disconnects.add(callId);
    await leaveGate?.future;
  }

  @override
  Stream<CallMediaState> states(String callId) => Stream.value(const CallMediaState());
  @override
  Future<void> setCamera(String callId, {required bool on}) async => cameras.add(on);
  @override
  Future<void> setMuted(String callId, {required bool muted}) async => mutes.add(muted);
}

class _Calls extends Fake implements CallsRepository, ActiveCallsRepository {
  CallSession current = _call();
  final endings = <CallEndReason>[];
  int gets = 0;
  @override
  Future<CallSession> get(String id) async {
    gets++;
    return current;
  }

  @override
  Future<CallSession?> active() async => current;
  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    endings.add(reason);
    return current = _call(status: CallStatus.ended);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Media media;
  late _Platform platform;
  late _Permissions permissions;
  late BackgroundCallMedia owner;
  void ownerTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      media = _Media();
      platform = _Platform();
      permissions = _Permissions();
      owner = BackgroundCallMedia(media: media, platform: platform, permissions: permissions);
      try {
        await body(tester);
      } finally {
        await tester.pump();
        final closing = owner.close();
        await tester.pump();
        await closing;
        await platform.close();
      }
    });
  }

  ownerTest('permission denied cannot start a service or publish media', (tester) async {
    permissions.answer = PermissionAnswer.blocked;
    await expectLater(owner.connect(_call()), throwsStateError);
    expect(platform.starts, isEmpty);
    expect(media.connections, isEmpty);
  });

  ownerTest('cancelling during permission lookup cannot start a late service', (tester) async {
    permissions.gate = Completer();
    final joined = owner.connect(_call());
    final rejected = expectLater(joined, throwsStateError);
    await tester.pump();
    await owner.disconnect();
    permissions.gate!.complete(PermissionAnswer.granted);
    await rejected;
    expect(platform.starts, isEmpty);
    expect(media.connections, isEmpty);
  });

  ownerTest('service rejection permits foreground media without claiming background readiness', (tester) async {
    platform.available = false;
    await owner.connect(_call());
    expect(media.connections, ['call-1']);
    expect(owner.backgroundReady, isFalse);
  });

  ownerTest('background suspends camera; resume and late camera action do not reactivate it', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await owner.connect(_call());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await owner.setCamera('call-1', on: true);
    expect(media.cameras, isNotEmpty);
    expect(media.cameras, everyElement(false));
    expect(media.disconnects, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(media.cameras, everyElement(false));
    await owner.setCamera('call-1', on: true);
    expect(media.cameras.last, isTrue);
  });

  ownerTest('next call waits for previous teardown and stale end cannot stop it', (tester) async {
    await owner.connect(_call());
    media.leaveGate = Completer();
    final left = owner.disconnect('call-1');
    final joined = owner.connect(_call(id: 'call-2'));
    await tester.pump();
    expect(platform.starts, ['call-1']);
    media.leaveGate!.complete();
    await left;
    await joined;
    await owner.disconnect('call-1');
    expect(owner.readyFor('call-2'), isTrue);
    expect(platform.stops, ['call-1']);
  });

  for (final action in ['end', 'stopped', 'logout']) {
    ownerTest('caller with notifications blocked survives screen lock; $action releases lifetime', (tester) async {
      final calls = _Calls();
      final events = CallEventBus();
      final router = GoRouter(
        initialLocation: '/screen/20',
        routes: [GoRoute(path: '/screen/:id', builder: (_, _) => const SizedBox())],
      );
      final container = ProviderContainer(
        overrides: [
          appEnvironmentProvider.overrideWithValue(
            const AppEnvironment(
              flavor: 'dev',
              apiBaseUrl: 'http://localhost',
              voiceCalls: true,
              backgroundCalls: true,
            ),
          ),
          androidBackgroundCallsProvider.overrideWithValue(true),
          callPlatformProvider.overrideWithValue(platform),
          callMediaProvider.overrideWithValue(owner),
          callsRepositoryProvider.overrideWithValue(calls),
          callEventsProvider.overrideWithValue(events),
          routerProvider.overrideWithValue(router),
        ],
      );
      container
          .read(sessionProvider.notifier)
          .set(
            const SessionInfo(
              status: AccountStatus.active,
              role: UserRole.user,
              onboardingStep: OnboardingStep.done,
              legalAcceptanceRequired: false,
              strikePending: false,
            ),
          );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: ForegroundCalls(child: MaterialApp.router(routerConfig: router)),
        ),
      );
      final provider = inCallControllerProvider('call-1');
      final subscription = container.listen(provider, (_, _) {});
      await tester.pump();
      container.read(callSessionTrackerProvider.notifier).record(calls.current);
      await tester.pump();
      expect(container.read(provider), isA<InCallLive>());
      subscription.close();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 3));
      expect(calls.endings, isEmpty);
      expect(media.disconnects, isEmpty);
      expect(owner.backgroundReady, isTrue);
      expect(calls.gets, greaterThan(1));
      platform.events.add(const NativeCallAction('stale-call', 'end'));
      platform.events.add(const NativeCallAction('call-1', 'mute', muted: true));
      await tester.pump();
      expect(calls.endings, isEmpty);
      expect(media.mutes, [true]);
      if (action == 'logout') {
        container.read(sessionProvider.notifier).clear();
      } else {
        platform.events.add(NativeCallAction('call-1', action));
      }
      await tester.pump();
      expect(media.disconnects, contains('call-1'));
      expect(owner.backgroundReady, isFalse);
      expect(
        calls.endings,
        action == 'logout' ? isEmpty : [action == 'stopped' ? CallEndReason.dropped : CallEndReason.hungUp],
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      router.dispose();
      await events.close();
    });
  }

  ownerTest('notification end during media join cannot reopen a live controller', (tester) async {
    final calls = _Calls();
    final events = CallEventBus();
    media.joinGate = Completer();
    final container = ProviderContainer(
      overrides: [
        callMediaProvider.overrideWithValue(owner),
        callsRepositoryProvider.overrideWithValue(calls),
        callEventsProvider.overrideWithValue(events),
      ],
    );
    final provider = inCallControllerProvider('call-1');
    final subscription = container.listen(provider, (_, _) {});
    await tester.pump();
    await container.read(provider.notifier).end();
    media.joinGate!.complete();
    await tester.pump();
    expect((container.read(provider) as InCallLive).ended, isTrue);
    expect(owner.backgroundReady, isFalse);
    expect(calls.endings, [CallEndReason.hungUp]);
    subscription.close();
    container.dispose();
    await events.close();
  });

  test('native bridge rejects stale leases and a late old error preserves the new call', () async {
    const channel = MethodChannel('test/call-platform');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final first = Completer<bool>();
    final starts = <Map<dynamic, dynamic>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'start') {
        starts.add(call.arguments as Map);
        if (starts.length == 1) return first.future;
        return true;
      }
      return null;
    });
    final bridge = AndroidCallPlatform(labels: (_) => {}, channel: channel);
    final received = <NativeCallAction>[];
    final subscription = bridge.actions.listen(received.add);
    final old = bridge.start(_call());
    await Future<void>.delayed(Duration.zero);
    await bridge.stop();
    expect(await bridge.start(_call(id: 'call-2')), isTrue);
    first.completeError(PlatformException(code: 'CANCELLED'));
    expect(await old, isFalse);
    expect(bridge.readyFor('call-2'), isTrue);
    Future<void> send(Map<dynamic, dynamic> identity) async {
      final complete = Completer<void>();
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall('action', {...identity, 'action': 'end'})),
        (_) => complete.complete(),
      );
      await complete.future;
      await Future<void>.delayed(Duration.zero);
    }

    await send(starts.first);
    expect(received, isEmpty);
    await send(starts.last);
    expect(received.single.callId, 'call-2');
    await bridge.close();
    await subscription.cancel();
    messenger.setMockMethodCallHandler(channel, null);
  });
}
