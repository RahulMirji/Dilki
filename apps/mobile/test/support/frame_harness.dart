import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/layout/app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Test harness for pixel parity against the design frames.
///
/// A frame is rendered at 390 x 844 logical px and device pixel ratio 3 (1170 x 2532), with
/// the frames' iPhone insets (47 top, 34 bottom), and compared with the PNG that
/// `tool/design/render_frames.mjs` renders from the frame's SVG (build/parity/expected).
/// Fixture data used to fill the screens lives only in the tests.

const frameSize = Size(390, 844);
const frameScale = 3.0;

/// `PARITY_SIZE=448x997` renders every full frame at that phone size instead of 390 x 844 and
/// only writes `build/parity/wide/<frame>.png` (no comparison): the check that layouts follow
/// the screen's width and height instead of the frame's fixed coordinates.
final Size? wideSize = () {
  final v = Platform.environment['PARITY_SIZE'];
  if (v == null || v.isEmpty) return null;
  final p = v.split('x').map(double.parse).toList();
  return Size(p[0], p[1]);
}();
final _frameKey = GlobalKey(debugLabel: 'frame');
final _contextKey = GlobalKey(debugLabel: 'frame-context');

bool _fontsLoaded = false;

Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }

  await load('PlusJakartaSans', [
    'PlusJakartaSans-Regular.ttf',
    'PlusJakartaSans-Medium.ttf',
    'PlusJakartaSans-SemiBold.ttf',
    'PlusJakartaSans-Bold.ttf',
  ]);
  for (final script in ['Devanagari', 'Kannada', 'Tamil', 'Telugu']) {
    await load('NotoSans$script', [
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'NotoSans$script-$weight.ttf',
    ]);
  }
  _fontsLoaded = true;
}

/// Pumps [child] as a full frame. [keyboard] is the keyboard height in logical px.
///
/// [size] is the canvas in logical px: the phone frame by default, or the size of a
/// component sheet (00C). [deviceInsets] gives the child the frames' iPhone insets (47 top,
/// 34 bottom); component sheets have none.
///
/// Frames default to "reduce motion", the way the frames are drawn: one still
/// moment of each animation (spinner, caret, transitions). Motion tests can opt out.
Future<void> pumpFrame(
  WidgetTester tester,
  Widget child, {
  double keyboard = 0,
  Locale locale = const Locale('en'),
  List<Override> overrides = const [],
  Size size = frameSize,
  bool deviceInsets = true,
  bool reduceMotion = true,
}) async {
  await loadAppFonts();
  EditableText.debugDeterministicCursor = true;
  addTearDown(() => EditableText.debugDeterministicCursor = false);
  tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduceMotion);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  if (wideSize != null && size == frameSize) size = wideSize!;
  final insets = deviceInsets
      ? const FakeViewPadding(top: 47 * frameScale, bottom: 34 * frameScale)
      : FakeViewPadding.zero;
  tester.view
    ..physicalSize = Size(size.width * frameScale, size.height * frameScale)
    ..devicePixelRatio = frameScale
    ..padding = insets
    ..viewPadding = insets
    ..viewInsets = FakeViewPadding(bottom: keyboard * frameScale);
  addTearDown(tester.view.reset);

  final responsive = deviceInsets && Platform.environment['DILKI_RESPONSIVE_TEST'] == '1';
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      retry: (count, error) => null,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: responsive
            ? (context, navigator) => RepaintBoundary(
                key: _frameKey,
                child: AppViewport(child: navigator!),
              )
            : null,
        home: responsive
            ? KeyedSubtree(key: _contextKey, child: child)
            : RepaintBoundary(
                key: _frameKey,
                child: KeyedSubtree(key: _contextKey, child: child),
              ),
      ),
    ),
  );
  await settleAssets(tester);
}

/// Lets asset images and flag pictures load (real IO), then pumps.
Future<void> settleAssets(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element);
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pump();
  }
}

/// The context inside the frame (for opening sheets in a test).
BuildContext frameContext() => _contextKey.currentContext!;

Future<img.Image> captureFrame(WidgetTester tester) async {
  final boundary = _frameKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: frameScale)))!;
  final data = (await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
  final out = img.Image.fromBytes(
    width: image.width,
    height: image.height,
    bytes: data.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  image.dispose();
  return out;
}

/// Regions the comparison ignores, in logical px: the iPhone status bar glyphs and home
/// indicator the frames draw (the OS draws its own), plus [extra] (for example the drawn
/// keyboard of Keyboard-Open frames).
List<Rect> frameMasks({List<Rect> extra = const [], bool deviceChrome = true}) => [
  if (deviceChrome) ...[
    const Rect.fromLTWH(30, 12, 60, 26), // 9:41
    const Rect.fromLTWH(284, 10, 82, 26), // signal, wifi, battery
    const Rect.fromLTWH(120, 820, 150, 16), // home indicator
  ],
  ...extra,
];

const keyboardMask = Rect.fromLTWH(0, 553, 390, 291);

class FrameDiff {
  FrameDiff({
    required this.frame,
    required this.compared,
    required this.differing,
    required this.meanDelta,
    required this.p99Delta,
  });

  final String frame;
  final int compared;

  /// Pixels whose largest channel difference exceeds the tolerance.
  final int differing;
  final double meanDelta;
  final int p99Delta;

  double get ratio => compared == 0 ? 0 : differing / compared;

  Map<String, Object> toJson() => {
    'frame': frame,
    'differing_pct': double.parse((ratio * 100).toStringAsFixed(3)),
    'mean_delta': double.parse(meanDelta.toStringAsFixed(3)),
    'p99_delta': p99Delta,
    'compared': compared,
  };

  @override
  String toString() =>
      '$frame: ${(ratio * 100).toStringAsFixed(2)}% differ, mean ${meanDelta.toStringAsFixed(2)}, p99 $p99Delta';
}

/// Per-pixel tolerance: differences up to this (out of 255, largest channel) are rendering
/// noise (anti-aliasing, blur kernels, glyph rasterization).
const parityTolerance = 24;

File _out(String dir, String name) => File('build/parity/$dir/$name.png')..parent.createSync(recursive: true);

/// Compares the rendered frame with the reference PNG, writes actual / diff PNGs and a report
/// line, and returns the result (null when the reference PNG is not there).
///
/// [deviceChrome]: false for canvases without the phone's status bar and home indicator
/// (the 00C component sheets).
/// Missing-reference captures remain enabled by default. CI sets
/// `PARITY_CAPTURE_MISSING=0` to avoid raster/PNG work for a comparison that will skip.
/// Explicit responsive exports still capture, and required references still fail below.
Future<FrameDiff?> compareWithDesign(
  WidgetTester tester,
  String frame, {
  List<Rect> masks = const [],
  bool deviceChrome = true,
  bool? captureMissingReference,
}) async {
  final expectedFile = File('build/parity/expected/$frame.png');
  final captureMissing = captureMissingReference ?? (Platform.environment['PARITY_CAPTURE_MISSING'] != '0');
  if (wideSize == null && !captureMissing && !expectedFile.existsSync()) return null;
  final actual = await captureFrame(tester);
  if (wideSize != null) {
    _out('wide', frame).writeAsBytesSync(img.encodePng(actual));
    return null;
  }
  _out('actual', frame).writeAsBytesSync(img.encodePng(actual));
  if (!expectedFile.existsSync()) return null;
  final expected = img.decodePng(expectedFile.readAsBytesSync())!.convert(numChannels: 4);
  expect([actual.width, actual.height], [expected.width, expected.height], reason: 'size of $frame');

  final a = actual.getBytes(order: img.ChannelOrder.rgba);
  final e = expected.getBytes(order: img.ChannelOrder.rgba);
  final w = actual.width;
  final h = actual.height;
  final masked = Uint8List(w * h);
  for (final r in frameMasks(extra: masks, deviceChrome: deviceChrome)) {
    final x0 = (r.left * frameScale).floor().clamp(0, w);
    final x1 = (r.right * frameScale).ceil().clamp(0, w);
    final y0 = (r.top * frameScale).floor().clamp(0, h);
    final y1 = (r.bottom * frameScale).ceil().clamp(0, h);
    for (var y = y0; y < y1; y++) {
      masked.fillRange(y * w + x0, y * w + x1, 1);
    }
  }

  final diff = img.Image(width: w, height: h, numChannels: 4);
  final histogram = List<int>.filled(256, 0);
  var compared = 0;
  var differing = 0;
  var sum = 0;
  for (var i = 0; i < w * h; i++) {
    final o = i * 4;
    final x = i % w;
    final y = i ~/ w;
    final er = e[o], eg = e[o + 1], eb = e[o + 2];
    final gray = ((er + eg + eb) / 3 * 0.35 + 255 * 0.65).round();
    if (masked[i] == 1) {
      diff.setPixelRgba(x, y, 200, 200, 255, 255);
      continue;
    }
    final d = math.max((a[o] - er).abs(), math.max((a[o + 1] - eg).abs(), (a[o + 2] - eb).abs()));
    compared++;
    sum += d;
    histogram[d]++;
    if (d > parityTolerance) {
      differing++;
      diff.setPixelRgba(x, y, 230, 30, 30, 255);
    } else {
      diff.setPixelRgba(x, y, gray, gray, gray, 255);
    }
  }
  var acc = 0;
  var p99 = 0;
  for (var v = 0; v < 256; v++) {
    acc += histogram[v];
    if (acc >= compared * 0.99) {
      p99 = v;
      break;
    }
  }
  _out('diff', frame).writeAsBytesSync(img.encodePng(diff));
  final result = FrameDiff(
    frame: frame,
    compared: compared,
    differing: differing,
    meanDelta: sum / compared,
    p99Delta: p99,
  );
  final report = File('build/parity/report.jsonl')..parent.createSync(recursive: true);
  report.writeAsStringSync('${jsonEncode(result.toJson())}\n', mode: FileMode.append);
  return result;
}

/// Largest share of compared pixels (in %) that may differ by more than [parityTolerance].
/// Frozen at Checkpoint A from the 30 pilot frames of 01, 01.1, 02 and 03 (worst 0.49%,
/// mean 0.25%); see test/parity/README.md. A frame that needs more is a listed exception.
const parityMaxDifferingPct = 1.0;

/// Fails when more than [maxDifferingPct] % of the compared pixels differ (see
/// test/parity/README.md). `PARITY_ENFORCE=0` records without failing (calibration). A frame
/// without a reference PNG is skipped, or fails with `PARITY_REQUIRED=1`, so a run that compared
/// nothing cannot pass.
Future<void> expectParity(
  WidgetTester tester,
  String frame, {
  List<Rect> masks = const [],
  double maxDifferingPct = parityMaxDifferingPct,
  bool deviceChrome = true,
}) async {
  final result = await compareWithDesign(tester, frame, masks: masks, deviceChrome: deviceChrome);
  if (wideSize != null) return;
  if (result == null) {
    if (Platform.environment['PARITY_REQUIRED'] == '1') {
      fail('no reference PNG for $frame (PARITY_REQUIRED=1): run tool/design/render_frames.mjs first');
    }
    markTestSkipped('no reference PNG for $frame (run tool/design/render_frames.mjs)');
    return;
  }
  // ignore: avoid_print
  print('PARITY $result');
  if (Platform.environment['PARITY_ENFORCE'] == '0') return;
  expect(result.ratio * 100, lessThanOrEqualTo(maxDifferingPct), reason: '$result (see build/parity/diff/$frame.png)');
}
