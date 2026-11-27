import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_preparer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('plugins.flutter.io/camera');
const _front = [
  {'name': 'front', 'lensFacing': 'front', 'sensorOrientation': 90},
];

class _Preparer implements VerificationVideoPreparer {
  _Preparer(this.check);
  final Future<Uint8List> Function(String) check;
  @override
  Future<Uint8List> prepare(String inputPath) => check(inputPath);
  @override
  Future<void> cancel() async {}
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  Future<void> initialized(int id) async {
    await messenger.handlePlatformMessage(
      'flutter.io/cameraPlugin/camera$id',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('initialized', {
          'previewWidth': 1280.0,
          'previewHeight': 720.0,
          'exposureMode': 'auto',
          'exposurePointSupported': true,
          'focusMode': 'auto',
          'focusPointSupported': true,
        }),
      ),
      (_) {},
    );
  }

  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('stopping releases the native camera before preparation and removes the raw recording', () async {
    final directory = await Directory.systemTemp.createTemp('dilki_camera_release_');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}/raw.mp4');
    await source.writeAsBytes([1, 2, 3]);
    var disposed = false;
    var creations = 0;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'availableCameras':
          return _front;
        case 'create':
          return {'cameraId': ++creations};
        case 'initialize':
          await initialized((call.arguments as Map)['cameraId'] as int);
        case 'stopVideoRecording':
          return source.path;
        case 'dispose':
          disposed = true;
      }
      return null;
    });
    final camera = PluginVideoCamera(
      preparer: _Preparer((path) async {
        expect(disposed, isTrue, reason: 'Camera and compression must not compete for native GL resources.');
        expect(path, source.path);
        expect(await source.exists(), isTrue);
        return Uint8List.fromList([4, 5, 6]);
      }),
    );
    addTearDown(camera.close);
    await camera.open();
    await camera.startRecording();
    expect(await camera.stopRecording(), [4, 5, 6]);
    expect(await source.exists(), isFalse);
    await camera.open();
    expect(creations, 2);
  });

  test('closing pending discovery prevents it from replacing a successful retry', () async {
    final discovery = Completer<List<Map<String, Object>>>();
    final discovering = Completer<void>();
    var discoveries = 0;
    var creations = 0;
    final recordings = <int>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'availableCameras':
          if (++discoveries == 1) {
            discovering.complete();
            return discovery.future;
          }
          return _front;
        case 'create':
          return {'cameraId': ++creations};
        case 'initialize':
          await initialized((call.arguments as Map)['cameraId'] as int);
        case 'startVideoRecording':
          recordings.add((call.arguments as Map)['cameraId'] as int);
      }
      return null;
    });
    final camera = PluginVideoCamera();
    addTearDown(camera.close);
    final oldOpen = camera.open();
    await discovering.future;
    await camera.close();
    await camera.open();
    discovery.complete(_front);
    await oldOpen;
    await camera.startRecording();
    expect(creations, 1, reason: 'The cancelled discovery must never create another native camera.');
    expect(recordings, [1], reason: 'Recording still uses the successful retry.');
  });

  test('late initialization and disposal cannot close or replace the retry camera', () async {
    final initializeOld = Completer<void>();
    final initializing = Completer<void>();
    var creations = 0;
    final disposals = <int>[];
    final recordings = <int>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'availableCameras':
          return _front;
        case 'create':
          return {'cameraId': ++creations};
        case 'initialize':
          final id = (call.arguments as Map)['cameraId'] as int;
          if (id == 1) {
            initializing.complete();
            await initializeOld.future;
          }
          await initialized(id);
        case 'dispose':
          disposals.add((call.arguments as Map)['cameraId'] as int);
        case 'startVideoRecording':
          recordings.add((call.arguments as Map)['cameraId'] as int);
      }
      return null;
    });
    final camera = PluginVideoCamera();
    addTearDown(camera.close);
    final oldOpen = camera.open();
    await initializing.future;
    final oldClose = camera.close();
    await camera.open();
    initializeOld.complete();
    await Future.wait([oldOpen, oldClose]);
    await camera.startRecording();
    expect(disposals, [1], reason: 'Late cleanup must release only the old camera.');
    expect(recordings, [2], reason: 'The retry remains open after stale initialization finishes.');
  });
}
