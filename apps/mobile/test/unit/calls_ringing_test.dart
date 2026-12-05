import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_controller.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_screen.dart';
import 'package:dilki_mobile/features/calls/moderation/moderation_overlay.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_screen.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

// Fixtures: sample data for the tests only.
Map<String, Object?> _callJson({
  String status = 'RINGING',
  String mode = 'VIDEO',
  String? endReason,
  Map<String, Object?>? peer,
  int? timeout = 30,
}) => {
  'id': 'CALL-1',
  'mode': mode.toLowerCase(),
  'status': status,
  'peer': peer ?? {'id': 'USR-9', 'name': 'Rohan_K', 'recharged_badge': 5000},
  'ring_timeout_s': ?timeout,
  'end_reason': ?endReason,
  'rate_per_minute': 80,
};

CallSession _session({String status = 'RINGING', String mode = 'VIDEO', String? endReason}) =>
    CallSession.fromJson(Json(_callJson(status: status, mode: mode, endReason: endReason)));

/// A repository that records its calls and answers from the fields below.
class _FakeCalls implements CallsRepository {
  _FakeCalls(this.current);

  CallSession current;
  AppFailure? failure;
  AppFailure? declineFailure;
  final log = <String>[];

  @override
  Future<CallSession> start({required String hostId, required CallKind kind}) async {
    log.add('start $hostId ${kind.wire}');
    if (failure != null) throw failure!;
    return current;
  }

  @override
  Future<CallSession> get(String id) async {
    log.add('get $id');
    if (failure != null) throw failure!;
    return current;
  }

  @override
  Future<CallSession> accept(String id) async {
    log.add('accept $id null');
    if (failure != null) throw failure!;
    return current;
  }

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) async {
    log.add('decline $id ${reason.wire}');
    if (declineFailure != null) throw declineFailure!;
  }

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    log.add('end $id ${reason.wire}');
    return current;
  }

  @override
  Future<CallSummary> getSummary(String id) => throw UnimplementedError();

  @override
  Future<void> rate(String id, CallRating rating) => throw UnimplementedError();

  @override
  Future<VideoUpgrade> requestVideo(String id) => throw UnimplementedError();

  @override
  Future<void> cancelVideoRequest(String id, {String? upgradeId}) => throw UnimplementedError();

  @override
  Future<CallSession> acceptVideoRequest(String id, {String? upgradeId}) => throw UnimplementedError();

  @override
  Future<void> declineVideoRequest(String id, {bool timedOut = false, String? upgradeId}) => throw UnimplementedError();
}

class _FakePermissions implements DevicePermissions {
  _FakePermissions(this.answer);

  PermissionAnswer answer;
  Completer<PermissionAnswer>? requestGate;
  var settingsOpened = 0;
  final asked = <AppPermission>[];

  @override
  Future<PermissionAnswer> status(AppPermission permission) async {
    asked.add(permission);
    return answer;
  }

  @override
  Future<PermissionAnswer> request(AppPermission permission) async =>
      requestGate == null ? answer : requestGate!.future;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

ApiFailure _api(String code) => ApiFailure(status: 409, code: code);

final _now = DateTime.utc(2026, 10, 26, 12);

final _open = <ProviderContainer>[];

/// A controller test: containers are disposed inside the test body, because the poll and
/// countdown timers must be gone before the framework checks for pending timers.
void testCalls(String description, Future<void> Function(WidgetTester t) body) {
  testWidgets(description, (t) async {
    try {
      await body(t);
    } finally {
      for (final c in _open) {
        c.dispose();
      }
      _open.clear();
    }
  });
}

ProviderContainer _container(_FakeCalls calls, {CallEvents? events, DevicePermissions? permissions}) {
  final c = ProviderContainer(
    overrides: [
      callsRepositoryProvider.overrideWithValue(calls),
      callEventsProvider.overrideWithValue(events ?? const NoCallEvents()),
      devicePermissionsProvider.overrideWithValue(permissions ?? _FakePermissions(PermissionAnswer.granted)),
      clockProvider.overrideWithValue(() => _now),
    ],
    retry: (count, error) => null,
  );
  _open.add(c);
  return c;
}

/// Answers every request with [body] (JSON) and records the request paths and bodies.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter(this.body);

  final Object? body;
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.path} ${jsonEncode(options.data)}');
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _ringingArgs = (callId: null, hostId: 'HST-1', kind: CallKind.video);

void main() {
  group('calls repository mapping', () {
    test('a full call maps to the model', () {
      final call = CallSession.fromJson(Json(_callJson()));
      expect(call.id, 'CALL-1');
      expect(call.kind, CallKind.video);
      expect(call.status, CallStatus.ringing);
      expect(call.peer.name, 'Rohan_K');
      expect(call.peer.rechargedBadge, 5000);
      expect(call.ringTimeout, const Duration(seconds: 30));
      expect(call.ratePerMinute, 80);
      expect(call.endReason, isNull);
    });

    test('an ended call carries its reason; an unknown reason reads as other', () {
      expect(_session(status: 'ENDED', endReason: 'NO_ANSWER').endReason, CallEndReason.noAnswer);
      expect(_session(status: 'ENDED', endReason: 'SOMETHING_NEW').endReason, CallEndReason.other);
    });

    test('a missing or invalid required field is a ContractFailure, never a default', () {
      CallSession read(Map<String, Object?> json) => CallSession.fromJson(Json(json));
      expect(() => read(_callJson(timeout: null)), throwsA(isA<ContractFailure>()));
      expect(() => read(_callJson(timeout: 0)), throwsA(isA<ContractFailure>()));
      expect(() => read({..._callJson()}..remove('id')), throwsA(isA<ContractFailure>()));
      expect(() => read({..._callJson()}..remove('mode')), throwsA(isA<ContractFailure>()));
      expect(() => read({..._callJson(), 'status': 'WAITING'}), throwsA(isA<ContractFailure>()));
      expect(() => read({..._callJson()}..remove('peer')), throwsA(isA<ContractFailure>()));
      expect(() => read(_callJson(peer: {'id': 'USR-9'})), throwsA(isA<ContractFailure>()));
    });

    test('optional peer fields absent are null, not invented', () {
      final peer = CallSession.fromJson(Json(_callJson(peer: {'id': 'U', 'name': 'N'}))).peer;
      expect(peer.photoUrl, isNull);
      expect(peer.rating, isNull);
      expect(peer.rechargedBadge, isNull);
      expect(peer.languages, isEmpty);
    });

    test('events: known types map, an unknown type is ignored, a bad level is a ContractFailure', () {
      expect(CallEvent.fromJson(Json({'type': 'call.accepted', 'call_id': 'C'})), isA<CallAccepted>());
      expect(
        CallEvent.fromJson(Json({'type': 'call.ended', 'call_id': 'C', 'reason': 'BUSY'})),
        isA<CallEnded>().having((e) => e.reason, 'reason', CallEndReason.busy),
      );
      expect(
        CallEvent.fromJson(Json({'type': 'moderation.warning', 'call_id': 'C', 'level': 'TERMINATED'})),
        isA<ModerationWarning>().having((e) => e.level, 'level', ModerationLevel.terminated),
      );
      expect(CallEvent.fromJson(Json({'type': 'chat.message', 'call_id': 'C'})), isNull);
      expect(
        () => CallEvent.fromJson(Json({'type': 'moderation.warning', 'call_id': 'C', 'level': 'LOUD'})),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('remote: paths, bodies and the Idempotency-Key on start', () async {
      final adapter = _CannedAdapter({'call': _callJson()});
      final dio = Dio()..httpClientAdapter = adapter;
      final repo = CallsRemote(dio, idempotencyKey: () => 'key-1');
      final started = await repo.start(hostId: 'HST-1', kind: CallKind.voice);
      await repo.get('CALL-1');
      await repo.accept('CALL-1');
      await repo.decline('CALL-1', reason: CallEndReason.noAnswer);
      await repo.end('CALL-1', reason: CallEndReason.cancelled);
      expect(started.id, 'CALL-1');
      expect(adapter.requests, [
        'POST /calls {"host_id":"HST-1","mode":"voice"}',
        'GET /calls/CALL-1 null',
        'POST /calls/CALL-1/accept null',
        'POST /calls/CALL-1/decline {"reason":"NO_ANSWER"}',
        'POST /calls/CALL-1/end {"reason":"CANCELLED"}',
      ]);
    });

    test('remote: an answer without the call object is a ContractFailure', () async {
      final dio = Dio()..httpClientAdapter = _CannedAdapter(<String, Object?>{});
      await expectLater(CallsRemote(dio).get('CALL-1'), throwsA(isA<ContractFailure>()));
    });
  });

  group('17 ringing controller', () {
    testCalls('placing the call, then ringing; connected when the host picks up', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.placing);
      await t.pump();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.ringing);
      expect(calls.log.first, 'start HST-1 video');

      calls.current = _session(status: 'ACTIVE');
      await t.pump(RingingController.pollEvery);
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.connected);
    });

    testCalls('call.accepted moves to connecting; call.ended with a reason maps to its phase', (t) async {
      final bus = CallEventBus();
      addTearDown(bus.close);
      final calls = _FakeCalls(_session());
      final c = _container(calls, events: bus);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      bus.add(const CallAccepted('CALL-1'));
      await t.pump();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.connecting);
      bus.add(const CallEnded('CALL-1', CallEndReason.busy));
      await t.pump();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.busy);
    });

    testCalls('server error codes map to busy, unavailable, insufficient balance and dropped', (t) async {
      final expected = {
        'CALL_HOST_BUSY': RingingPhase.busy,
        'CALL_HOST_UNAVAILABLE': RingingPhase.unavailable,
        'INTERACTION_BLOCKED': RingingPhase.blocked,
        'CALL_INSUFFICIENT_BALANCE': RingingPhase.insufficientBalance,
        'SOMETHING_ELSE': RingingPhase.dropped,
      };
      for (final entry in expected.entries) {
        final calls = _FakeCalls(_session())..failure = _api(entry.key);
        final c = _container(calls);
        c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
        await t.pump();
        expect(c.read(ringingControllerProvider(_ringingArgs)).phase, entry.value, reason: entry.key);
      }
    });

    testCalls('a network failure is Connection-Dropped; retrying places the call again', (t) async {
      final calls = _FakeCalls(_session())..failure = const NetworkFailure();
      final c = _container(calls);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.dropped);
      calls.failure = null;
      await c.read(ringingControllerProvider(_ringingArgs).notifier).start();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.ringing);
    });

    testCalls('a call that ends while polling lands on its phase (declined reads as unavailable)', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      calls.current = _session(status: 'ENDED', endReason: 'DECLINED');
      await t.pump(RingingController.pollEvery);
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.unavailable);
    });

    testCalls('a missed poll does not end the call', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      calls.failure = const NetworkFailure();
      await t.pump(RingingController.pollEvery);
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.ringing);
    });

    testCalls('cancel ends the call as CANCELLED and is Cancelled; a second tap does nothing', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      final ctrl = c.read(ringingControllerProvider(_ringingArgs).notifier);
      await ctrl.cancel();
      await ctrl.cancel();
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.cancelled);
      expect(calls.log.where((e) => e.startsWith('end')), ['end CALL-1 CANCELLED']);
    });

    testCalls('mute and speaker toggle', (t) async {
      final c = _container(_FakeCalls(_session()));
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      final ctrl = c.read(ringingControllerProvider(_ringingArgs).notifier)
        ..toggleMute()
        ..toggleSpeaker();
      expect(c.read(ringingControllerProvider(_ringingArgs)).muted, isTrue);
      expect(c.read(ringingControllerProvider(_ringingArgs)).speaker, isTrue);
      ctrl.toggleMute();
      expect(c.read(ringingControllerProvider(_ringingArgs)).muted, isFalse);
    });

    testCalls('the ring outlasting the server timeout plus grace gives up as unavailable', (t) async {
      var now = _now;
      final calls = _FakeCalls(_session());
      final c = ProviderContainer(
        overrides: [callsRepositoryProvider.overrideWithValue(calls), clockProvider.overrideWithValue(() => now)],
        retry: (count, error) => null,
      );
      _open.add(c);
      c.listen(ringingControllerProvider(_ringingArgs), (_, _) {});
      await t.pump();
      now = now.add(const Duration(seconds: 36));
      await t.pump(RingingController.pollEvery);
      expect(c.read(ringingControllerProvider(_ringingArgs)).phase, RingingPhase.unavailable);
      expect(calls.log, contains('end CALL-1 NO_ANSWER'));
    });

    testCalls('without a call or host route param the screen fails as dropped', (t) async {
      const args = (callId: null, hostId: null, kind: CallKind.video);
      final c = _container(_FakeCalls(_session()));
      c.listen(ringingControllerProvider(args), (_, _) {});
      await t.pump();
      expect(c.read(ringingControllerProvider(args)).phase, RingingPhase.dropped);
    });
  });

  group('18 incoming controller', () {
    for (final resume in [true, false]) {
      testCalls('permission callback before resume accepts only after visible resume: $resume', (t) async {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final calls = _FakeCalls(_session(mode: 'VOICE'));
        final permissions = _FakePermissions(PermissionAnswer.denied)..requestGate = Completer<PermissionAnswer>();
        final c = _container(calls, permissions: permissions);
        c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
        await t.pump();
        final accepting = c.read(incomingControllerProvider('CALL-1').notifier).accept();
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        permissions.requestGate!.complete(PermissionAnswer.granted);
        await t.pump();
        expect(calls.log.where((s) => s.startsWith('accept ')), isEmpty);
        if (resume) {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        } else {
          await t.pump(const Duration(seconds: 2));
        }
        await t.pump();
        await accepting;
        expect(calls.log.where((s) => s.startsWith('accept ')), resume ? hasLength(1) : isEmpty);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
    }
    testCalls('loads the call and rings with a deadline from the ring timeout', (t) async {
      final c = _container(_FakeCalls(_session()));
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingLoading>());
      await t.pump();
      final s = c.read(incomingControllerProvider('CALL-1'));
      expect(s, isA<IncomingRinging>().having((e) => e.deadline, 'deadline', _now.add(const Duration(seconds: 30))));
    });

    testCalls('a call that already ended shows Auto-Declined; a failed load leaves', (t) async {
      final ended = _container(_FakeCalls(_session(status: 'ENDED', endReason: 'CANCELLED')));
      ended.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      expect(ended.read(incomingControllerProvider('CALL-1')), isA<IncomingMissed>());

      final broken = _container(_FakeCalls(_session())..failure = _api('CALL_NOT_FOUND'));
      broken.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      expect(broken.read(incomingControllerProvider('CALL-1')), isA<IncomingGone>());
    });

    testCalls('the countdown running out declines with NO_ANSWER and shows Auto-Declined', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      await t.pump(const Duration(seconds: 29));
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingRinging>());
      await t.pump(const Duration(seconds: 2));
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingMissed>());
      expect(calls.log, contains('decline CALL-1 NO_ANSWER'));
    });

    testCalls('auto-decline still shows when the server call fails', (t) async {
      final calls = _FakeCalls(_session())..declineFailure = const NetworkFailure();
      final c = _container(calls);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      await t.pump(const Duration(seconds: 31));
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingMissed>());
    });

    testCalls('accept asks for microphone and camera, then accepts', (t) async {
      final calls = _FakeCalls(_session(status: 'CONNECTING'));
      final c = _container(calls);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      calls.current = _session();
      await t.pump();
      calls.current = _session(status: 'CONNECTING');
      await c.read(incomingControllerProvider('CALL-1').notifier).accept();
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingAccepted>());
      expect(calls.log, contains('accept CALL-1 null'));
    });

    testCalls('a video call is answered as video: camera needed, no mode sent', (t) async {
      final calls = _FakeCalls(_session());
      final permissions = _FakePermissions(PermissionAnswer.granted);
      final c = _container(calls, permissions: permissions);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      calls.current = _session(status: 'CONNECTING');
      await c.read(incomingControllerProvider('CALL-1').notifier).accept();
      final s = c.read(incomingControllerProvider('CALL-1'));
      expect(s, isA<IncomingAccepted>().having((e) => e.call.kind, 'kind', CallKind.video));
      expect(calls.log, contains('accept CALL-1 null'));
      expect(permissions.asked, contains(AppPermission.camera));
    });

    testCalls('a blocked permission shows the dialog state; Not now and Open Settings clear it', (t) async {
      final calls = _FakeCalls(_session());
      final permissions = _FakePermissions(PermissionAnswer.blocked);
      final c = _container(calls, permissions: permissions);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      final ctrl = c.read(incomingControllerProvider('CALL-1').notifier);
      await ctrl.accept();
      var s = c.read(incomingControllerProvider('CALL-1')) as IncomingRinging;
      expect(s.blocked, AppPermission.microphone);
      expect(s.accepting, isFalse);
      expect(calls.log.where((e) => e.startsWith('accept')), isEmpty);
      ctrl.dismissPermission();
      expect((c.read(incomingControllerProvider('CALL-1')) as IncomingRinging).blocked, isNull);
      await ctrl.accept();
      await ctrl.openSettings();
      s = c.read(incomingControllerProvider('CALL-1')) as IncomingRinging;
      expect(s.blocked, isNull);
      expect(permissions.settingsOpened, 1);
    });

    testCalls('an accept failure keeps ringing with the failed flag; CALL_ALREADY_ENDED is Auto-Declined', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      final ctrl = c.read(incomingControllerProvider('CALL-1').notifier);
      calls.failure = const NetworkFailure();
      await ctrl.accept();
      final s = c.read(incomingControllerProvider('CALL-1')) as IncomingRinging;
      expect(s.failed, isTrue);
      expect(s.accepting, isFalse);
      ctrl.clearFailure();
      expect((c.read(incomingControllerProvider('CALL-1')) as IncomingRinging).failed, isFalse);
      calls.failure = _api('CALL_ALREADY_ENDED');
      await ctrl.accept();
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingMissed>());
    });

    testCalls('decline leaves at once and tells the server', (t) async {
      final calls = _FakeCalls(_session());
      final c = _container(calls);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      await c.read(incomingControllerProvider('CALL-1').notifier).decline();
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingDeclined>());
      expect(calls.log, contains('decline CALL-1 DECLINED'));
    });

    testCalls('call.ended from the caller shows Auto-Declined', (t) async {
      final bus = CallEventBus();
      addTearDown(bus.close);
      final c = _container(_FakeCalls(_session()), events: bus);
      c.listen(incomingControllerProvider('CALL-1'), (_, _) {});
      await t.pump();
      bus.add(const CallEnded('CALL-1', CallEndReason.cancelled));
      await t.pump();
      expect(c.read(incomingControllerProvider('CALL-1')), isA<IncomingMissed>());
    });
  });

  group('screens', () {
    Future<GoRouter> pumpScreens(
      WidgetTester t,
      String location, {
      required _FakeCalls calls,
      bool online = true,
    }) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox()),
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '17' => RingingScreen(params: state.uri.queryParameters),
              '18' => IncomingScreen(params: state.uri.queryParameters),
              _ => Text('screen ${state.pathParameters['id']}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            callsRepositoryProvider.overrideWithValue(calls),
            devicePermissionsProvider.overrideWithValue(_FakePermissions(PermissionAnswer.granted)),
            onlineProvider.overrideWith((ref) => Stream.value(online)),
          ],
          retry: (count, error) => null,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pump();
      await t.pump();
      return router;
    }

    testWidgets('recovered caller renders fallback notice from its snapshot without a route hint', (t) async {
      final call = CallSession.fromJson(
        Json({..._callJson(mode: 'VOICE'), 'quick_match_attempt_id': 'attempt-1', 'match_result': 'FALLBACK'}),
      );
      await pumpScreens(t, '/screen/17?call=CALL-1&mode=voice', calls: _FakeCalls(call));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Connecting with another available host'), findsOneWidget);
      expect(call.quickMatchAttemptId, 'attempt-1');
      expect(call.asVideo().matchResult, 'FALLBACK');
      await t.pumpWidget(const SizedBox.shrink());
    });

    String at(GoRouter r) => r.state.uri.toString();

    /// The label of a call button sits under its circle; the tap target is the circle.
    Future<void> tapCall(WidgetTester t, String label) async {
      await t.tap(find.bySemanticsLabel(label));
    }

    testWidgets('17: End cancels ringing and leaves to the host profile', (t) async {
      final calls = _FakeCalls(_session());
      final router = await pumpScreens(t, '/screen/17?host=HST-1&mode=video', calls: calls);
      expect(find.text('End'), findsOneWidget);
      await tapCall(t, 'End');
      await t.pump();
      await t.pump();
      expect(calls.log, contains('end CALL-1 CANCELLED'));
      expect(at(router), startsWith('/screen/16'));
    });

    testWidgets('17: the host picking up opens 19 for video, 20 for voice', (t) async {
      final calls = _FakeCalls(_session());
      final router = await pumpScreens(t, '/screen/17?host=HST-1&mode=video', calls: calls);
      calls.current = _session(status: 'ACTIVE');
      await t.pump(RingingController.pollEvery);
      await t.pump();
      expect(at(router), '/screen/19?call=CALL-1&mode=video');

      final voice = _FakeCalls(_session(mode: 'VOICE'));
      final router2 = await pumpScreens(t, '/screen/17?host=HST-1&mode=voice', calls: voice);
      voice.current = _session(status: 'ACTIVE', mode: 'VOICE');
      await t.pump(RingingController.pollEvery);
      await t.pump();
      expect(at(router2), '/screen/20?call=CALL-1&mode=voice');
    });

    testWidgets('17: insufficient balance opens 30', (t) async {
      final calls = _FakeCalls(_session())..failure = _api('CALL_INSUFFICIENT_BALANCE');
      final router = await pumpScreens(t, '/screen/17?host=HST-1&mode=video', calls: calls);
      expect(at(router), startsWith('/screen/30'));
    });

    testWidgets('17: offline before the call is up shows the offline state', (t) async {
      final calls = _FakeCalls(_session())..failure = const NetworkFailure();
      await pumpScreens(t, '/screen/17?host=HST-1&mode=video', calls: calls, online: false);
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.callCancel), findsNothing);
    });

    testWidgets('18: shows the caller; Accept opens 19; a video call offers no Audio Only', (t) async {
      final calls = _FakeCalls(_session());
      final router = await pumpScreens(t, '/screen/18?call=CALL-1', calls: calls);
      expect(find.text('Rohan_K'), findsOneWidget);
      expect(find.text('Recharged 5,000+'), findsNothing);
      expect(find.text('Audio Only'), findsNothing);
      calls.current = _session(status: 'CONNECTING');
      await tapCall(t, 'Answer');
      await t.pump();
      await t.pump();
      expect(at(router), '/screen/19?call=CALL-1&mode=video');
    });

    testWidgets('18: Decline leaves to the dashboard when there is nothing to go back to', (t) async {
      final calls = _FakeCalls(_session());
      final router = await pumpScreens(t, '/screen/18?call=CALL-1', calls: calls);
      await tapCall(t, 'Decline');
      await t.pump();
      await t.pump();
      expect(calls.log, contains('decline CALL-1 DECLINED'));
      expect(at(router), startsWith('/screen/24'));
    });

    testWidgets('18: the countdown running out shows Auto-Declined; Back to dashboard opens 24', (t) async {
      final calls = _FakeCalls(_session());
      final router = await pumpScreens(t, '/screen/18?call=CALL-1', calls: calls);
      await t.pump(const Duration(seconds: 31));
      await t.pump();
      expect(find.text('Auto-declined'), findsOneWidget);
      await t.tap(find.text('Back to dashboard'));
      await t.pump();
      await t.pump();
      expect(at(router), startsWith('/screen/24'));
    });

    testWidgets('18: a call that cannot be loaded leaves', (t) async {
      final calls = _FakeCalls(_session())..failure = _api('CALL_NOT_FOUND');
      final router = await pumpScreens(t, '/screen/18?call=CALL-1', calls: calls);
      expect(at(router), startsWith('/screen/24'));
    });

    testWidgets('38: the warning card closes with I understand; Call-Terminated has OK', (t) async {
      var understood = 0;
      var ok = 0;
      Future<void> show(ModerationLevel level) async {
        await t.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: ModerationOverlay(level: level, onUnderstand: () => understood++, onOk: () => ok++),
          ),
        );
        await t.pump();
      }

      await show(ModerationLevel.warning);
      expect(find.text('Potential policy violation detected'), findsOneWidget);
      await t.tap(find.text('I understand'));
      expect(understood, 1);
      await show(ModerationLevel.ownCameraFlagged);
      expect(find.text('Your camera was flagged. Please check what is visible.'), findsOneWidget);
      await show(ModerationLevel.terminated);
      expect(find.text('This call was ended because of a policy violation.'), findsOneWidget);
      await t.tap(find.text('OK'));
      expect(ok, 1);
    });
  });
}
