import 'dart:async';

import 'package:dilki_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/camera_off_dialog.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/camera/avatar_camera_controller.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the avatar camera over 06. Resolves to the JPEG of the photo taken, or null when the
/// person went back or the camera could not open. It is the only way to give 06 a photo, and the
/// sensor is its only source: there is no gallery.
Future<Uint8List?> pushAvatarCamera(BuildContext context) {
  return Navigator.of(
    context,
  ).push<Uint8List>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const AvatarCameraScreen()));
}

/// The live camera of 06's avatar: 06A's camera step (heading, viewfinder, shutter). The shutter
/// closes the screen with the photo at once, with no review and no confirm button.
class AvatarCameraScreen extends ConsumerStatefulWidget {
  const AvatarCameraScreen({super.key});

  @override
  ConsumerState<AvatarCameraScreen> createState() => _AvatarCameraScreenState();
}

class _AvatarCameraScreenState extends ConsumerState<AvatarCameraScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _dialogOpen = false;
  bool _finished = false;

  AvatarCameraController get _ctrl => ref.read(avatarCameraControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_ctrl.paused()),
      onShow: () => unawaited(_ctrl.resumed()),
    );
    unawaited(Future.microtask(_ctrl.start));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Closes the screen once, with the photo (or without).
  void _finish(Uint8List? photo) {
    if (_finished || !mounted) return;
    _finished = true;
    Navigator.of(context).pop(photo);
  }

  Future<void> _shutter() async {
    final photo = await _ctrl.capture();
    if (photo != null) _finish(photo);
  }

  /// The dialog stays while the person is in the settings; a camera allowed there opens on return
  /// and closes it. Not now closes the screen.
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
    if (mounted && ref.read(avatarCameraControllerProvider).status == AvatarCameraStatus.blocked) _finish(null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(avatarCameraControllerProvider);
    ref.listen(avatarCameraControllerProvider.select((v) => v.status), (previous, status) {
      switch (status) {
        case AvatarCameraStatus.blocked:
          unawaited(_showCameraOff());
        case AvatarCameraStatus.closed:
          _finish(null);
        case AvatarCameraStatus.starting || AvatarCameraStatus.ready:
          // The camera was allowed in the settings: close the dialog (it is on the root navigator).
          if (_dialogOpen) Navigator.of(context, rootNavigator: true).pop();
      }
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: LivePhotoView.camera(
          preview: s.status == AvatarCameraStatus.ready ? ref.watch(liveCameraProvider).buildPreview() : null,
          shutterEnabled: s.canCapture,
          onBack: () => _finish(null),
          onShutter: () => unawaited(_shutter()),
        ),
      ),
    );
  }
}
