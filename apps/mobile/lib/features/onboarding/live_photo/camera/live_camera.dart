import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a face is inside the circle, from on-device face detection.
enum FacePresence { unknown, found, missing }

/// The front camera of 06A, behind an interface so tests and goldens use a still image.
abstract interface class LiveCamera {
  /// Opens the front camera (or the only camera there is). Throws when none can be opened.
  Future<void> open();

  /// The running preview, covering the box it is given. Only valid after [open].
  Widget buildPreview();

  /// Takes a still photo and returns its JPEG bytes.
  Future<List<int>> capture();

  Future<void> close();

  /// Face detection for the running preview. The plugin camera has no detector yet (ML Kit
  /// face checks are an integration task, UI plan §8.3 and UD-2) and never emits, so the
  /// screen shows the camera without the "Face found" hint and with the shutter enabled.
  /// A detector emits [FacePresence.found] (the Camera frame) or [FacePresence.missing]
  /// (the No-Face frame: shutter disabled until a face is found).
  Stream<FacePresence> get faces;
}

/// [LiveCamera] on the `camera` plugin.
class PluginLiveCamera implements LiveCamera {
  CameraController? _controller;

  @override
  Future<void> open() async {
    await close();
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw CameraException('NoCamera', 'This device has no camera.');
    final front = cameras.where((c) => c.lensDirection == CameraLensDirection.front);
    final controller = CameraController(
      front.isEmpty ? cameras.first : front.first,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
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
    // previewSize is landscape (sensor) oriented; the screen is portrait.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: size.height, height: size.width, child: CameraPreview(controller)),
    );
  }

  @override
  Future<List<int>> capture() async {
    final controller = _controller;
    if (controller == null) throw CameraException('NotOpen', 'The camera is not open.');
    final file = await controller.takePicture();
    return file.readAsBytes();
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

final liveCameraProvider = Provider.autoDispose<LiveCamera>((ref) {
  final camera = PluginLiveCamera();
  ref.onDispose(camera.close);
  return camera;
});
