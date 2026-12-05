import 'dart:io';

import 'package:camera/camera.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart' show FacePresence;
import 'package:flutter/services.dart';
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
  PluginVideoCamera({Future<void> Function(String)? validateRecording})
    : _validateRecording = validateRecording ?? _validateAndroidRecording;

  final Future<void> Function(String) _validateRecording;

  static Future<void> _validateAndroidRecording(String path) async {
    if (!Platform.isAndroid) return;
    // Read track/sample timing only. Encoding still starts exclusively on Submit.
    await const MethodChannel(
      'in.dilki.mobile/verification_video',
    ).invokeMethod<void>('validate', {'inputPath': path}).timeout(const Duration(seconds: 5));
  }

  CameraController? _controller;
  final _preview = ValueNotifier<CameraController?>(null);
  int _generation = 0;
  int _takeGeneration = 0;
  Future<void>? _recordingDisposal;

  @override
  Future<void> open() async {
    final generation = ++_generation;
    await _recordingDisposal;
    if (generation != _generation) return;
    final previous = _controller;
    _controller = null;
    _preview.value = null;
    await previous?.dispose();
    if (generation != _generation) return;
    final cameras = await availableCameras();
    if (generation != _generation) return;
    if (cameras.isEmpty) throw CameraException('NoCamera', 'This device has no camera.');
    final front = cameras.where((c) => c.lensDirection == CameraLensDirection.front);
    if (front.isEmpty) throw CameraException('NoFrontCamera', 'Verification needs a front camera.');
    final controller = CameraController(
      front.first,
      ResolutionPreset.high,
      enableAudio: true,
      // Reduce capture/encoder pressure while retaining HD verification footage.
      fps: Platform.isAndroid ? 15 : 30,
      videoBitrate: 900000,
      audioBitrate: 64000,
    );
    _controller = controller;
    try {
      await controller.initialize();
    } on Object {
      if (identical(_controller, controller)) _controller = null;
      try {
        await controller.dispose();
      } on Object {
        // Preserve the initialization error if native cleanup also fails.
      }
      rethrow;
    }
    if (generation != _generation) {
      await controller.dispose();
    } else {
      _preview.value = controller;
    }
  }

  @override
  Widget buildPreview() => ValueListenableBuilder(
    valueListenable: _preview,
    builder: (context, controller, _) {
      if (controller == null || !controller.value.isInitialized) return const SizedBox.shrink();
      final size = controller.value.previewSize;
      if (size == null) return const SizedBox.shrink();
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: size.height, height: size.width, child: CameraPreview(controller)),
      );
    },
  );

  CameraController _open() => _controller ?? (throw CameraException('NotOpen', 'The camera is not open.'));

  @override
  Future<void> startRecording() {
    ++_takeGeneration;
    return _open().startVideoRecording();
  }

  @override
  Future<List<int>> stopRecording() async {
    final generation = _takeGeneration;
    final controller = _open();
    final file = await controller.stopVideoRecording();
    try {
      if (generation != _takeGeneration) throw const CancelledFailure();
      // Release the camera's encoder, preview texture and GL context before
      // starting a second media pipeline for local playback or preparation.
      _preview.value = null;
      if (identical(_controller, controller)) _controller = null;
      final disposal = controller.dispose();
      _recordingDisposal = disposal;
      try {
        await disposal;
      } finally {
        if (identical(_recordingDisposal, disposal)) _recordingDisposal = null;
      }
      if (generation != _takeGeneration) throw const CancelledFailure();
      await _validateRecording(file.path);
      if (generation != _takeGeneration) throw const CancelledFailure();
      // Review uses the original recording; compression runs only after Submit.
      return await File(file.path).readAsBytes();
    } finally {
      final source = File(file.path);
      if (await source.exists()) await source.delete();
    }
  }

  @override
  Future<void> discardRecording() async {
    ++_takeGeneration;
    final controller = _controller;
    if (controller != null && controller.value.isRecordingVideo) {
      final file = await controller.stopVideoRecording();
      final source = File(file.path);
      if (await source.exists()) await source.delete();
    }
  }

  @override
  Future<void> close() async {
    // Invalidate pending discovery or initialization before native disposal awaits.
    ++_generation;
    ++_takeGeneration;
    final controller = _controller;
    _controller = null;
    _preview.value = null;
    await controller?.dispose();
    await _recordingDisposal;
  }

  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

final videoCameraProvider = Provider.autoDispose<VideoCamera>((ref) {
  final camera = PluginVideoCamera();
  ref.onDispose(camera.close);
  return camera;
});
