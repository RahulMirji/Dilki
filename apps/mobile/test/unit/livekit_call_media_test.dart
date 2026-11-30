import 'dart:async';

import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/livekit_call_media.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

CallSession _video({bool ended = false, bool credentials = true}) => CallSession(
  id: 'camera-test',
  kind: CallKind.video,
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

void main() {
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
