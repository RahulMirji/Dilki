import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

String _fixture(String label) {
  final name = 'harness-$label-${DateTime.now().microsecondsSinceEpoch}';
  addTearDown(() {
    for (final directory in ['actual', 'expected', 'diff', 'wide']) {
      final file = File('build/parity/$directory/$name.png');
      if (file.existsSync()) file.deleteSync();
    }
  });
  return name;
}

Future<void> _paint(WidgetTester t, Color color) =>
    pumpFrame(t, Scaffold(backgroundColor: color), size: wideSize ?? const Size(64, 80), deviceInsets: false);

void main() {
  if (wideSize != null) {
    testWidgets('responsive exports still capture with missing-reference captures disabled', (t) async {
      final frame = _fixture('wide');
      await _paint(t, Colors.blue);
      await expectParity(t, frame, deviceChrome: false);
      final output = File('build/parity/wide/$frame.png');
      expect(output.existsSync(), isTrue);
      final rendered = image.decodePng(output.readAsBytesSync())!;
      expect(rendered.width, (wideSize!.width * frameScale).round());
      expect(rendered.height, (wideSize!.height * frameScale).round());
    });
    return;
  }

  testWidgets('missing references can skip capture without a mounted render boundary', (t) async {
    final frame = _fixture('missing');
    // In CI this also verifies the environment setting used by the workflow.
    final useEnvironment = Platform.environment['PARITY_CAPTURE_MISSING'] == '0';
    final result = await compareWithDesign(t, frame, captureMissingReference: useEnvironment ? null : false);
    expect(result, isNull);
    expect(File('build/parity/actual/$frame.png').existsSync(), isFalse);
  });

  testWidgets('manual missing-reference captures remain available', (t) async {
    final frame = _fixture('manual');
    await _paint(t, Colors.green);
    final result = await compareWithDesign(t, frame, captureMissingReference: true);
    expect(result, isNull);
    expect(File('build/parity/actual/$frame.png').existsSync(), isTrue);
  });

  testWidgets('existing references still capture, compare pixels and enforce the frozen threshold', (t) async {
    final frame = _fixture('mismatch');
    await _paint(t, Colors.red);
    final expected = File('build/parity/expected/$frame.png')..parent.createSync(recursive: true);
    expected.writeAsBytesSync(image.encodePng(await captureFrame(t)));
    await _paint(t, Colors.blue);
    final result = await compareWithDesign(t, frame, captureMissingReference: false, deviceChrome: false);
    expect(result, isNotNull);
    expect(result!.ratio, greaterThan(0.9));
    expect(File('build/parity/actual/$frame.png').existsSync(), isTrue);
    if (Platform.environment['PARITY_ENFORCE'] != '0') {
      await expectLater(expectParity(t, frame, deviceChrome: false), throwsA(isA<TestFailure>()));
    }
  });

  if (Platform.environment['PARITY_REQUIRED'] == '1' && Platform.environment['PARITY_CAPTURE_MISSING'] == '0') {
    testWidgets('required missing references still fail when capture is disabled', (t) async {
      final frame = _fixture('required');
      await expectLater(
        expectParity(t, frame),
        throwsA(
          isA<TestFailure>().having((error) => error.message, 'missing reference', contains('PARITY_REQUIRED=1')),
        ),
      );
      expect(File('build/parity/actual/$frame.png').existsSync(), isFalse);
    });
  }
}
