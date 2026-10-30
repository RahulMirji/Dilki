import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/live_camera.dart';

/// A [LiveCamera] that records what is asked of it and hands back [shot] when the shutter is pressed.
class FakeLiveCamera implements LiveCamera {
  /// The JPEG the shutter gives (a minimal one: SOI and EOI).
  List<int> shot = [0xff, 0xd8, 0xff, 0xd9];

  bool failOpen = false;
  bool failCapture = false;

  /// While set, [open] waits for it (a camera that is slow to start).
  Completer<void>? openGate;

  int opens = 0;
  int closes = 0;
  int captures = 0;

  @override
  Future<void> open() async {
    await openGate?.future;
    if (failOpen) throw StateError('no camera');
    opens++;
  }

  @override
  Widget buildPreview() => const SizedBox.shrink();

  @override
  Future<List<int>> capture() async {
    if (failCapture) throw StateError('the shutter failed');
    captures++;
    return shot;
  }

  @override
  Future<void> close() async => closes++;

  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

/// A [CameraPermission] that answers [next] to everything.
class FakeCameraPermission implements CameraPermission {
  FakeCameraPermission(this.next);

  CameraAccess next;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<CameraAccess> request() async {
    requests++;
    return next;
  }

  @override
  Future<CameraAccess> status() async => next;

  @override
  Future<void> openSettings() async => settingsOpened++;
}
