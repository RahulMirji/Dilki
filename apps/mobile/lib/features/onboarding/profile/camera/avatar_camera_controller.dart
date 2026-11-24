import 'dart:async';
import 'dart:typed_data';

import 'package:dilki_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AvatarCameraStatus {
  /// Asking for the camera, opening it, or released while the app is in the background.
  starting,

  /// The preview runs.
  ready,

  /// The camera permission is off for good: the "Camera access is off" dialog shows.
  blocked,

  /// There is nothing to show (the permission was refused, or no camera opens): the screen closes.
  closed,
}

class AvatarCameraState {
  const AvatarCameraState({this.status = AvatarCameraStatus.starting, this.busy = false});

  final AvatarCameraStatus status;

  /// The permission request, the camera or a capture is working: the shutter waits.
  final bool busy;

  /// The shutter takes a photo.
  bool get canCapture => status == AvatarCameraStatus.ready && !busy;

  AvatarCameraState copyWith({AvatarCameraStatus? status, bool? busy}) =>
      AvatarCameraState(status: status ?? this.status, busy: busy ?? this.busy);
}

/// The live camera behind the avatar of 06. A photo for 06 comes from the sensor only: there is
/// no picker and no gallery here, so an existing photo cannot be chosen. It reuses 06A's
/// [LiveCamera] and [CameraPermission].
class AvatarCameraController extends Notifier<AvatarCameraState> {
  /// Watched so the camera lives (and is closed) with this controller.
  late LiveCamera _camera;

  @override
  AvatarCameraState build() {
    _camera = ref.watch(liveCameraProvider);
    return const AvatarCameraState(busy: true);
  }

  CameraPermission get _permission => ref.read(cameraPermissionProvider);

  /// Asks for the camera, then opens it. A refusal closes the screen (tapping the avatar again
  /// asks again); a permission that is off for good shows the dialog.
  Future<void> start() async {
    final access = await _permission.request();
    if (!ref.mounted) return;
    switch (access) {
      case CameraAccess.granted:
        await _open();
      case CameraAccess.blocked:
        state = const AvatarCameraState(status: AvatarCameraStatus.blocked);
      case CameraAccess.denied:
        state = const AvatarCameraState(status: AvatarCameraStatus.closed);
    }
  }

  Future<void> _open() async {
    state = const AvatarCameraState(busy: true);
    try {
      await _camera.open();
    } on Object {
      if (ref.mounted) state = const AvatarCameraState(status: AvatarCameraStatus.closed);
      return;
    }
    if (ref.mounted) state = const AvatarCameraState(status: AvatarCameraStatus.ready);
  }

  /// The shutter: the JPEG of the photo just taken. Null when the camera is not ready or the
  /// capture failed (the camera keeps running for another try). The shutter stays off after a
  /// photo, so a second tap before the screen closes takes nothing.
  Future<Uint8List?> capture() async {
    if (!state.canCapture) return null;
    state = state.copyWith(busy: true);
    try {
      return Uint8List.fromList(await _camera.capture());
    } on Object {
      if (ref.mounted) state = state.copyWith(busy: false);
      return null;
    }
  }

  Future<void> openSettings() => _permission.openSettings();

  /// The app went to the background: the camera is released.
  Future<void> paused() async {
    if (state.status != AvatarCameraStatus.ready || state.busy) return;
    state = const AvatarCameraState();
    await _camera.close();
  }

  /// The app came back: a camera allowed in the settings meanwhile opens, and a released camera
  /// starts again.
  Future<void> resumed() async {
    switch (state.status) {
      case AvatarCameraStatus.blocked:
        if (await _permission.status() == CameraAccess.granted && ref.mounted) await _open();
      case AvatarCameraStatus.starting when !state.busy:
        await _open();
      case AvatarCameraStatus.starting || AvatarCameraStatus.ready || AvatarCameraStatus.closed:
        break;
    }
  }
}

final avatarCameraControllerProvider = NotifierProvider.autoDispose<AvatarCameraController, AvatarCameraState>(
  AvatarCameraController.new,
);
