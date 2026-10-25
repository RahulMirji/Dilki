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

/// 08 Video Verification: wires [VideoController] to [VideoView]; Submit goes on to 09A.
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
        unawaited(_askSettings());
      }
    });
  }

  Future<void> _askSettings() async {
    _dialogOpen = true;
    final l = AppLocalizations.of(context);
    final open = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => FrnduDialog(
        icon: LucideGlyph.camera,
        title: l.verifyCameraOffTitle,
        body: l.verifyCameraOffBody,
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

  void _back() => context.canPop() ? context.pop() : context.goScreen('07');

  String _promptText(AppLocalizations l, GesturePrompt p) => switch (p) {
    GesturePrompt.lookStraight => l.verifyVideoPromptLookStraight,
    GesturePrompt.turnRight => l.verifyVideoPromptTurnRight,
    GesturePrompt.turnLeft => l.verifyVideoPromptTurnLeft,
    GesturePrompt.smile => l.verifyVideoPromptSmile,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(videoControllerProvider);
    final online = isOnline(ref);
    final camera = ref.read(videoCameraProvider);

    final Widget? preview = switch (s) {
      VideoReady() || VideoRecording() => camera.buildPreview(),
      _ => null,
    };
    final (ring, remaining, recording) = switch (s) {
      VideoRecording(:final challenge, :final elapsed) => (
        elapsed.inMilliseconds / challenge.duration.inMilliseconds,
        challenge.duration - elapsed,
        true,
      ),
      VideoReady(:final challenge) => (0.0, challenge.duration, false),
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
      VideoRecording(:final challenge) => VideoPrompt(
        text: _promptText(l, challenge.prompts[(s).promptIndex]),
        step: s.promptIndex + 1,
        count: challenge.prompts.length,
      ),
      VideoReview() => VideoPrompt(text: l.verifyVideoPromptDone, step: 0, count: 0),
      VideoUploading() => VideoPrompt(text: l.verifyVideoPromptSending, step: 0, count: 0),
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
      VideoRecording() => const VideoActionsCancel(),
      VideoReview() => const VideoActionsReview(),
      VideoUploading(:final fraction) => VideoActionsProgress(fraction),
      VideoUploadFailed() => const VideoActionsTryAgain(),
      VideoReady(:final precheck) => VideoActionsStart(
        enabled: online && (precheck == Precheck.ok || precheck == Precheck.faceLost),
      ),
      _ => const VideoActionsStart(enabled: false),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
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
          showBack: s is! VideoRecording && s is! VideoUploading,
          onBack: _back,
          onStart: () => unawaited(_ctrl.record()),
          onCancel: () => unawaited(_ctrl.cancel()),
          onSubmit: () => unawaited(_ctrl.submit()),
          onRetake: _ctrl.retake,
          onTryAgain: () => unawaited(_ctrl.submit()),
        ),
      ),
    );
  }
}
