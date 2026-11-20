import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera_off_dialog.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_controller.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_view.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 06A Live Photo (onboarding step `LIVE_PHOTO`, after 06): an optional selfie. The photo
/// is uploaded with purpose `LIVE_PHOTO` and set with `POST /users/live-photo`; Skip for now
/// calls `POST /users/live-photo/skip`. Both answer with the next session (12 next).
///
/// The step is behind `features.live_photo` of `GET /config` (UD-5): when the config turns it
/// off, the screen skips the step at once.
class LivePhotoScreen extends ConsumerStatefulWidget {
  const LivePhotoScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<LivePhotoScreen> createState() => _LivePhotoScreenState();
}

class _LivePhotoScreenState extends ConsumerState<LivePhotoScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _dialogOpen = false;

  LivePhotoController get _ctrl => ref.read(livePhotoControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_ctrl.paused()),
      onShow: () => unawaited(_ctrl.resumed()),
    );
    final features = ref.read(remoteConfigProvider).value?.features;
    if (features != null && features['live_photo'] != true) unawaited(Future.microtask(_skip));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _leaveWith(SessionInfo? session) {
    if (session != null && mounted) goToSession(context, ref, session);
  }

  Future<void> _skip() async => _leaveWith(await _ctrl.skip());

  Future<void> _save() async => _leaveWith(await _ctrl.save());

  Future<void> _back() async {
    if (!await _ctrl.back() || !mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('06');
    }
  }

  /// Permission-Denied: the dialog stays while the user is in the settings; a camera allowed
  /// there opens on return and closes it. Not now (or the system back) goes to the Intro.
  Future<void> _showCameraOff() async {
    _dialogOpen = true;
    await showDilkiDialog<void>(
      context,
      barrierDismissible: false,
      builder: (dialog) => CameraOffDialog(
        onOpenSettings: () => unawaited(_ctrl.openSettings()),
        onNotNow: () => Navigator.of(dialog).pop(),
      ),
    );
    _dialogOpen = false;
    if (mounted && ref.read(livePhotoControllerProvider).cameraBlocked) _ctrl.closeBlocked();
  }

  /// The example photo of the Intro: `live_photo.example_photo_url` of `GET /config`.
  ImageProvider? _examplePhoto(RemoteConfig? config) {
    final section = config?.raw['live_photo'];
    final url = section is Map ? section['example_photo_url'] : null;
    return url is String && url.isNotEmpty ? NetworkImage(url) : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(livePhotoControllerProvider);
    ref.listen(livePhotoControllerProvider.select((v) => v.cameraBlocked), (previous, blocked) {
      if (blocked) {
        unawaited(_showCameraOff());
      } else if (_dialogOpen) {
        // The camera was allowed in the settings: close the dialog (it is on the root navigator).
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
    final photo = s.photo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_back());
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: LivePhotoView(
            step: s.step,
            introPhoto: _examplePhoto(ref.watch(remoteConfigProvider).value),
            preview: s.cameraReady ? ref.watch(liveCameraProvider).buildPreview() : null,
            photo: photo == null ? null : MemoryImage(photo),
            face: s.face,
            shutterEnabled: s.canCapture,
            progress: s.progress,
            skipping: s.skipping,
            onBack: s.step == LivePhotoStep.uploading ? null : () => unawaited(_back()),
            onTakeLivePhoto: () => unawaited(_ctrl.openCamera()),
            onSkip: () => unawaited(_skip()),
            onShutter: () => unawaited(_ctrl.capture()),
            onUsePhoto: () => unawaited(_save()),
            onRetake: () => unawaited(_ctrl.retake()),
            onTryAgain: () => unawaited(_save()),
          ),
        ),
      ),
    );
  }
}
