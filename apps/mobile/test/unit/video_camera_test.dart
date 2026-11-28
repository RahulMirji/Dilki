import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('plugins.flutter.io/camera');
const _front = [
  {'name': 'front', 'lensFacing': 'front', 'sensorOrientation': 90},
];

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

  for (final invalid in [false, true]) {
    test(
      'capture ${invalid ? 'rejects incomplete tracks' : 'checks track timing'} before returning review bytes',
      () async {
        final directory = await Directory.systemTemp.createTemp('dilki_capture_validation_');
        addTearDown(() => directory.delete(recursive: true));
        final source = File('${directory.path}/raw.mp4');
        await source.writeAsBytes([1, 2, 3]);
        var disposed = false;
        var validated = false;
        messenger.setMockMethodCallHandler(_channel, (call) async {
          switch (call.method) {
            case 'availableCameras':
              return _front;
            case 'create':
              return {'cameraId': 1};
            case 'initialize':
              await initialized(1);
            case 'stopVideoRecording':
              return source.path;
            case 'dispose':
              disposed = true;
          }
          return null;
        });
        final camera = PluginVideoCamera(
          validateRecording: (path) async {
            expect(disposed, isTrue);
            expect(path, source.path);
            expect(await source.exists(), isTrue);
            validated = true;
            if (invalid) throw PlatformException(code: 'VIDEO_INVALID');
          },
        );
        addTearDown(camera.close);
        await camera.open();
        await camera.startRecording();
        if (invalid) {
          await expectLater(camera.stopRecording(), throwsA(isA<PlatformException>()));
        } else {
          expect(await camera.stopRecording(), [1, 2, 3]);
        }
        expect(validated, isTrue);
        expect(await source.exists(), isFalse);
      },
    );
  }

  test('stopping releases the native camera and returns the raw recording without encoding', () async {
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
    final camera = PluginVideoCamera();
    addTearDown(camera.close);
    await camera.open();
    await camera.startRecording();
    expect(await camera.stopRecording(), [1, 2, 3]);
    expect(disposed, isTrue, reason: 'Camera and playback must not compete for native GL resources.');
    expect(await source.exists(), isFalse);
    await camera.open();
    expect(creations, 2);
  });

  testWidgets('a mounted preview detaches before camera disposal without an error widget', (t) async {
    final directory = await t.runAsync(() => Directory.systemTemp.createTemp('dilki_camera_preview_'));
    final source = File('${directory!.path}/raw.mp4');
    await t.runAsync(() => source.writeAsBytes([1, 2, 3]));
    messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'availableCameras':
          return _front;
        case 'create':
          return {'cameraId': 1};
        case 'initialize':
          await initialized(1);
        case 'stopVideoRecording':
          return source.path;
      }
      return null;
    });
    final camera = PluginVideoCamera();
    await t.runAsync(camera.open);
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox(width: 120, height: 200, child: camera.buildPreview())),
      ),
    );
    await t.runAsync(camera.startRecording);
    await t.runAsync(camera.stopRecording);
    await t.pump();
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.byType(Texture), findsNothing);
    expect(t.takeException(), isNull);
    await t.runAsync(camera.close);
    await t.pumpWidget(const SizedBox.shrink());
    await t.runAsync(() => directory.delete(recursive: true));
  });

  test('reopening waits for the finished recording camera to release its native session', () async {
    final directory = await Directory.systemTemp.createTemp('dilki_camera_teardown_');
    final source = File('${directory.path}/raw.mp4');
    await source.writeAsBytes([1, 2, 3]);
    final releasing = Completer<void>();
    final released = Completer<void>();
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
          if (!releasing.isCompleted) {
            releasing.complete();
            await released.future;
          }
      }
      return null;
    });
    final camera = PluginVideoCamera();
    addTearDown(() async {
      if (!released.isCompleted) released.complete();
      await camera.close();
      await directory.delete(recursive: true);
    });
    await camera.open();
    await camera.startRecording();
    final stopped = camera.stopRecording();
    await releasing.future;
    final reopened = camera.open();
    await pumpEventQueue();
    try {
      expect(creations, 1, reason: 'A second camera must not initialize during native teardown.');
    } finally {
      released.complete();
      await Future.wait([stopped, reopened]);
    }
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
