import 'dart:io';

import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

void main() {
  for (final height in [42.0, 56.0]) {
    testWidgets('Complete KYC text stays visually centered in a $height dp button', (t) async {
      await pumpFrame(
        t,
        Scaffold(
          backgroundColor: const Color(0xFF102A46),
          body: Center(
            child: SizedBox(
              width: 342,
              child: DilkiButton(label: 'Complete KYC', height: height, onPressed: () {}),
            ),
          ),
        ),
        size: const Size(390, 160),
        deviceInsets: false,
      );
      final rect = t.getRect(find.byType(DilkiButton));
      final frame = await captureFrame(t);
      var left = frame.width, right = 0, top = frame.height, bottom = 0;
      for (var y = (rect.top * frameScale).ceil(); y < (rect.bottom * frameScale).floor(); y++) {
        for (var x = ((rect.left + 24) * frameScale).ceil(); x < ((rect.right - 24) * frameScale).floor(); x++) {
          final pixel = frame.getPixel(x, y);
          if (pixel.r > 245 && pixel.g > 245 && pixel.b > 245) {
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
      }
      expect(right, greaterThan(left), reason: 'The rendered white label must be visible.');
      final inkCenter = Offset((left + right + 1) / (2 * frameScale), (top + bottom + 1) / (2 * frameScale));
      final preview = Platform.environment['BUTTON_ALIGNMENT_PREVIEW'];
      if (preview != null && height == 42) {
        await t.runAsync(() async => File(preview).writeAsBytes(image.encodePng(frame)));
      }
      expect((inkCenter.dx - rect.center.dx).abs(), lessThanOrEqualTo(1), reason: 'Horizontal centering');
      expect((inkCenter.dy - rect.center.dy).abs(), lessThanOrEqualTo(2), reason: 'Optical vertical centering');
    });
  }
}
