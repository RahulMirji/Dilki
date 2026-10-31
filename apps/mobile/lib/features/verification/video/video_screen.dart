import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';
import 'package:frndu_mobile/features/verification/video/video_camera.dart';
import 'package:frndu_mobile/features/verification/video/video_controller.dart';
import 'package:frndu_mobile/features/verification/video/video_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/dialogs/frndu_dialog.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:go_router/go_router.dart';

/// 08 Video Verification: wires [VideoController] to [VideoView]. The language sheet first (when
/// there is a choice), then the camera with the script; Submit goes on to 09A.
class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key});

  @override
  ConsumerState<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> {
  bool _dialogOpen = false;

  VideoController get _ctrl => ref.read(videoControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    ref.listenManual(videoControllerProvider, (_, next) {
      if (next is VideoSubmitted) {
        context.goScreen('09A');
      } else if (next is VideoPermissionDenied && !_dialogOpen) {
        unawaited(_askSettings(next.permission));
      }
    });
  }

  Future<void> _askSettings(VideoPermission permission) async {
    _dialogOpen = true;
    final l = AppLocalizations.of(context);
    final mic = permission == VideoPermission.microphone;
    final open = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => FrnduDialog(
        icon: mic ? LucideGlyph.micOff : LucideGlyph.camera,
        title: mic ? l.verifyMicOffTitle : l.verifyCameraOffTitle,
        body: mic ? l.verifyMicOffBody : l.verifyCameraOffBody,
        actions: [
          FrnduButton(label: l.verifyOpenSettings, onPressed: () => Navigator.of(dialog).pop(true)),
          FrnduButton(
            label: l.verifyNotNow,
            kind: FrnduButtonKind.ghost,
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
    context.canPop() ? context.pop() : context.goScreen('07');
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

    final Widget? preview = switch (s) {
      VideoReady() || VideoCountdown() || VideoRecording() => camera.buildPreview(),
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
            VideoUploadFailed() => VideoBanner.uploadPaused,
            VideoLoadFailed() => VideoBanner.error,
            _ => null,
          };
    final VideoPrompt? prompt = switch (s) {
      VideoReview() => VideoPrompt(text: l.verifyVideoPromptDone, step: 0, count: 0),
      VideoUploading() => VideoPrompt(text: l.verifyVideoPromptSending, step: 0, count: 0),
      _ => null,
    };
    final VideoScript? script = switch (s) {
      VideoReady(:final challenge) || VideoCountdown(:final challenge) => VideoScript(sentences: challenge.sentences),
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
      VideoReview() => const VideoActionsReview(),
      VideoUploading(:final fraction) => VideoActionsProgress(fraction),
      VideoUploadFailed() => const VideoActionsTryAgain(),
      VideoReady(:final precheck) => VideoActionsStart(
        enabled: online && (precheck == Precheck.ok || precheck == Precheck.faceLost),
      ),
      _ => const VideoActionsStart(enabled: false),
    };
    final (ScriptLanguage? language, bool canChange) = switch (s) {
      VideoReady(:final challenge, :final languages) => (
        _languageOf(languages, challenge.language),
        languages.options.length > 1,
      ),
      VideoCountdown(:final challenge, :final languages) ||
      VideoRecording(:final challenge, :final languages) => (_languageOf(languages, challenge.language), false),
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
      canPop: !reopened,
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
            showBack: s is! VideoCountdown && s is! VideoRecording && s is! VideoUploading,
            onBack: _back,
            onStart: () => unawaited(_ctrl.record()),
            onCancel: () => unawaited(_ctrl.cancel()),
            onSubmit: () => unawaited(_ctrl.submit()),
            onRetake: _ctrl.retake,
            onTryAgain: () => unawaited(_ctrl.submit()),
            script: script,
            stepsSeconds: s is VideoReady ? s.challenge.duration.inSeconds : null,
            language: language,
            onChangeLanguage: canChange ? _ctrl.changeLanguage : null,
            countdown: s is VideoCountdown ? s.left : null,
            sheet: sheet,
          ),
        ),
      ),
    );
  }
}
