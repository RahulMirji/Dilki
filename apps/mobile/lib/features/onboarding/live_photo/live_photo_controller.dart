import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/data/live_photo_api.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';

enum LivePhotoStep { intro, camera, review, uploading, failed }

class LivePhotoState {
  const LivePhotoState({
    this.step = LivePhotoStep.intro,
    this.cameraReady = false,
    this.cameraBlocked = false,
    this.face = FacePresence.unknown,
    this.photo,
    this.progress = 0,
    this.busy = false,
    this.skipping = false,
  });

  final LivePhotoStep step;

  /// The preview runs (camera step).
  final bool cameraReady;

  /// The camera permission is off for good: the "Camera access is off" dialog shows over the
  /// camera step (Permission-Denied).
  final bool cameraBlocked;
  final FacePresence face;

  /// The captured JPEG (review, uploading, failed).
  final Uint8List? photo;

  /// Share of the photo sent while uploading, 0 to 1.
  final double progress;

  /// The permission request, the camera or a capture is working: the controls wait.
  final bool busy;
  final bool skipping;

  /// The shutter takes a photo: the preview runs and no detector reports a missing face.
  bool get canCapture => step == LivePhotoStep.camera && cameraReady && !busy && face != FacePresence.missing;

  LivePhotoState copyWith({
    LivePhotoStep? step,
    bool? cameraReady,
    bool? cameraBlocked,
    FacePresence? face,
    double? progress,
    bool? busy,
    bool? skipping,
  }) => LivePhotoState(
    step: step ?? this.step,
    cameraReady: cameraReady ?? this.cameraReady,
    cameraBlocked: cameraBlocked ?? this.cameraBlocked,
    face: face ?? this.face,
    photo: photo,
    progress: progress ?? this.progress,
    busy: busy ?? this.busy,
    skipping: skipping ?? this.skipping,
  );
}

/// 06A Live Photo: Intro, the front camera, review, upload; or skip for now.
class LivePhotoController extends Notifier<LivePhotoState> {
  StreamSubscription<FacePresence>? _faces;

  /// Watched so the camera lives (and is closed) with this controller.
  late LiveCamera _camera;

  @override
  LivePhotoState build() {
    _camera = ref.watch(liveCameraProvider);
    ref.onDispose(() => _faces?.cancel());
    return const LivePhotoState();
  }

  CameraPermission get _permission => ref.read(cameraPermissionProvider);

  /// Take live photo (Intro): asks for the camera, then opens it. A permission that is off
  /// for good shows the dialog over the camera step; a plain refusal stays on the Intro.
  Future<void> openCamera() async {
    if (state.busy || state.skipping) return;
    state = state.copyWith(busy: true);
    final access = await _permission.request();
    if (!ref.mounted) return;
    switch (access) {
      case CameraAccess.granted:
        await _start();
      case CameraAccess.blocked:
        state = const LivePhotoState(step: LivePhotoStep.camera, cameraBlocked: true);
      case CameraAccess.denied:
        state = state.copyWith(busy: false);
    }
  }

  Future<void> _start() async {
    state = const LivePhotoState(step: LivePhotoStep.camera, busy: true);
    try {
      await _camera.open();
    } on Object {
      // No usable camera: the viewfinder stays empty and the shutter off.
      if (ref.mounted) state = state.copyWith(busy: false);
      return;
    }
    if (!ref.mounted) return;
    await _faces?.cancel();
    _faces = _camera.faces.listen((face) {
      if (ref.mounted && state.step == LivePhotoStep.camera) state = state.copyWith(face: face);
    });
    state = state.copyWith(cameraReady: true, busy: false);
  }

  Future<void> _stop() async {
    await _faces?.cancel();
    _faces = null;
    await _camera.close();
  }

  Future<void> capture() async {
    if (!state.canCapture) return;
    state = state.copyWith(busy: true);
    try {
      final bytes = Uint8List.fromList(await _camera.capture());
      await _stop();
      if (ref.mounted) state = LivePhotoState(step: LivePhotoStep.review, photo: bytes);
    } on Object {
      // The capture failed: the camera keeps running for another try.
      if (ref.mounted) state = state.copyWith(busy: false);
    }
  }

  /// Retake (Review, Upload-Failed): back to the running camera.
  Future<void> retake() => _start();

  /// Not now (Permission-Denied dialog): back to the Intro.
  void closeBlocked() => state = const LivePhotoState();

  Future<void> openSettings() => _permission.openSettings();

  /// The app came back to the foreground: a camera allowed in the settings meanwhile opens,
  /// and a camera step whose preview was stopped starts it again.
  Future<void> resumed() async {
    if (state.cameraBlocked) {
      if (await _permission.status() == CameraAccess.granted && ref.mounted) await _start();
    } else if (state.step == LivePhotoStep.camera && !state.cameraReady && !state.busy) {
      await _start();
    }
  }

  /// The app went to the background: the camera is released.
  Future<void> paused() async {
    if (state.step != LivePhotoStep.camera || !state.cameraReady) return;
    state = state.copyWith(cameraReady: false, face: FacePresence.unknown);
    await _stop();
  }

  /// Back (top bar or system): camera to Intro, review and failed to the camera. Returns
  /// true when the screen itself should go back (from the Intro).
  Future<bool> back() async {
    switch (state.step) {
      case LivePhotoStep.intro:
        return !state.skipping && !state.busy;
      case LivePhotoStep.camera:
        state = const LivePhotoState();
        await _stop();
        return false;
      case LivePhotoStep.review:
      case LivePhotoStep.failed:
        await _start();
        return false;
      case LivePhotoStep.uploading:
        return false;
    }
  }

  /// Use photo (Review) and Try again (Upload-Failed): uploads the photo and sets it as the
  /// live photo. Returns the next session on success; a failure or a rejected photo shows
  /// Upload-Failed.
  Future<SessionInfo?> save() async {
    final photo = state.photo;
    if (photo == null || state.step == LivePhotoStep.uploading) return null;
    state = state.copyWith(step: LivePhotoStep.uploading, progress: 0);
    try {
      final status = await ref
          .read(livePhotoUploaderProvider)
          .upload(
            photo,
            onProgress: (sent) {
              if (ref.mounted) state = state.copyWith(progress: sent);
            },
          );
      if (status.state == UploadState.ready) return await ref.read(livePhotoApiProvider).submit(status.uploadId);
    } on AppFailure {
      // Shown below, like a rejected photo.
    }
    if (ref.mounted) state = state.copyWith(step: LivePhotoStep.failed);
    return null;
  }

  /// Skip for now (Intro). Returns the next session; null when the request failed (the
  /// Intro stays).
  Future<SessionInfo?> skip() async {
    if (state.step != LivePhotoStep.intro || state.skipping || state.busy) return null;
    state = state.copyWith(skipping: true);
    try {
      return await ref.read(livePhotoApiProvider).skip();
    } on AppFailure {
      return null;
    } finally {
      if (ref.mounted) state = state.copyWith(skipping: false);
    }
  }
}

final livePhotoControllerProvider = NotifierProvider.autoDispose<LivePhotoController, LivePhotoState>(
  LivePhotoController.new,
);
