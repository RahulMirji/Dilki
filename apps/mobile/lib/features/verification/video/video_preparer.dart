import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Produces the private, metadata-free upload MP4 after the user submits a reviewed take.
abstract interface class VerificationVideoPreparer {
  Future<Uint8List> prepare(Uint8List recording);
  Future<void> cancel();
}

class NativeVerificationVideoPreparer implements VerificationVideoPreparer {
  static const _channel = MethodChannel('in.dilki.mobile/verification_video');
  static const maxBytes = 2000000;
  int _generation = 0;
  String? _activeOutput;
  bool _busy = false;

  @override
  Future<Uint8List> prepare(Uint8List recording) async {
    if (_busy) throw const UnexpectedFailure('Video preparation is busy');
    _busy = true;
    final generation = ++_generation;
    Directory? directory;
    String? output;
    try {
      if (recording.length < 12 || recording.length > 15000000) {
        throw const ContractFailure('Recorded video size is invalid');
      }
      final root = await getTemporaryDirectory();
      if (generation != _generation) throw const CancelledFailure();
      directory = await root.createTemp('verification_prepare_');
      if (generation != _generation) throw const CancelledFailure();
      final input = File('${directory.path}/source.mp4');
      await input.writeAsBytes(recording, flush: true);
      if (generation != _generation) throw const CancelledFailure();
      output = '${directory.path}/prepared.mp4';
      _activeOutput = output;
      final result = await _channel
          .invokeMapMethod<String, dynamic>('prepare', {'inputPath': input.path, 'outputPath': output})
          .timeout(const Duration(seconds: 95));
      if (generation != _generation) throw const CancelledFailure();
      if (result?['path'] != output) throw const ContractFailure('Prepared video path does not match');
      final file = File(output);
      final size = await file.length();
      if (size < 12 || size > maxBytes || result?['size'] != size) {
        throw const ContractFailure('Prepared video size is invalid');
      }
      final bytes = await file.readAsBytes();
      if (generation != _generation) throw const CancelledFailure();
      if (bytes.length != size || String.fromCharCodes(bytes.sublist(4, 8)) != 'ftyp') {
        throw const ContractFailure('Prepared video is not MP4');
      }
      return bytes;
    } finally {
      if (output != null) await _cancelNative(output);
      if (_activeOutput == output) _activeOutput = null;
      try {
        if (directory != null && await directory.exists()) await directory.delete(recursive: true);
      } finally {
        _busy = false;
      }
    }
  }

  Future<void> _cancelNative(String output) async {
    try {
      await _channel.invokeMethod<Object?>('cancel', {'outputPath': output}).timeout(const Duration(seconds: 3));
    } on Object {
      // Native work also has its own deadline and deletes partial output on failure.
    }
  }

  @override
  Future<void> cancel() async {
    ++_generation;
    final output = _activeOutput;
    if (output != null) await _cancelNative(output);
  }
}

final verificationVideoPreparerProvider = Provider.autoDispose<VerificationVideoPreparer>((ref) {
  final preparer = NativeVerificationVideoPreparer();
  ref.onDispose(preparer.cancel);
  return preparer;
});
