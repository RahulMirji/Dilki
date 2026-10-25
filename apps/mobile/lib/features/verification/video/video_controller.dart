import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';
import 'package:frndu_mobile/features/verification/video/video_camera.dart';

/// Why Start is blocked before recording (the pre-check chips and banner of 08).
/// Face and light checks need on-device detection (not built): only [faceLost] after a
/// cancelled take is reached today; the others are drawn and have goldens.
enum Precheck { ok, lowLight, offCentre, faceLost }

/// 08 Video Verification.
sealed class VideoState {
  const VideoState();
}

/// Asking for the camera, loading the challenge, opening the camera.
final class VideoStarting extends VideoState {
  const VideoStarting();
}

/// The camera permission is denied (Permission-Denied dialog).
final class VideoPermissionDenied extends VideoState {
  const VideoPermissionDenied();
}

/// No tries left today (Daily-Limit).
final class VideoDailyLimit extends VideoState {
  const VideoDailyLimit();
}

/// The challenge or the camera could not be loaded: Start stays off, the error banner shows.
final class VideoLoadFailed extends VideoState {
  const VideoLoadFailed();
}

final class VideoReady extends VideoState {
  const VideoReady({required this.challenge, this.precheck = Precheck.ok});
  final VideoChallenge challenge;
  final Precheck precheck;
}

final class VideoRecording extends VideoState {
  const VideoRecording({required this.challenge, required this.elapsed});
  final VideoChallenge challenge;
  final Duration elapsed;

  /// The prompt shown now: the challenge's prompts share the clip length evenly.
  int get promptIndex {
    final n = challenge.prompts.length;
    final i = elapsed.inMilliseconds * n ~/ challenge.duration.inMilliseconds;
    return i.clamp(0, n - 1);
  }
}

final class VideoReview extends VideoState {
  const VideoReview({required this.challenge, required this.clip});
  final VideoChallenge challenge;
  final Uint8List clip;
}

final class VideoUploading extends VideoState {
  const VideoUploading({required this.challenge, required this.clip, required this.fraction});
  final VideoChallenge challenge;
  final Uint8List clip;
  final double fraction;
}

final class VideoUploadFailed extends VideoState {
  const VideoUploadFailed({required this.challenge, required this.clip});
  final VideoChallenge challenge;
  final Uint8List clip;
}

/// Submitted: the screen goes on to 09A.
final class VideoSubmitted extends VideoState {
  const VideoSubmitted();
}

class VideoController extends Notifier<VideoState> {
  Timer? _timer;

  static const _tick = Duration(seconds: 1);
  static const dailyLimitCode = 'VERIFICATION_DAILY_LIMIT';

  @override
  VideoState build() {
    ref.onDispose(() => _timer?.cancel());
    unawaited(Future.microtask(start));
    return const VideoStarting();
  }

  VideoCamera get _camera => ref.read(videoCameraProvider);

  /// Permission, challenge and camera (on entry, and again after Settings).
  Future<void> start() async {
    _timer?.cancel();
    state = const VideoStarting();
    final permission = ref.read(cameraPermissionProvider);
    try {
      var access = await permission.status();
      if (access == CameraAccess.denied) access = await permission.request();
      if (!ref.mounted) return;
      if (access != CameraAccess.granted) {
        state = const VideoPermissionDenied();
        return;
      }
      final challenge = await ref.read(verificationRepositoryProvider).challenge();
      if (!ref.mounted) return;
      if (challenge.attemptsLeft <= 0) {
        state = const VideoDailyLimit();
        return;
      }
      await _camera.open();
      if (ref.mounted) state = VideoReady(challenge: challenge);
    } on AppFailure {
      if (ref.mounted) state = const VideoLoadFailed();
    } on Object {
      // Camera plugin errors (no camera, in use by another app).
      if (ref.mounted) state = const VideoLoadFailed();
    }
  }

  Future<void> record() async {
    final s = state;
    if (s is! VideoReady || (s.precheck != Precheck.ok && s.precheck != Precheck.faceLost)) return;
    try {
      await _camera.startRecording();
    } on Object {
      if (ref.mounted) state = const VideoLoadFailed();
      return;
    }
    if (!ref.mounted) return;
    state = VideoRecording(challenge: s.challenge, elapsed: Duration.zero);
    _timer = Timer.periodic(_tick, (_) => unawaited(tick()));
  }

  /// One second of recording; stops at the challenge length.
  @visibleForTesting
  Future<void> tick() async {
    final s = state;
    if (s is! VideoRecording) return;
    final elapsed = s.elapsed + _tick;
    if (elapsed < s.challenge.duration) {
      state = VideoRecording(challenge: s.challenge, elapsed: elapsed);
      return;
    }
    _timer?.cancel();
    state = VideoRecording(challenge: s.challenge, elapsed: s.challenge.duration);
    try {
      final clip = await _camera.stopRecording();
      if (ref.mounted) state = VideoReview(challenge: s.challenge, clip: Uint8List.fromList(clip));
    } on Object {
      if (ref.mounted) state = VideoReady(challenge: s.challenge, precheck: Precheck.faceLost);
    }
  }

  /// Cancel while recording: back to Ready.
  Future<void> cancel() async {
    final s = state;
    if (s is! VideoRecording) return;
    _timer?.cancel();
    state = VideoReady(challenge: s.challenge);
    try {
      await _camera.discardRecording();
    } on Object {
      // The take is dropped either way.
    }
  }

  /// Face lost for more than 2 s while recording (needs face detection): the take is dropped.
  Future<void> faceLost() async {
    final s = state;
    if (s is! VideoRecording) return;
    await cancel();
    if (ref.mounted) state = VideoReady(challenge: s.challenge, precheck: Precheck.faceLost);
  }

  void retake() {
    if (state case VideoReview(:final challenge)) state = VideoReady(challenge: challenge);
  }

  Future<void> submit() async {
    final (challenge, clip) = switch (state) {
      VideoReview(:final challenge, :final clip) ||
      VideoUploadFailed(:final challenge, :final clip) => (challenge, clip),
      _ => (null, null),
    };
    if (challenge == null || clip == null) return;
    state = VideoUploading(challenge: challenge, clip: clip, fraction: 0);
    try {
      await ref
          .read(verificationRepositoryProvider)
          .submitVideo(
            challengeId: challenge.challengeId,
            bytes: clip,
            contentType: VideoMediaType.mp4,
            onProgress: (f) {
              if (ref.mounted && state is VideoUploading) {
                state = VideoUploading(challenge: challenge, clip: clip, fraction: f);
              }
            },
          );
      if (ref.mounted) state = const VideoSubmitted();
    } on ApiFailure catch (e) {
      if (!ref.mounted) return;
      state = e.code == dailyLimitCode ? const VideoDailyLimit() : VideoUploadFailed(challenge: challenge, clip: clip);
    } on AppFailure {
      if (ref.mounted) state = VideoUploadFailed(challenge: challenge, clip: clip);
    }
  }
}

final videoControllerProvider = NotifierProvider.autoDispose<VideoController, VideoState>(VideoController.new);
