import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// Takes a photo or picks one from the gallery. An interface so tests can fake it.
abstract interface class PhotoPicker {
  /// The photo's encoded bytes, at most [maxDimension] px on its longer side, or null when the
  /// person cancelled.
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension});
}

/// [PhotoPicker] on `image_picker` (the system camera and photo picker; the camera opens on the
/// front lens, for a profile photo). The picker scales the photo down to [maxDimension].
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension}) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: maxDimension.toDouble(),
      maxHeight: maxDimension.toDouble(),
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());
