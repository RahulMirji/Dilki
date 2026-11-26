import 'dart:typed_data';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// Takes a photo or picks one from the gallery. An interface so tests can fake it.
abstract interface class PhotoPicker {
  /// The photo's encoded bytes, at most [maxDimension] px on its longer side, or null when the
  /// person cancelled. The camera opens on the front lens unless [rearCamera] (a document).
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false});
}

/// [PhotoPicker] on `image_picker` (the system camera and photo picker). The picker scales the
/// photo down to [maxDimension].
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: rearCamera ? CameraDevice.rear : CameraDevice.front,
      maxWidth: maxDimension.toDouble(),
      maxHeight: maxDimension.toDouble(),
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > 5000000) throw const UnexpectedFailure('photo exceeds input size limit');
    return reencodeJpeg(await file.readAsBytes(), maxDimension: maxDimension, maxBytes: 5000000);
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());
