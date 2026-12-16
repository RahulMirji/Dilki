import 'dart:async';
import 'dart:collection';

import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/livekit_call_media.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as rtc;

CallSession _video({
  bool ended = false,
  bool credentials = true,
  CallKind kind = CallKind.video,
  int version = 1,
  bool paid = false,
}) => CallSession(
  id: 'camera-test',
  paid: paid,
  kind: kind,
  version: version,
  status: ended ? CallStatus.ended : CallStatus.connecting,
  peer: const CallPeer(id: 'peer', name: 'Peer'),
  ringTimeout: const Duration(seconds: 30),
  rtc: credentials
      ? const CallRtcCredentials(url: 'ws://localhost:7880', token: 'unit-token', identity: 'me', room: 'room')
      : null,
);

class _Permissions extends Fake implements DevicePermissions {
  PermissionAnswer camera = PermissionAnswer.blocked;
  final checked = <AppPermission>[];
  final requested = <AppPermission>[];
  Completer<PermissionAnswer>? cameraRequest;

  @override
  Future<PermissionAnswer> status(AppPermission permission) async {
    checked.add(permission);
    return permission == AppPermission.camera ? camera : PermissionAnswer.granted;
  }

  @override
  Future<PermissionAnswer> request(AppPermission permission) async {
    requested.add(permission);
    return cameraRequest == null ? camera : cameraRequest!.future;
  }
}

class _Participant extends Fake implements rtc.LocalParticipant {
  bool camera = false;
  bool microphone = false;
  bool failCamera = false;
  int cameraStarts = 0;

  @override
  String get identity => 'me';
  @override
  rtc.ConnectionQuality get connectionQuality => rtc.ConnectionQuality.excellent;
  @override
  bool isCameraEnabled() => camera;
  @override
  bool isMicrophoneEnabled() => microphone;
  @override
  Future<rtc.LocalTrackPublication?> setMicrophoneEnabled(
    bool enabled, {
    rtc.AudioCaptureOptions? audioCaptureOptions,
  }) async {
    microphone = enabled;
    return null;
  }

  @override
  Future<rtc.LocalTrackPublication?> setCameraEnabled(
    bool enabled, {
    rtc.CameraCaptureOptions? cameraCaptureOptions,
  }) async {
    if (enabled) {
      cameraStarts++;
      if (failCamera) throw StateError('Camera busy');
    }
    camera = enabled;
    return null;
  }
}

class _Room extends Fake implements rtc.Room {
  final participant = _Participant();
  final emitter = rtc.EventsEmitter<rtc.RoomEvent>();
  int connections = 0;
  int disconnects = 0;

  @override
  rtc.LocalParticipant get localParticipant => participant;
  @override
  String get name => 'room';
  @override
  rtc.ConnectionState get connectionState => rtc.ConnectionState.connected;
  @override
  UnmodifiableMapView<String, rtc.RemoteParticipant> get remoteParticipants => UnmodifiableMapView({});
  @override
  rtc.EventsListener<rtc.RoomEvent> createListener({bool synchronized = false}) => rtc.EventsListener(emitter);
  @override
  Future<void> connect(
    String url,
    String token, {
    rtc.ConnectOptions? connectOptions,
    rtc.RoomOptions? roomOptions,
    rtc.FastConnectOptions? fastConnectOptions,
  }) async => connections++;
  @override
  Future<void> disconnect() async => disconnects++;
  @override
  Future<bool> dispose() async {
    await emitter.dispose();
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('FlutterWebRTC.Method'),
      (_) async => null,
    );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('FlutterWebRTC.Method'),
      null,
    );
  });

  test('a sub-second funded cutoff disconnects even while local peer readiness is false', () async {
    final room = _Room();
    final media = LivekitCallMedia(
      permissions: _Permissions(),
      canConnect: () => true,
      roomFactory: () => room,
      reportState: (_, _, _) async {
        final now = DateTime.now().toUtc();
        return {
          'status': 'ACTIVE',
          'server_time': now.toIso8601String(),
          'billing': {
            'funded_until': now.add(const Duration(milliseconds: 120)).toIso8601String(),
            'control_until': now.add(const Duration(seconds: 5)).toIso8601String(),
          },
        };
      },
    );
    addTearDown(media.close);
    await media.connect(_video(kind: CallKind.voice, paid: true));
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(room.disconnects, 1);
  });

  test('a hung billing report cannot extend the last server control deadline', () async {
    final pending = Completer<Map<String, Object?>?>(), room = _Room();
    var reports = 0;
    final media = LivekitCallMedia(
      permissions: _Permissions(),
      canConnect: () => true,
      roomFactory: () => room,
      reportState: (_, _, _) async {
        reports++;
        if (reports > 1) return pending.future;
        final now = DateTime.now().toUtc();
        return {
          'status': 'ACTIVE',
          'server_time': now.toIso8601String(),
          'billing': {'control_until': now.add(const Duration(milliseconds: 2200)).toIso8601String()},
        };
      },
    );
    try {
      await media.connect(_video(kind: CallKind.voice, paid: true));
      await Future<void>.delayed(const Duration(seconds: 5));
      expect(reports, 2);
      expect(room.disconnects, 1);
    } finally {
      pending.complete(null);
      await media.close();
    }
  });

  for (final hardwareFailure in [false, true]) {
    test('failed ${hardwareFailure ? 'hardware' : 'permission'} upgrade retries on the same server snapshot', () async {
      final permissions = _Permissions()..camera = PermissionAnswer.granted;
      final room = _Room();
      final media = LivekitCallMedia(permissions: permissions, canConnect: () => true, roomFactory: () => room);
      addTearDown(media.close);
      await media.connect(_video(kind: CallKind.voice));
      if (hardwareFailure) {
        room.participant.failCamera = true;
      } else {
        permissions.camera = PermissionAnswer.blocked;
      }
      final snapshot = _video(version: 2);
      await expectLater(media.connect(snapshot), throwsA(isA<StateError>()));
      expect(room.participant.camera, isFalse);
      expect(room.participant.microphone, isTrue);
      expect(room.disconnects, 0);

      permissions.camera = PermissionAnswer.granted;
      room.participant.failCamera = false;
      await media.connect(snapshot);
      expect(room.participant.camera, isTrue);
      expect(room.connections, 1);
      await media.setCamera('camera-test', on: false);
      final starts = room.participant.cameraStarts;
      await media.connect(_video(version: 3));
      expect(room.participant.camera, isFalse, reason: 'A later poll must preserve explicit camera-off.');
      expect(room.participant.cameraStarts, starts);
    });
  }

  test('direct video requires camera consent before creating native media', () async {
    final permissions = _Permissions();
    final media = LivekitCallMedia(permissions: permissions, canConnect: () => true);
    addTearDown(media.close);

    await expectLater(media.connect(_video()), throwsA(isA<StateError>()));

    expect(permissions.checked, [AppPermission.microphone, AppPermission.camera]);
    expect(permissions.requested, isEmpty);
    expect(media.localVideo('camera-test'), isNull);
    expect(media.remoteVideo('camera-test'), isNull);
    final state = await media.states('camera-test').first;
    expect(state.cameraOn, isFalse);
    expect(state.remoteCameraOn, isFalse);
  });

  test('logout during camera consent cannot publish or leak a joining room', () async {
    var allowed = true;
    final permissions = _Permissions()
      ..camera = PermissionAnswer.denied
      ..cameraRequest = Completer<PermissionAnswer>();
    final media = LivekitCallMedia(permissions: permissions, canConnect: () => allowed);
    addTearDown(media.close);
    final joining = media.connect(_video());
    final rejection = expectLater(joining, throwsA(isA<StateError>()));
    for (var i = 0; i < 10 && permissions.requested.isEmpty; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(permissions.requested, [AppPermission.camera]);

    allowed = false;
    final cleanup = media.disconnect('camera-test');
    permissions.cameraRequest!.complete(PermissionAnswer.granted);
    await rejection;
    await cleanup;

    expect(media.localVideo('camera-test'), isNull);
    await expectLater(media.connect(_video()), throwsA(isA<StateError>()));
    expect(permissions.checked, [AppPermission.microphone, AppPermission.camera]);
  });

  test('ended and credential-free video snapshots never request a camera', () async {
    final permissions = _Permissions();
    final media = LivekitCallMedia(permissions: permissions, canConnect: () => true);
    addTearDown(media.close);

    await expectLater(media.connect(_video(ended: true)), throwsA(isA<StateError>()));
    await expectLater(media.connect(_video(credentials: false)), throwsA(isA<StateError>()));

    expect(permissions.checked, isEmpty);
    expect(permissions.requested, isEmpty);
  });

  test('camera controls for a non-current call cannot start a capture', () async {
    final permissions = _Permissions();
    final media = LivekitCallMedia(permissions: permissions, canConnect: () => true);
    addTearDown(media.close);

    await expectLater(media.setCamera('wrong-call', on: true), throwsA(isA<StateError>()));
    await expectLater(media.flipCamera('wrong-call'), throwsA(isA<StateError>()));
    await media.disconnect('wrong-call');

    expect(permissions.checked, isEmpty);
    expect(media.localVideo('wrong-call'), isNull);
  });
}
