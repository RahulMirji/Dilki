import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/verification_playback.dart';
import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_controller.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 08 Video Verification: wires [VideoController] to [VideoView]. The language sheet first (when
/// there is a choice), then the camera with the script; Submit goes on to 09A.
class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key});

  @override
  ConsumerState<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> with WidgetsBindingObserver {
  bool _dialogOpen = false;
  Timer? _guideTimer;
  int _guideStep = 0;
  bool _guideFinished = false;
  bool _guideQueued = false;
  bool _active = true;
  final _capturePreviewKey = GlobalKey();

  VideoController get _ctrl => ref.read(videoControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(videoControllerProvider, (previous, next) {
      if (_canShowGuide(next)) {
        _queueGuide();
      } else {
        _pauseGuide();
      }
      if (next is VideoCountdown && previous is! VideoCountdown) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || ref.read(videoControllerProvider) is! VideoCountdown) return;
          final previewContext = _capturePreviewKey.currentContext;
          if (previewContext != null) {
            unawaited(
              Scrollable.ensureVisible(
                previewContext,
                alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
              ),
            );
          }
        });
      }
      if (next is VideoSubmitted) {
        context.goScreen('09A');
      } else if (next is VideoPermissionDenied && !_dialogOpen) {
        unawaited(_askSettings(next.permission));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_canShowGuide(ref.read(videoControllerProvider))) _queueGuide();
  }

  @override
  void dispose() {
    _pauseGuide();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active && _canShowGuide(ref.read(videoControllerProvider))) {
      _queueGuide();
    } else {
      _pauseGuide();
    }
  }

  bool _canShowGuide(VideoState state) =>
      state is VideoReady || state is VideoPreparingCamera || state is VideoCameraFailed;

  void _pauseGuide() {
    _guideTimer?.cancel();
    _guideTimer = null;
  }

  void _queueGuide() {
    if (_guideFinished || _guideTimer != null || _guideQueued || !_active) return;
    _guideQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_beginGuide());
    });
  }

  Future<void> _beginGuide() async {
    var failed = false;
    // Both examples must be available before their two-second viewing windows begin.
    await Future.wait([
      for (final asset in [PositioningGuideArt.correct, PositioningGuideArt.incorrect])
        precacheImage(AssetImage(asset), context, onError: (_, _) => failed = true),
    ]);
    _guideQueued = false;
    if (!mounted || !_active || _guideFinished || !_canShowGuide(ref.read(videoControllerProvider))) return;
    if (failed) {
      _finishGuide();
      return;
    }
    setState(() => _guideStep = 0);
    _guideTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || !_active || !_canShowGuide(ref.read(videoControllerProvider))) {
        _pauseGuide();
      } else if (_guideStep == 3) {
        _finishGuide();
      } else {
        setState(() => _guideStep++);
      }
    });
  }

  void _finishGuide() {
    _pauseGuide();
    setState(() => _guideFinished = true);
  }

  void _replayGuide() {
    if (!_canShowGuide(ref.read(videoControllerProvider))) return;
    _pauseGuide();
    setState(() {
      _guideStep = 0;
      _guideFinished = false;
    });
    _queueGuide();
  }

  Future<void> _askSettings(VideoPermission permission) async {
    _dialogOpen = true;
    final l = AppLocalizations.of(context);
    final mic = permission == VideoPermission.microphone;
    final open = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => DilkiDialog(
        icon: mic ? LucideGlyph.micOff : LucideGlyph.camera,
        title: mic ? l.verifyMicOffTitle : l.verifyCameraOffTitle,
        body: mic ? l.verifyMicOffBody : l.verifyCameraOffBody,
        actions: [
          DilkiButton(label: l.verifyOpenSettings, onPressed: () => Navigator.of(dialog).pop(true)),
          DilkiButton(
            label: l.verifyNotNow,
            kind: DilkiButtonKind.ghost,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (open ?? false) {
      await ref.read(cameraPermissionProvider).openSettings();
      if (mounted) await _ctrl.start();
    } else {
      _back();
    }
  }

  void _back() {
    // A sheet reopened from Ready closes back to its script; otherwise 08 closes.
    if (_ctrl.dismissLanguage()) return;
    context.backOrScreen('07');
  }

  static ScriptLanguage? _languageOf(ScriptLanguages languages, String code) {
    for (final o in languages.options) {
      if (o.code == code) return o;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(videoControllerProvider);
    // A sheet reopened from Ready keeps that page (camera, script) behind it.
    final s = switch (state) {
      VideoChoosingLanguage(:final languages, :final previous?) => VideoReady(
        challenge: previous,
        languages: languages,
      ),
      _ => state,
    };
    final online = isOnline(ref);
    final camera = ref.watch(videoCameraProvider);
    final captureSetup =
        s is VideoStarting ||
        s is VideoChoosingLanguage ||
        s is VideoPermissionDenied ||
        s is VideoLoadFailed ||
        s is VideoDailyLimit ||
        s is VideoPreparingCamera ||
        s is VideoCameraFailed;
    final example = !_guideFinished && (captureSetup || _canShowGuide(s))
        ? (_guideStep.isEven ? PositioningExample.correct : PositioningExample.incorrect)
        : null;

    final Widget? preview = switch (s) {
      VideoReady() || VideoCountdown() || VideoRecording() => camera.buildPreview(),
      VideoReview(:final clip) ||
      VideoUploadFailed(:final clip) ||
      VideoUploading(:final clip) => VerificationPlayback(bytes: clip, enabled: s is! VideoUploading),
      _ => null,
    };
    final (ring, remaining, recording) = switch (s) {
      VideoRecording(:final challenge, :final elapsed) => (
        elapsed.inMilliseconds / challenge.duration.inMilliseconds,
        challenge.duration - elapsed,
        true,
      ),
      VideoReady(:final challenge) || VideoCountdown(:final challenge) => (0.0, challenge.duration, false),
      _ => (0.0, null, false),
    };
    final VideoBanner? banner = !online
        ? VideoBanner.offline
        : switch (s) {
            VideoReady(precheck: Precheck.lowLight) => VideoBanner.lowLight,
            VideoReady(precheck: Precheck.offCentre) => VideoBanner.offCentre,
            VideoReady(precheck: Precheck.faceLost) => VideoBanner.faceLost,
            VideoDailyLimit() => VideoBanner.dailyLimit,
            VideoUploadFailed(preparationFailed: true) => VideoBanner.preparationFailed,
            VideoUploadFailed(failure: NetworkFailure(timedOut: false)) => VideoBanner.uploadPaused,
            VideoUploadFailed() => VideoBanner.uploadFailed,
            VideoPreparationFailed() => VideoBanner.preparationFailed,
            VideoLoadFailed() => VideoBanner.error,
            VideoCameraFailed() => VideoBanner.cameraUnavailable,
            _ => null,
          };
    final VideoPrompt? prompt = switch (s) {
      VideoReview() => VideoPrompt(text: l.verifyVideoPromptDone, step: 0, count: 0),
      VideoUploading() => VideoPrompt(text: l.verifyVideoPromptSending, step: 0, count: 0),
      _ => null,
    };
    final VideoScript? script = switch (s) {
      VideoReady(:final challenge) ||
      VideoPreparingCamera(:final challenge) ||
      VideoCameraFailed(:final challenge) ||
      VideoPreparingClip(:final challenge) ||
      VideoPreparationFailed(:final challenge) ||
      VideoCountdown(:final challenge) ||
      VideoReview(:final challenge) ||
      VideoUploading(:final challenge) ||
      VideoUploadFailed(:final challenge) => VideoScript(sentences: challenge.sentences),
      VideoRecording(:final challenge) => VideoScript(sentences: challenge.sentences, current: s.sentenceIndex),
      _ => null,
    };
    final ({VideoCheck? failing})? checks = switch (s) {
      VideoReady(:final precheck) => (
        failing: switch (precheck) {
          Precheck.lowLight => VideoCheck.light,
          Precheck.offCentre => VideoCheck.face,
          _ => null,
        },
      ),
      _ => null,
    };
    final VideoActions actions = switch (s) {
      VideoCountdown() || VideoRecording() => const VideoActionsCancel(),
      VideoPreparingClip() => const VideoActionsPrepare(),
      VideoPreparationFailed() => const VideoActionsRetake(),
      VideoReview() => const VideoActionsReview(),
      VideoUploading(:final fraction, :final preparing) => VideoActionsProgress(fraction, preparing: preparing),
      VideoUploadFailed() => const VideoActionsTryAgain(),
      VideoCameraFailed() => const VideoActionsRetrySetup(camera: true, enabled: true),
      VideoLoadFailed() => VideoActionsRetrySetup(enabled: online),
      VideoReady(:final precheck) => VideoActionsStart(
        enabled: online && _guideFinished && (precheck == Precheck.ok || precheck == Precheck.faceLost),
      ),
      _ => const VideoActionsStart(enabled: false),
    };
    final (ScriptLanguage? language, bool canChange) = switch (s) {
      VideoReady(:final challenge, :final languages) => (
        _languageOf(languages, challenge.language),
        languages.options.length > 1,
      ),
      VideoPreparingCamera(:final challenge, :final languages) ||
      VideoCameraFailed(:final challenge, :final languages) ||
      VideoPreparingClip(:final challenge, :final languages) ||
      VideoPreparationFailed(:final challenge, :final languages) ||
      VideoCountdown(:final challenge, :final languages) ||
      VideoRecording(:final challenge, :final languages) ||
      VideoReview(:final challenge, :final languages) ||
      VideoUploading(:final challenge, :final languages) ||
      VideoUploadFailed(:final challenge, :final languages) => (_languageOf(languages, challenge.language), false),
      VideoChoosingLanguage(:final languages, :final selected) => (_languageOf(languages, selected), false),
      _ => (null, false),
    };
    final VideoLanguageSheet? sheet = switch (state) {
      VideoChoosingLanguage(:final languages, :final selected, :final previous) => VideoLanguageSheet(
        languages: languages.options,
        selected: selected,
        onSelect: _ctrl.pickLanguage,
        onContinue: online ? () => unawaited(_ctrl.confirmLanguage()) : null,
        onDismiss: previous == null ? null : () => _ctrl.dismissLanguage(),
      ),
      _ => null,
    };

    final reopened = state is VideoChoosingLanguage && state.previous != null;
    return PopScope(
      canPop:
          !reopened && s is! VideoCountdown && s is! VideoRecording && s is! VideoPreparingClip && s is! VideoUploading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _ctrl.dismissLanguage();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: VideoView(
            camera: preview,
            ring: ring,
            remaining: remaining,
            recording: recording,
            playButton: s is VideoReview,
            banner: banner,
            prompt: prompt,
            checks: checks,
            actions: actions,
            failure: switch (s) {
              VideoLoadFailed(:final failure) || VideoUploadFailed(:final failure) => failure,
              _ => null,
            },
            online: online,
            showBack: s is! VideoCountdown && s is! VideoRecording && s is! VideoPreparingClip && s is! VideoUploading,
            onBack: _back,
            onStart: () {
              if (_guideFinished) unawaited(_ctrl.record());
            },
            onCancel: () => unawaited(_ctrl.cancel()),
            onSubmit: () => unawaited(_ctrl.submit()),
            onRetake: _ctrl.retake,
            onTryAgain: () {
              if (state is VideoCameraFailed) {
                unawaited(_ctrl.retryCamera());
              } else if (state is VideoLoadFailed) {
                unawaited(_ctrl.start());
              } else {
                unawaited(_ctrl.submit());
              }
            },
            script: script,
            language: language,
            onChangeLanguage: canChange ? _ctrl.changeLanguage : null,
            countdown: s is VideoCountdown ? s.left : null,
            sheet: sheet,
            captureSetup: captureSetup,
            positioningExample: example,
            onSkipGuide: _canShowGuide(state) && !_guideFinished ? _finishGuide : null,
            onReplayGuide: _canShowGuide(state) && _guideFinished ? _replayGuide : null,
            capturePreviewKey: _capturePreviewKey,
          ),
        ),
      ),
    );
  }
}
