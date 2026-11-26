import 'package:camera/camera.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart' show FacePresence;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The front camera of 08 with video recording. `LiveCamera` only takes stills, so this
/// wrapper adds recording next to it, with the same shape (open, preview, close, faces).
abstract interface class VideoCamera {
  Future<void> open();
  Widget buildPreview();
  Future<void> startRecording();

  /// Stops and returns the clip (MP4 on both platforms).
  Future<List<int>> stopRecording();

  /// Stops without keeping the clip (Cancel, Face-Lost).
  Future<void> discardRecording();
  Future<void> close();

  /// Face detection is not built yet (ML Kit, UI plan §8.3): always empty for now.
  Stream<FacePresence> get faces;
}

abstract final class VideoMediaType {
  static const mp4 = 'video/mp4';
}

class PluginVideoCamera implements VideoCamera {
  CameraController? _controller;

  @override
  Future<void> open() async {
    await close();
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw CameraException('NoCamera', 'This device has no camera.');
    final front = cameras.where((c) => c.lensDirection == CameraLensDirection.front);
    if (front.isEmpty) throw CameraException('NoFrontCamera', 'Verification needs a front camera.');
    final controller = CameraController(
      front.first,
      ResolutionPreset.high,
      enableAudio: true,
      fps: 30,
      videoBitrate: 2000000,
      audioBitrate: 128000,
    );
    _controller = controller;
    await controller.initialize();
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return const SizedBox.shrink();
    final size = controller.value.previewSize;
    if (size == null) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: size.height, height: size.width, child: CameraPreview(controller)),
    );
  }

  CameraController _open() => _controller ?? (throw CameraException('NotOpen', 'The camera is not open.'));

  @override
  Future<void> startRecording() => _open().startVideoRecording();

  @override
  Future<List<int>> stopRecording() async {
    final file = await _open().stopVideoRecording();
    return file.readAsBytes();
  }

  @override
  Future<void> discardRecording() async {
    final controller = _controller;
    if (controller != null && controller.value.isRecordingVideo) await controller.stopVideoRecording();
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }

  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

final videoCameraProvider = Provider.autoDispose<VideoCamera>((ref) {
  final camera = PluginVideoCamera();
  ref.onDispose(camera.close);
  return camera;
});
