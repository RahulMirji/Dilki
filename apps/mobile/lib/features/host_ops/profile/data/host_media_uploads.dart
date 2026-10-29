import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';

/// Picks, records and uploads the cover photo and the intro audio of 26. The device side is not
/// built yet, so the default implementation answers [MediaUnavailableFailure]. Tests fake it.
abstract interface class HostMediaUploads {
  /// Picks and crops a cover photo, then uploads it. [onProgress] gets 0 to 100.
  /// Returns the new cover URL. Returns null when the user cancels the picker.
  Future<String?> pickCover({required void Function(int percent) onProgress});

  /// Starts a recording of the intro audio.
  Future<void> startRecording();

  /// Stops the recording and returns its length in seconds.
  Future<int> stopRecording();

  /// Uploads the last recording. Returns the new intro audio URL.
  Future<String> uploadIntro({required void Function(int percent) onProgress});
}

/// Stand-in until the device media is built. Every call fails with [UnexpectedFailure], which the
/// controller already treats as "did not go through" (AppFailure is sealed, so it is not extended here).
class UnavailableHostMediaUploads implements HostMediaUploads {
  const UnavailableHostMediaUploads();

  static const _unavailable = UnexpectedFailure('host media is not available on this build');

  @override
  Future<String?> pickCover({required void Function(int percent) onProgress}) async => throw _unavailable;

  @override
  Future<void> startRecording() async => throw _unavailable;

  @override
  Future<int> stopRecording() async => throw _unavailable;

  @override
  Future<String> uploadIntro({required void Function(int percent) onProgress}) async => throw _unavailable;
}

final hostMediaUploadsProvider = Provider<HostMediaUploads>((ref) => const UnavailableHostMediaUploads());
