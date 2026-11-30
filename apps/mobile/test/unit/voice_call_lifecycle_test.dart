import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

CallSession _call({CallStatus status = CallStatus.connecting, int version = 1, CallKind kind = CallKind.voice}) =>
    CallSession(
      id: 'call-1',
      kind: kind,
      status: status,
      peer: const CallPeer(id: 'host-1', name: 'Host'),
      ringTimeout: const Duration(seconds: 30),
      role: CallRole.user,
      nonBillable: true,
      version: version,
      durationSeconds: status == CallStatus.ended ? 9 : 0,
      endReason: status == CallStatus.ended ? CallEndReason.hungUp : null,
      rtc: status == CallStatus.connecting || status == CallStatus.active
          ? const CallRtcCredentials(
              url: 'ws://localhost:7880',
              token: 'unit-test-token',
              identity: 'user-1',
              room: 'call_call-1',
            )
          : null,
    );

class _Calls extends Fake implements CallsRepository {
  CallSession current = _call();
  Completer<CallSession>? getGate;
  Completer<CallSession>? startGate;
  bool failEnd = false;
  int gets = 0;
  int starts = 0;
  final endings = <CallEndReason>[];

  @override
  Future<CallSession> get(String id) async {
    gets++;
    return getGate == null ? current : getGate!.future;
  }

  @override
  Future<CallSession> start({required String hostId, required CallKind kind}) async {
    starts++;
    return startGate == null ? current : startGate!.future;
  }

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    endings.add(reason);
    if (failEnd) throw const NetworkFailure();
    current = _call(status: CallStatus.ended, version: 3);
    return current;
  }
}

class _Media extends Fake implements ManagedCallMedia {
  final connections = <String>[];
  final modes = <CallKind>[];
  final disconnects = <String?>[];
  Completer<void>? joinGate;

  @override
  Future<void> connect(CallSession call) async {
    connections.add(call.id);
    modes.add(call.kind);
    await joinGate?.future;
  }

  @override
  Future<void> disconnect([String? callId]) async => disconnects.add(callId);

  @override
  Stream<CallMediaState> states(String callId) => Stream.value(const CallMediaState());
}

class _Permissions extends Fake implements DevicePermissions {
  PermissionAnswer answer = PermissionAnswer.granted;

  @override
  Future<PermissionAnswer> status(AppPermission permission) async => answer;

  @override
  Future<PermissionAnswer> request(AppPermission permission) async => answer;
}

class _Harness {
  _Harness() {
    container = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(
          const AppEnvironment(flavor: 'dev', apiBaseUrl: 'http://localhost/v1', voiceCalls: true),
        ),
        callsRepositoryProvider.overrideWithValue(calls),
        callMediaProvider.overrideWithValue(media),
        callEventsProvider.overrideWithValue(events),
        devicePermissionsProvider.overrideWithValue(permissions),
      ],
    );
  }

  final calls = _Calls();
  final media = _Media();
  final events = CallEventBus();
  final permissions = _Permissions();
  late final ProviderContainer container;

  void listenInCall() => container.listen(inCallControllerProvider('call-1'), (_, _) {});

  InCallState get state => container.read(inCallControllerProvider('call-1'));

  InCallController get controller => container.read(inCallControllerProvider('call-1').notifier);

  Future<void> close() async {
    container.dispose();
    await events.close();
  }
}

const _ringing = (callId: null, hostId: 'host-1', kind: CallKind.voice);

class _UncertainPost implements HttpClientAdapter {
  final keys = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    keys.add(options.headers['Idempotency-Key']! as String);
    if (keys.length == 1) throw DioException(requestOptions: options, type: DioExceptionType.receiveTimeout);
    return ResponseBody.fromString(
      jsonEncode({
        'call': {
          'id': 'call-1',
          'mode': 'voice',
          'status': 'RINGING',
          'role': 'USER',
          'billing_mode': 'NON_BILLABLE',
          'ring_timeout_s': 30,
          'peer': {'id': 'host-1', 'name': 'Host'},
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void _lifecycleTest(String description, Future<void> Function(WidgetTester, _Harness) run) {
  testWidgets(description, (tester) async {
    final h = _Harness();
    try {
      await run(tester, h);
    } finally {
      // Controller timers belong to this container, not the widget tree. Dispose
      // before Flutter verifies that the test's fake clock has no timers left.
      await h.close();
      await tester.pump();
    }
  });
}

void main() {
  test('active voice switches the existing media to authoritative video and still follows remote end', () async {
    final h = _Harness();
    addTearDown(h.close);
    h.calls.current = _call(status: CallStatus.active);
    h.listenInCall();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    h.calls.current = _call(status: CallStatus.active, version: 2, kind: CallKind.video);
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    expect((h.state as InCallLive).call.kind, CallKind.video);
    expect(h.media.modes, containsAllInOrder([CallKind.voice, CallKind.video]));
    expect(h.media.disconnects, isEmpty);
    h.calls.current = _call(status: CallStatus.ended, version: 3, kind: CallKind.video);
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    expect((h.state as InCallLive).ended, isTrue);
    expect(h.media.disconnects, contains('call-1'));
  });

  _lifecycleTest('non-billable CONNECTING joins media with USER role and no rate', (tester, h) async {
    h.listenInCall();
    await tester.pump();

    expect(h.media.connections, ['call-1']);
    final live = h.state as InCallLive;
    expect(live.call.status, CallStatus.connecting);
    expect(live.call.ratePerMinute, isNull);
    expect(live.hostSide, isFalse);
    expect(live.showsRequestVideo, isFalse);
  });

  _lifecycleTest('remote end disconnects owned media and preserves the terminal dismissal', (tester, h) async {
    h.listenInCall();
    await tester.pump();

    h.events.add(const CallEnded('call-1', CallEndReason.hungUp));
    await tester.pump();

    expect((h.state as InCallLive).ended, isTrue);
    expect(h.media.disconnects, contains('call-1'));
    expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.hungUp);
  });

  _lifecycleTest('a delayed ACTIVE response after local end cannot reconnect the microphone', (tester, h) async {
    h.listenInCall();
    await tester.pump();
    final delayed = Completer<CallSession>();
    h.calls.getGate = delayed;
    await tester.pump(const Duration(seconds: 2));
    expect(h.calls.gets, 2);

    await h.controller.end();
    delayed.complete(_call(status: CallStatus.active, version: 2));
    await tester.pump();

    expect(h.media.connections, ['call-1']);
    expect((h.state as InCallLive).ended, isTrue);
    expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.hungUp);
  });

  _lifecycleTest('peer ending during SDK join recovers the real ended state', (tester, h) async {
    final joining = Completer<void>();
    h.media.joinGate = joining;
    h.listenInCall();
    await tester.pump();
    expect(h.state, isA<InCallLoading>());
    expect(h.media.connections, ['call-1']);

    h.calls.current = _call(status: CallStatus.ended, version: 3);
    h.container.read(callDismissalsProvider)['call-1'] = CallEndReason.hungUp;
    h.events.add(const CallEnded('call-1', CallEndReason.hungUp));
    joining.completeError(StateError('Room closed during join'));
    await tester.pump();

    final ended = h.state as InCallLive;
    expect(ended.ended, isTrue);
    expect(ended.call.endReason, CallEndReason.hungUp);
    expect(ended.elapsed, const Duration(seconds: 9));
    expect(h.calls.endings, isEmpty, reason: 'A normal peer hang-up is not a new connection failure.');
  });

  _lifecycleTest('failed cancellation stays dismissed for foreground recovery', (tester, h) async {
    h.calls.current = _call(status: CallStatus.ringing);
    h.calls.failEnd = true;
    h.container.listen(ringingControllerProvider(_ringing), (_, _) {});
    await tester.pump();

    await h.container.read(ringingControllerProvider(_ringing).notifier).cancel();

    expect(h.container.read(ringingControllerProvider(_ringing)).phase, RingingPhase.cancelled);
    expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.cancelled);
    expect(h.calls.endings, [CallEndReason.cancelled]);
  });

  _lifecycleTest('cancelling an in-flight create also retains dismissal when end fails', (tester, h) async {
    final creating = Completer<CallSession>();
    h.calls.startGate = creating;
    h.calls.failEnd = true;
    h.container.listen(ringingControllerProvider(_ringing), (_, _) {});
    await tester.pump();
    expect(h.calls.starts, 1);

    await h.container.read(ringingControllerProvider(_ringing).notifier).cancel();
    creating.complete(_call(status: CallStatus.ringing));
    await tester.pump();

    expect(h.container.read(ringingControllerProvider(_ringing)).phase, RingingPhase.cancelled);
    expect(h.calls.endings, [CallEndReason.cancelled]);
    expect(h.container.read(callDismissalsProvider)['call-1'], CallEndReason.cancelled);
  });

  _lifecycleTest('microphone denial never creates a ringing call', (tester, h) async {
    h.permissions.answer = PermissionAnswer.blocked;
    h.container.listen(ringingControllerProvider(_ringing), (_, _) {});
    await tester.pump();

    expect(h.calls.starts, 0);
    expect(h.container.read(ringingControllerProvider(_ringing)).phase, RingingPhase.dropped);
  });

  test('an uncertain POST retries the same key, then a new attempt gets a new key', () async {
    final adapter = _UncertainPost();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'))..httpClientAdapter = adapter;
    addTearDown(dio.close);
    var sequence = 0;
    final repository = CallsRemote(dio, idempotencyKey: () => 'attempt-${++sequence}');

    await expectLater(repository.start(hostId: 'host-1', kind: CallKind.voice), throwsA(isA<NetworkFailure>()));
    await repository.start(hostId: 'host-1', kind: CallKind.voice);
    await repository.start(hostId: 'host-1', kind: CallKind.voice);

    expect(adapter.keys, ['attempt-1', 'attempt-1', 'attempt-2']);
  });
}
