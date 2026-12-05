import 'dart:async';
import 'dart:io';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/features/verification/video/verification_playback.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../support/frame_harness.dart' show loadAppFonts;

final _english = lookupAppLocalizations(const Locale('en'));

Widget _host(
  Uint8List bytes, {
  bool enabled = true,
  Locale locale = const Locale('en'),
  Size previewSize = const Size(320, 280),
}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: previewSize.width,
        height: previewSize.height,
        child: VerificationPlayback(bytes: bytes, enabled: enabled),
      ),
    ),
  ),
);

Finder _button(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.button == true && widget.properties.label == label,
);

// Filesystem and path_provider work on the real event loop, outside the widget
// test's fake clock. Pump only until the observed condition is true.
Future<void> _until(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump();
    if (condition()) return;
  }
  fail('Playback did not reach the expected state');
}

void main() {
  late Directory cache;
  late _FakeVideoPlayer platform;
  late VideoPlayerPlatform originalVideo;
  late PathProviderPlatform originalPaths;
  late Uint8List bytes;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('dilki_playback_test_');
    originalVideo = VideoPlayerPlatform.instance;
    originalPaths = PathProviderPlatform.instance;
    platform = _FakeVideoPlayer();
    VideoPlayerPlatform.instance = platform;
    PathProviderPlatform.instance = _FakePaths(cache.path);
    bytes = Uint8List.fromList([1, 2, 3, 4]);
  });

  tearDown(() {
    VideoPlayerPlatform.instance = originalVideo;
    PathProviderPlatform.instance = originalPaths;
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  Future<void> remove(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await _until(
      tester,
      () =>
          platform.disposed.length + platform.failedCreations == platform.sources.length &&
          cache.listSync().whereType<Directory>().isEmpty,
    );
  }

  Future<void> ready(WidgetTester tester, {bool enabled = true}) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(_host(bytes, enabled: enabled));
    await _until(tester, () => find.byType(VideoPlayer).evaluate().isNotEmpty);
  }

  testWidgets('opens only the local bytes, shows contained first frame and never auto plays', (tester) async {
    await ready(tester);
    expect(platform.sources.single.sourceType, DataSourceType.file);
    final file = File.fromUri(Uri.parse(platform.sources.single.uri!));
    expect(file.readAsBytesSync(), bytes);
    expect(file.parent.parent.path, cache.path);
    expect(file.parent.path, isNot(cache.path));
    expect(platform.plays, isEmpty);
    expect(platform.seeks.last.$2, Duration.zero);
    expect(find.byType(DilkiSpinner), findsNothing);
    expect(_button(_english.verifyVideoPlay), findsOneWidget);
    expect(find.text('00:00 / 00:15'), findsOneWidget);
    final videoRect = tester.getRect(find.byType(VideoPlayer));
    final frameRect = tester.getRect(find.byType(VerificationPlayback));
    expect(videoRect.width / videoRect.height, closeTo(720 / 1280, 0.001));
    expect(frameRect.contains(videoRect.topLeft), isTrue);
    expect(frameRect.contains(videoRect.bottomRight - const Offset(0.01, 0.01)), isTrue);
    await remove(tester);
  });

  testWidgets('explicit play and pause work, and Play rewinds a completed clip', (tester) async {
    await ready(tester);
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    expect(platform.plays, [0]);
    expect(_button(_english.verifyVideoPause), findsOneWidget);
    await tester.tap(_button(_english.verifyVideoPause));
    await tester.pump();
    expect(_button(_english.verifyVideoPlay), findsOneWidget);
    platform.emit(0, VideoEvent(eventType: VideoEventType.completed));
    await _until(tester, () => find.text('00:15 / 00:15').evaluate().isNotEmpty);
    expect(find.text('00:15 / 00:15'), findsOneWidget);
    platform.seeks.clear();
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    expect(platform.seeks.first, (0, Duration.zero));
    expect(platform.plays, [0, 0]);
    await remove(tester);
  });

  testWidgets('upload disables playback and pauses, re-enabling never auto plays', (tester) async {
    await ready(tester);
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    final pauses = platform.pauses.length;
    await tester.pumpWidget(_host(bytes, enabled: false));
    await tester.pump();
    expect(platform.pauses.length, greaterThan(pauses));
    final button = tester.widget<Semantics>(_button(_english.verifyVideoPlay));
    expect(button.properties.enabled, isFalse);
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    expect(platform.plays, [0]);
    await tester.pumpWidget(_host(bytes));
    await tester.pump();
    expect(platform.plays, [0]);
    await remove(tester);
  });

  testWidgets('background pauses playback and foreground requires another explicit Play', (tester) async {
    await ready(tester);
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(_button(_english.verifyVideoPlay), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(platform.plays, [0]);
    expect(tester.widget<Semantics>(_button(_english.verifyVideoPlay)).properties.enabled, isTrue);
    await remove(tester);
  });

  testWidgets('disposing during native initialization cancels and deletes only its own cache', (tester) async {
    platform.autoInitialize = false;
    final unrelated = File('${cache.path}/unrelated.mp4')..writeAsBytesSync([9]);
    await tester.pumpWidget(_host(bytes));
    expect(find.byType(DilkiSpinner), findsOneWidget);
    expect(find.text(_english.verifyVideoPreparingPlayback), findsOneWidget);
    await _until(tester, () => platform.sources.isNotEmpty);
    final file = File.fromUri(Uri.parse(platform.sources.single.uri!));
    expect(file.existsSync(), isTrue);
    await remove(tester);
    expect(platform.filesPresentAtDisposal, [true]);
    expect(file.parent.existsSync(), isFalse);
    expect(unrelated.readAsBytesSync(), [9]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new bytes cancel unfinished initialization and cannot display the old recording', (tester) async {
    platform.autoInitialize = false;
    await tester.pumpWidget(_host(bytes));
    await _until(tester, () => platform.sources.length == 1);
    final oldFile = File.fromUri(Uri.parse(platform.sources.first.uri!));
    bytes = Uint8List.fromList([5, 6, 7]);
    await tester.pumpWidget(_host(bytes));
    await _until(tester, () => platform.sources.length == 2 && !oldFile.existsSync());
    platform.initialize(1);
    await _until(tester, () => find.byType(VideoPlayer).evaluate().isNotEmpty);
    expect(tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller.playerId, 1);
    final newFile = File.fromUri(Uri.parse(platform.sources.last.uri!));
    expect(newFile.readAsBytesSync(), bytes);
    expect(platform.plays, isEmpty);
    expect(platform.disposed, [0]);
    await remove(tester);
  });

  testWidgets('initialization failure shows the localized error and clears the private copy', (tester) async {
    platform.initializationError = true;
    await tester.pumpWidget(_host(bytes));
    await _until(tester, () => find.text(_english.verifyVideoPlaybackError).evaluate().isNotEmpty);
    await _until(tester, () => cache.listSync().isEmpty);
    expect(find.byType(DilkiSpinner), findsNothing);
    expect(find.byType(VideoPlayer), findsNothing);
    expect(_button(_english.verifyVideoPlay), findsNothing);
    expect(platform.disposed, [0]);
    expect(tester.takeException(), isNull);
    await remove(tester);
  });

  testWidgets('native creation failure cannot hang disposal or retain the private clip', (tester) async {
    platform.creationError = true;
    final unrelated = File('${cache.path}/unrelated.mp4')..writeAsBytesSync([9]);
    await tester.pumpWidget(_host(bytes));
    await _until(tester, () => find.text(_english.verifyVideoPlaybackError).evaluate().isNotEmpty);
    final file = File.fromUri(Uri.parse(platform.sources.single.uri!));
    expect(file.existsSync(), isTrue);
    expect(platform.streams, isEmpty);
    expect(platform.disposed, isEmpty);
    await tester.pump(const Duration(seconds: 2));
    await _until(tester, () => !file.parent.existsSync());
    expect(find.byType(DilkiSpinner), findsNothing);
    expect(find.byType(VideoPlayer), findsNothing);
    expect(unrelated.readAsBytesSync(), [9]);
    expect(tester.takeException(), isNull);
    await remove(tester);
  });

  testWidgets('leaving while native creation is pending bounds private cache cleanup', (tester) async {
    platform.creationGate = Completer<void>();
    await tester.pumpWidget(_host(bytes));
    await _until(tester, () => platform.sources.isNotEmpty);
    final file = File.fromUri(Uri.parse(platform.sources.single.uri!));
    expect(file.existsSync(), isTrue);
    expect(platform.streams, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    await _until(tester, () => !file.parent.existsSync());
    expect(platform.disposed, isEmpty);
    // A late native return must still be released, without rebuilding the clip.
    platform.creationGate!.complete();
    await _until(tester, () => platform.disposed.length == 1);
    expect(find.byType(VideoPlayer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a replay seek finishing after upload cannot start playback', (tester) async {
    await ready(tester);
    platform.emit(0, VideoEvent(eventType: VideoEventType.completed));
    await _until(tester, () => find.text('00:15 / 00:15').evaluate().isNotEmpty);
    platform.seekGate = Completer<void>();
    await tester.tap(_button(_english.verifyVideoPlay));
    await tester.pump();
    await tester.pumpWidget(_host(bytes, enabled: false));
    platform.seekGate!.complete();
    await tester.pump();
    expect(platform.plays, isEmpty);
    await remove(tester);
  });

  testWidgets('native disposal finishes before the owned temporary file is removed', (tester) async {
    await ready(tester);
    final file = File.fromUri(Uri.parse(platform.sources.single.uri!));
    platform.disposeGate = Completer<void>();
    await tester.pumpWidget(const SizedBox.shrink());
    await _until(tester, () => platform.filesPresentAtDisposal.isNotEmpty);
    expect(file.existsSync(), isTrue);
    platform.disposeGate!.complete();
    await _until(tester, () => !file.parent.existsSync());
    expect(platform.disposed, [0]);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('small preview remains usable at maximum text size in ${locale.languageCode}', (tester) async {
      await loadAppFonts();
      tester.platformDispatcher.textScaleFactorTestValue = 3.2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      platform.autoInitialize = false;
      final l = lookupAppLocalizations(locale);
      await tester.pumpWidget(_host(bytes, locale: locale, previewSize: const Size(256, 240)));
      await _until(tester, () => platform.sources.isNotEmpty);
      expect(find.text(l.verifyVideoPreparingPlayback), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pump();
      expect(tester.takeException(), isNull);

      platform.streams[0]!.addError(PlatformException(code: 'invalid_video', message: 'Invalid clip'));
      await _until(tester, () => find.text(l.verifyVideoPlaybackError).evaluate().isNotEmpty);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pump();
      expect(tester.takeException(), isNull);

      bytes = Uint8List.fromList([8, 9, 10]);
      platform.autoInitialize = true;
      await tester.pumpWidget(_host(bytes, locale: locale, previewSize: const Size(256, 240)));
      await _until(tester, () => find.byType(VideoPlayer).evaluate().isNotEmpty);
      final play = _button(l.verifyVideoPlay);
      final clock = find.ancestor(of: find.text('00:00 / 00:15'), matching: find.byType(FittedBox));
      expect(tester.getRect(clock).top, greaterThan(tester.getRect(play).bottom));
      await tester.tap(play);
      await tester.pump();
      expect(platform.plays, [1]);
      expect(tester.takeException(), isNull);
      await remove(tester);
    });
  }
}

class _FakePaths extends PathProviderPlatform {
  _FakePaths(this.path);

  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

class _FakeVideoPlayer extends VideoPlayerPlatform {
  bool autoInitialize = true;
  bool initializationError = false;
  bool creationError = false;
  int failedCreations = 0;
  final sources = <DataSource>[];
  final streams = <int, StreamController<VideoEvent>>{};
  final positions = <int, Duration>{};
  final plays = <int>[];
  final pauses = <int>[];
  final seeks = <(int, Duration)>[];
  final disposed = <int>[];
  final filesPresentAtDisposal = <bool>[];
  Completer<void>? seekGate;
  Completer<void>? disposeGate;
  Completer<void>? creationGate;

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = sources.length;
    sources.add(options.dataSource);
    await creationGate?.future;
    if (creationError) {
      failedCreations++;
      throw PlatformException(code: 'create_failed', message: 'Native player creation failed');
    }
    streams[id] = StreamController<VideoEvent>();
    if (initializationError) {
      streams[id]!.addError(PlatformException(code: 'invalid_video', message: 'Invalid clip'));
    } else if (autoInitialize) {
      initialize(id);
    }
    return id;
  }

  void emit(int id, VideoEvent event) => streams[id]!.add(event);

  void initialize(int id) => emit(
    id,
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 15),
      size: const Size(720, 1280),
    ),
  );

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => streams[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    filesPresentAtDisposal.add(File.fromUri(Uri.parse(sources[playerId].uri!)).existsSync());
    await disposeGate?.future;
    disposed.add(playerId);
    await streams[playerId]!.close();
  }

  @override
  Future<void> play(int playerId) async => plays.add(playerId);

  @override
  Future<void> pause(int playerId) async => pauses.add(playerId);

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    seeks.add((playerId, position));
    await seekGate?.future;
    positions[playerId] = position;
  }

  @override
  Future<Duration> getPosition(int playerId) async => positions[playerId] ?? Duration.zero;

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => Texture(textureId: options.playerId);
}
