import 'dart:async';

import 'package:dilki_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:dilki_mobile/features/onboarding/profile/camera/avatar_camera_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/camera_fakes.dart';

ProviderContainer _container(FakeLiveCamera camera, FakeCameraPermission permission) {
  final c = ProviderContainer(
    overrides: [liveCameraProvider.overrideWithValue(camera), cameraPermissionProvider.overrideWithValue(permission)],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  c.listen(avatarCameraControllerProvider, (_, _) {});
  return c;
}

AvatarCameraController _ctrl(ProviderContainer c) => c.read(avatarCameraControllerProvider.notifier);

AvatarCameraState _state(ProviderContainer c) => c.read(avatarCameraControllerProvider);

void main() {
  group('avatar camera (06)', () {
    test('an allowed camera opens, and the shutter is ready', () async {
      final camera = FakeLiveCamera();
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      expect([_state(c).status, _state(c).busy], [AvatarCameraStatus.starting, true], reason: 'working at first');
      expect(_state(c).canCapture, isFalse);
      await _ctrl(c).start();
      expect(_state(c).status, AvatarCameraStatus.ready);
      expect(_state(c).canCapture, isTrue);
      expect(camera.opens, 1);
    });

    test('a refused permission closes the screen without opening a camera', () async {
      final camera = FakeLiveCamera();
      final c = _container(camera, FakeCameraPermission(CameraAccess.denied));
      await _ctrl(c).start();
      expect(_state(c).status, AvatarCameraStatus.closed);
      expect(camera.opens, 0);
    });

    test('a camera that cannot open closes the screen', () async {
      final camera = FakeLiveCamera()..failOpen = true;
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      await _ctrl(c).start();
      expect(_state(c).status, AvatarCameraStatus.closed);
    });

    test(
      'a permission that is off for good shows the dialog; allowed in the settings, the camera opens on return',
      () async {
        final camera = FakeLiveCamera();
        final permission = FakeCameraPermission(CameraAccess.blocked);
        final c = _container(camera, permission);
        await _ctrl(c).start();
        expect(_state(c).status, AvatarCameraStatus.blocked);
        expect(camera.opens, 0);
        await _ctrl(c).openSettings();
        expect(permission.settingsOpened, 1);
        await _ctrl(c).resumed();
        expect(_state(c).status, AvatarCameraStatus.blocked, reason: 'still off');
        permission.next = CameraAccess.granted;
        await _ctrl(c).resumed();
        expect(_state(c).status, AvatarCameraStatus.ready);
        expect(camera.opens, 1);
      },
    );

    test('the shutter gives the photo just taken and stays off, so a second tap takes nothing', () async {
      final camera = FakeLiveCamera();
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      await _ctrl(c).start();
      final photo = await _ctrl(c).capture();
      expect(photo, camera.shot);
      expect(_state(c).canCapture, isFalse);
      expect(await _ctrl(c).capture(), isNull);
      expect(camera.captures, 1);
    });

    test('the shutter does nothing before the camera is ready', () async {
      final camera = FakeLiveCamera();
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      expect(await _ctrl(c).capture(), isNull);
      expect(camera.captures, 0);
    });

    test('a failed capture keeps the camera running for another try', () async {
      final camera = FakeLiveCamera()..failCapture = true;
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      await _ctrl(c).start();
      expect(await _ctrl(c).capture(), isNull);
      expect(_state(c).canCapture, isTrue);
      camera.failCapture = false;
      expect(await _ctrl(c).capture(), camera.shot);
    });

    test('the background releases the camera and coming back opens it again', () async {
      final camera = FakeLiveCamera();
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      await _ctrl(c).start();
      await _ctrl(c).paused();
      expect([_state(c).status, _state(c).busy], [AvatarCameraStatus.starting, false]);
      expect(camera.closes, 1);
      await _ctrl(c).resumed();
      expect(_state(c).status, AvatarCameraStatus.ready);
      expect(camera.opens, 2);
    });

    test('pausing or resuming while the camera is still starting changes nothing', () async {
      final camera = FakeLiveCamera()..openGate = Completer<void>();
      final c = _container(camera, FakeCameraPermission(CameraAccess.granted));
      final starting = _ctrl(c).start();
      await pumpEventQueue();
      await _ctrl(c).paused();
      await _ctrl(c).resumed();
      expect(camera.closes, 0);
      camera.openGate!.complete();
      await starting;
      expect(_state(c).status, AvatarCameraStatus.ready);
      expect(camera.opens, 1, reason: 'opened once');
    });
  });
}
