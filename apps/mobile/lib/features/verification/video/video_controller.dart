import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_preparer.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why Start is blocked before recording (the pre-check chips and banner of 08).
/// Face and light checks need on-device detection (not built): only [faceLost] after a
/// cancelled take is reached today; the others are drawn and have goldens.
enum Precheck { ok, lowLight, offCentre, faceLost }

/// Which permission 08 is missing (the Permission-Denied dialog names it).
enum VideoPermission { camera, microphone }

/// 08 Video Verification: choose the script language, read the script aloud on camera, review,
/// submit.
sealed class VideoState {
  const VideoState();
}

/// Loading the script languages, asking for the camera and the mic, loading the script.
final class VideoStarting extends VideoState {
  const VideoStarting();
}

/// More than one script language: the host picks one (the language sheet over 08).
final class VideoChoosingLanguage extends VideoState {
  const VideoChoosingLanguage({required this.languages, required this.selected, this.previous});
  final ScriptLanguages languages;
  final String selected;

  /// The script on screen when the sheet was reopened from Ready (null on entry): closing the
  /// sheet, or keeping its language, returns to it.
  final VideoChallenge? previous;
}

/// A permission is denied (Permission-Denied dialog).
final class VideoPermissionDenied extends VideoState {
  const VideoPermissionDenied(this.permission);
  final VideoPermission permission;
}

/// No tries left today (Daily-Limit).
final class VideoDailyLimit extends VideoState {
  const VideoDailyLimit();
}

/// The languages or the script could not be loaded: Start stays off, the error banner shows.
final class VideoLoadFailed extends VideoState {
  const VideoLoadFailed([this.failure]);
  final AppFailure? failure;
}

/// The script is available while the native camera opens. Start stays off.
final class VideoPreparingCamera extends VideoState {
  const VideoPreparingCamera({required this.challenge, required this.languages});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
}

/// The native camera could not open. Keep the script available for a camera-only retry.
final class VideoCameraFailed extends VideoState {
  const VideoCameraFailed({required this.challenge, required this.languages});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
}

/// Camera on, the instructions and the whole script shown: Start records.
final class VideoReady extends VideoState {
  const VideoReady({required this.challenge, required this.languages, this.precheck = Precheck.ok});
  final VideoChallenge challenge;

  /// The script languages (the header chip reopens the sheet when there is more than one).
  final ScriptLanguages languages;
  final Precheck precheck;
}

/// 3, 2, 1 over the viewfinder before the take starts.
final class VideoCountdown extends VideoState {
  const VideoCountdown({required this.challenge, required this.languages, required this.left});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
  final int left;
}

final class VideoRecording extends VideoState {
  const VideoRecording({required this.challenge, required this.languages, required this.elapsed});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
  final Duration elapsed;

  /// The sentence to read now. The sentences share the clip by their length (a longer
  /// sentence gets more time), so the highlight keeps pace with someone reading evenly.
  int get sentenceIndex => sentenceAt(challenge.sentences, elapsed, challenge.duration);
}

/// Recording is complete; the camera finishes the local file for immediate review.
final class VideoPreparingClip extends VideoState {
  const VideoPreparingClip({required this.challenge, required this.languages});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
}

final class VideoPreparationFailed extends VideoState {
  const VideoPreparationFailed({required this.challenge, required this.languages});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
}

/// The sentence of [sentences] that [elapsed] of [total] falls in, each sentence getting a share
/// of [total] proportional to its length in characters.
@visibleForTesting
int sentenceAt(List<String> sentences, Duration elapsed, Duration total) {
  final lengths = [for (final s in sentences) s.runes.length.clamp(1, 1 << 20)];
  final sum = lengths.fold<int>(0, (a, b) => a + b);
  final at = elapsed.inMilliseconds / total.inMilliseconds * sum;
  var acc = 0;
  for (var i = 0; i < lengths.length; i++) {
    acc += lengths[i];
    if (at < acc) return i;
  }
  return sentences.length - 1;
}

final class VideoReview extends VideoState {
  const VideoReview({required this.challenge, required this.languages, required this.clip});
  final VideoChallenge challenge;
  final ScriptLanguages languages;
  final Uint8List clip;
}

final class VideoUploading extends VideoState {
  const VideoUploading({
    required this.challenge,
    required this.languages,
    required this.clip,
    required this.fraction,
    this.preparing = false,
  });
  final VideoChallenge challenge;
  final ScriptLanguages languages;
  final Uint8List clip;
  final double fraction;
  final bool preparing;
}

final class VideoUploadFailed extends VideoState {
  const VideoUploadFailed({
    required this.challenge,
    required this.languages,
    required this.clip,
    this.failure,
    this.preparationFailed = false,
  });
  final VideoChallenge challenge;
  final ScriptLanguages languages;
  final Uint8List clip;
  final AppFailure? failure;
  final bool preparationFailed;
}

/// Submitted: the screen goes on to 09A.
final class VideoSubmitted extends VideoState {
  const VideoSubmitted();
}

class VideoController extends Notifier<VideoState> {
  Timer? _timer;
  ScriptLanguages? _languages;
  late VideoCamera _camera;
  late VerificationVideoPreparer _preparer;
  Uint8List? _preparedSource;
  Uint8List? _preparedClip;
  int _preparation = 0;

  void _clearPreparedClip() {
    _preparedSource = null;
    _preparedClip = null;
  }

  static const _tick = Duration(seconds: 1);
  static const _cameraOpenDeadline = Duration(seconds: 15);
  static const countdownFrom = 3;
  static const dailyLimitCode = 'HOST_VERIFICATION_LIMIT';

  @override
  VideoState build() {
    ref.onDispose(() => _timer?.cancel());
    // Watched, not read: a read does not keep the autoDispose camera alive, so the opened
    // camera would be disposed and the next read would get a new one that was never opened.
    _camera = ref.watch(videoCameraProvider);
    _preparer = ref.watch(verificationVideoPreparerProvider);
    unawaited(Future.microtask(start));
    return const VideoStarting();
  }

  VerificationRepository get _repo => ref.read(verificationRepositoryProvider);

  /// The language to preselect: the app language when a script exists in it, else the
  /// server's default.
  String _preselect(ScriptLanguages languages) {
    final app = ref.read(localeControllerProvider).languageCode;
    return languages.options.any((o) => o.code == app) ? app : languages.defaultCode;
  }

  /// On entry (and after Settings): the script languages, then the language sheet when there
  /// is a choice, else straight to the script.
  Future<void> start() async {
    if (!ref.mounted) return;
    final previous = state;
    _clearPreparedClip();
    final preparation = ++_preparation;
    _timer?.cancel();
    state = const VideoStarting();
    try {
      final languages = _languages ??= await _repo.scriptLanguages();
      if (!_currentPreparation(preparation)) return;
      if (languages.options.length > 1) {
        state = VideoChoosingLanguage(languages: languages, selected: _preselect(languages));
      } else {
        await _prepare(languages.options.single.code);
      }
    } on CancelledFailure {
      if (_currentPreparation(preparation)) state = previous;
    } on AppFailure catch (failure) {
      if (_currentPreparation(preparation)) state = VideoLoadFailed(failure);
    }
  }

  /// A row of the language sheet.
  void pickLanguage(String code) {
    if (state case VideoChoosingLanguage(:final languages, :final previous)) {
      state = VideoChoosingLanguage(languages: languages, selected: code, previous: previous);
    }
  }

  /// Continue on the language sheet: a new script in the chosen language (the one on screen
  /// when the language did not change).
  Future<void> confirmLanguage() async {
    if (state case VideoChoosingLanguage(:final languages, :final selected, :final previous)) {
      if (previous != null && previous.language == selected) {
        state = VideoReady(challenge: previous, languages: languages);
      } else {
        await _prepare(selected);
      }
    }
  }

  /// The scrim or Back on a sheet reopened from Ready: back to that script. Returns false on
  /// entry (nothing to go back to: the screen closes).
  bool dismissLanguage() {
    if (state case VideoChoosingLanguage(:final languages, :final previous?)) {
      state = VideoReady(challenge: previous, languages: languages);
      return true;
    }
    return false;
  }

  /// The language chip of Ready: back to the sheet (the camera stays open).
  void changeLanguage() {
    final s = state;
    final (challenge, languages) = switch (s) {
      VideoReady(:final challenge, :final languages) => (challenge, languages),
      _ => (null, null),
    };
    if (challenge == null || languages == null || languages.options.length < 2) return;
    state = VideoChoosingLanguage(languages: languages, selected: challenge.language, previous: challenge);
  }

  /// Camera and mic permission, the script in [language], the camera.
  Future<void> _prepare(String language) async {
    if (!ref.mounted) return;
    _clearPreparedClip();
    final languages = _languages;
    if (languages == null) return;
    final preparation = ++_preparation;
    state = const VideoStarting();
    try {
      final camera = ref.read(cameraPermissionProvider);
      var access = await camera.status();
      if (!_currentPreparation(preparation)) return;
      if (access == CameraAccess.denied) access = await camera.request();
      if (!_currentPreparation(preparation)) return;
      if (access != CameraAccess.granted) {
        state = const VideoPermissionDenied(VideoPermission.camera);
        return;
      }
      // The reviewer listens to the script, so the clip needs sound.
      final mic = ref.read(devicePermissionsProvider);
      var heard = await mic.status(AppPermission.microphone);
      if (!_currentPreparation(preparation)) return;
      if (heard == PermissionAnswer.denied) heard = await mic.request(AppPermission.microphone);
      if (!_currentPreparation(preparation)) return;
      if (heard != PermissionAnswer.granted) {
        state = const VideoPermissionDenied(VideoPermission.microphone);
        return;
      }
      final challenge = await _repo.challenge(language);
      if (!_currentPreparation(preparation)) return;
      if (challenge.attemptsLeft <= 0) {
        state = const VideoDailyLimit();
        return;
      }
      await _openCamera(challenge, languages);
    } on ApiFailure catch (failure) {
      if (_currentPreparation(preparation)) {
        state = failure.code == dailyLimitCode ? const VideoDailyLimit() : VideoLoadFailed(failure);
      }
    } on AppFailure catch (failure) {
      if (_currentPreparation(preparation)) state = VideoLoadFailed(failure);
    } on Object catch (failure) {
      // Permission plugin failures happen before a script is available.
      if (_currentPreparation(preparation)) state = VideoLoadFailed(AppFailure.from(failure));
    }
  }

  bool _currentPreparation(int preparation) => ref.mounted && preparation == _preparation;

  Future<void> _openCamera(VideoChallenge challenge, ScriptLanguages languages) async {
    if (!ref.mounted) return;
    final preparation = ++_preparation;
    final opening = VideoPreparingCamera(challenge: challenge, languages: languages);
    final camera = _camera;
    state = opening;
    try {
      await camera.open().timeout(_cameraOpenDeadline);
      if (_currentPreparation(preparation) && identical(state, opening)) {
        state = VideoReady(challenge: challenge, languages: languages);
      }
    } on TimeoutException {
      if (_currentPreparation(preparation) && identical(state, opening)) {
        // Close invalidates this pending native open immediately. Native cleanup
        // may also stall, so let the user retry while it finishes independently.
        unawaited(_releaseCamera(camera));
        state = VideoCameraFailed(challenge: challenge, languages: languages);
      }
    } on Object {
      // Native camera failure does not invalidate the successfully loaded script.
      if (_currentPreparation(preparation) && identical(state, opening)) {
        state = VideoCameraFailed(challenge: challenge, languages: languages);
      }
    }
  }

  Future<void> _releaseCamera(VideoCamera camera) async {
    try {
      await camera.close();
    } on Object {
      // The timed-out attempt is already invalidated; cleanup must not block retry.
    }
  }

  /// Retry the native camera with the same script and challenge.
  Future<void> retryCamera() async {
    if (!ref.mounted) return;
    if (state case VideoCameraFailed(:final challenge, :final languages)) {
      await _openCamera(challenge, languages);
    }
  }

  /// Start: the 3-2-1 countdown, then the take.
  Future<void> record() async {
    final s = state;
    if (s is! VideoReady || (s.precheck != Precheck.ok && s.precheck != Precheck.faceLost)) return;
    state = VideoCountdown(challenge: s.challenge, languages: s.languages, left: countdownFrom);
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => unawaited(tick()));
  }

  /// One second of the countdown or of the take; the take stops at the challenge length.
  @visibleForTesting
  Future<void> tick() async {
    final s = state;
    if (s is VideoCountdown) {
      if (s.left > 1) {
        state = VideoCountdown(challenge: s.challenge, languages: s.languages, left: s.left - 1);
        return;
      }
      _timer?.cancel();
      try {
        await _camera.startRecording();
      } on Object {
        if (ref.mounted) state = const VideoLoadFailed();
        return;
      }
      if (!ref.mounted || state is! VideoCountdown) return;
      state = VideoRecording(challenge: s.challenge, languages: s.languages, elapsed: Duration.zero);
      _timer = Timer.periodic(_tick, (_) => unawaited(tick()));
      return;
    }
    if (s is! VideoRecording) return;
    final elapsed = s.elapsed + _tick;
    if (elapsed < s.challenge.duration) {
      state = VideoRecording(challenge: s.challenge, languages: s.languages, elapsed: elapsed);
      return;
    }
    _timer?.cancel();
    final preparing = VideoPreparingClip(challenge: s.challenge, languages: s.languages);
    state = preparing;
    try {
      final clip = await _camera.stopRecording();
      if (ref.mounted && identical(state, preparing)) {
        state = VideoReview(
          challenge: s.challenge,
          languages: s.languages,
          clip: clip is Uint8List ? clip : Uint8List.fromList(clip),
        );
      }
    } on Object {
      if (ref.mounted && identical(state, preparing)) {
        state = VideoPreparationFailed(challenge: s.challenge, languages: s.languages);
      }
    }
  }

  /// Cancel during the countdown or the take: back to Ready.
  Future<void> cancel() async {
    final s = state;
    if (s is VideoCountdown) {
      _timer?.cancel();
      state = VideoReady(challenge: s.challenge, languages: s.languages);
      return;
    }
    if (s is! VideoRecording && s is! VideoPreparingClip) return;
    _timer?.cancel();
    final (challenge, languages) = switch (s) {
      VideoRecording(:final challenge, :final languages) ||
      VideoPreparingClip(:final challenge, :final languages) => (challenge, languages),
      _ => throw StateError('Not recording or preparing'),
    };
    final reopening = VideoPreparingCamera(challenge: challenge, languages: languages);
    final cameraWasReleased = s is VideoPreparingClip;
    state = cameraWasReleased ? reopening : VideoReady(challenge: challenge, languages: languages);
    try {
      await _camera.discardRecording();
    } on Object {
      // The take is dropped either way.
    }
    if (cameraWasReleased && ref.mounted && identical(state, reopening)) {
      await _openCamera(challenge, languages);
    }
  }

  /// Face lost for more than 2 s while recording (needs face detection): the take is dropped.
  Future<void> faceLost() async {
    final s = state;
    if (s is! VideoRecording) return;
    await cancel();
    if (ref.mounted) state = VideoReady(challenge: s.challenge, languages: s.languages, precheck: Precheck.faceLost);
  }

  /// Retake keeps the same script (the challenge is only used once it is submitted).
  Future<void> retake() async {
    if (state
        case VideoReview(:final challenge, :final languages) ||
            VideoPreparationFailed(:final challenge, :final languages) ||
            VideoUploadFailed(:final challenge, :final languages)) {
      _clearPreparedClip();
      await _openCamera(challenge, languages);
    }
  }

  Future<void> submit() async {
    final (challenge, languages, clip) = switch (state) {
      VideoReview(:final challenge, :final languages, :final clip) ||
      VideoUploadFailed(:final challenge, :final languages, :final clip) => (challenge, languages, clip),
      _ => (null, null, null),
    };
    if (challenge == null || languages == null || clip == null) return;
    state = VideoUploading(challenge: challenge, languages: languages, clip: clip, fraction: 0, preparing: true);
    var preparing = true;
    try {
      if (!identical(_preparedSource, clip)) {
        final prepared = await _preparer.prepare(clip);
        if (!ref.mounted) return;
        _preparedSource = clip;
        _preparedClip = prepared;
      }
      if (!ref.mounted) return;
      preparing = false;
      state = VideoUploading(challenge: challenge, languages: languages, clip: clip, fraction: 0);
      await _repo.submitVideo(
        challengeId: challenge.challengeId,
        bytes: _preparedClip!,
        contentType: VideoMediaType.mp4,
        onProgress: (f) {
          if (ref.mounted && state is VideoUploading) {
            state = VideoUploading(challenge: challenge, languages: languages, clip: clip, fraction: f);
          }
        },
      );
      if (ref.mounted) state = const VideoSubmitted();
    } on ApiFailure catch (e) {
      if (!ref.mounted) return;
      if (e.code == 'HOST_VERIFICATION_CHALLENGE_EXPIRED') {
        await _prepare(challenge.language);
        return;
      }
      state = e.code == dailyLimitCode
          ? const VideoDailyLimit()
          : VideoUploadFailed(
              challenge: challenge,
              languages: languages,
              clip: clip,
              failure: e,
              preparationFailed: preparing,
            );
    } on CancelledFailure {
      if (ref.mounted) state = VideoReview(challenge: challenge, languages: languages, clip: clip);
    } on Object catch (failure) {
      if (ref.mounted) {
        state = VideoUploadFailed(
          challenge: challenge,
          languages: languages,
          clip: clip,
          failure: AppFailure.from(failure),
          preparationFailed: preparing,
        );
      }
    }
  }
}

final videoControllerProvider = NotifierProvider.autoDispose<VideoController, VideoState>(VideoController.new);
