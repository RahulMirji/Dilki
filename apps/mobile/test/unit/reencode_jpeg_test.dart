import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/shared/widgets/media/crop_view.dart';

/// A [width] x [height] PNG with a transparent left half, like a screenshot with alpha.
Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(width / 2, 0, width / 2, height.toDouble()),
    Paint()..color = const Color(0xFF2050A0),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  testWidgets('a PNG becomes a JPEG no larger than the limit, scaled to the longer side', (t) async {
    await t.runAsync(() async {
      final png = await _png(600, 1200);
      expect(png.sublist(0, 4), [0x89, 0x50, 0x4e, 0x47]);
      final jpeg = await reencodeJpeg(png, maxDimension: 300, maxBytes: 200 * 1024);
      expect(jpeg.sublist(0, 3), [0xff, 0xd8, 0xff], reason: 'the bytes are JPEG, as the upload says');
      expect(jpeg.length, lessThanOrEqualTo(200 * 1024));
      final codec = await ui.instantiateImageCodec(jpeg);
      final frame = (await codec.getNextFrame()).image;
      expect([frame.width, frame.height], [150, 300]);
      // The transparent half is white, not black.
      final rgba = (await frame.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final left = rgba.getUint32((150 * 150 + 20) * 4);
      expect((left >> 24) & 0xff, greaterThan(240));
      frame.dispose();
      codec.dispose();
    });
  });

  testWidgets('bytes that are not a picture throw', (t) async {
    await t.runAsync(() async {
      await expectLater(
        reencodeJpeg(Uint8List.fromList([1, 2, 3]), maxDimension: 300, maxBytes: 1024),
        throwsA(anything),
      );
    });
  });
}
