import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/verification/video/video_preparer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

const _channel = MethodChannel('in.dilki.mobile/verification_video');
const _mp4 = [0, 0, 0, 20, 102, 116, 121, 112, 105, 115, 111, 109];

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory cache;
  late PathProviderPlatform previous;
  setUp(() {
    cache = Directory.systemTemp.createTempSync('dilki_preparer_test_');
    previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Paths(cache.path);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    PathProviderPlatform.instance = previous;
    cache.deleteSync(recursive: true);
  });

  test('reads only the prepared output and removes private temporary copies', () async {
    final recording = Uint8List.fromList(_mp4);
    final cancelled = <String>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      final args = call.arguments as Map;
      if (call.method == 'cancel') {
        cancelled.add(args['outputPath'] as String);
        return false;
      }
      final source = File(args['inputPath'] as String);
      expect(source.readAsBytesSync(), recording);
      expect(source.parent.parent.path, cache.path);
      final output = File(args['outputPath'] as String)..writeAsBytesSync(_mp4);
      expect(output.parent.parent.path, cache.path);
      return {'path': output.path, 'size': _mp4.length};
    });
    expect(await NativeVerificationVideoPreparer().prepare(recording), _mp4);
    expect(cancelled, hasLength(1));
    expect(cache.listSync().whereType<Directory>(), isEmpty);
    expect(cache.listSync(), isEmpty, reason: 'Both raw and prepared temporary copies are removed.');
  });

  test('rejects output larger than 2MB, cleans files, and allows another take', () async {
    var large = true;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'cancel') return false;
      final args = call.arguments as Map;
      final bytes = large ? List<int>.filled(NativeVerificationVideoPreparer.maxBytes + 1, 0) : _mp4;
      final output = File(args['outputPath'] as String)..writeAsBytesSync(bytes);
      return {'path': output.path, 'size': bytes.length};
    });
    final preparer = NativeVerificationVideoPreparer();
    await expectLater(preparer.prepare(Uint8List.fromList(_mp4)), throwsA(isA<ContractFailure>()));
    expect(cache.listSync(), isEmpty);
    large = false;
    expect(await preparer.prepare(Uint8List.fromList(_mp4)), _mp4);
  });

  test('cancellation invalidates late native completion without returning stale bytes', () async {
    final native = Completer<Map<String, Object>>();
    final started = Completer<String>();
    final cancellations = <String>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      final args = call.arguments as Map;
      if (call.method == 'cancel') {
        cancellations.add(args['outputPath'] as String);
        return true;
      }
      started.complete(args['outputPath'] as String);
      return native.future;
    });
    final preparer = NativeVerificationVideoPreparer();
    final preparation = preparer.prepare(Uint8List.fromList(_mp4));
    final failed = expectLater(preparation, throwsA(isA<CancelledFailure>()));
    final output = await started.future;
    await expectLater(preparer.prepare(Uint8List.fromList(_mp4)), throwsA(isA<UnexpectedFailure>()));
    await preparer.cancel();
    native.complete({'path': output, 'size': 12});
    await failed;
    expect(cancellations, everyElement(output));
    expect(cache.listSync(), isEmpty);
  });

  test('does not read a path returned by native code outside its output location', () async {
    messenger.setMockMethodCallHandler(
      _channel,
      (call) async => call.method == 'cancel' ? false : {'path': '${cache.path}/other.mp4', 'size': 12},
    );
    await expectLater(
      NativeVerificationVideoPreparer().prepare(Uint8List.fromList(_mp4)),
      throwsA(isA<ContractFailure>()),
    );
    expect(cache.listSync(), isEmpty);
  });
}
