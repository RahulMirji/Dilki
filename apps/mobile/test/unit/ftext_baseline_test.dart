import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

import '../support/frame_harness.dart';

/// FText must put each baseline where the design generator does:
/// line top + (lineHeight - size) / 2 + 0.78 * size, with lines exactly lineHeight apart,
/// also when a line is Devanagari.
void main() {
  final styles = <String, FStyle>{
    'display': AppText.display,
    'h1': AppText.h1,
    'h2': AppText.h2,
    'h3': AppText.h3,
    'h4': AppText.h4,
    'bodyLarge': AppText.bodyLarge,
    'body': AppText.body,
    'bodyMedium': AppText.bodyMedium,
    'label': AppText.label,
    'button': AppText.button,
    'notice': AppText.notice,
    'caption': AppText.caption,
    'input': AppText.input,
    'otpDigit': AppText.otpDigit,
  };

  for (final MapEntry(key: name, value: style) in styles.entries) {
    testWidgets('$name: baselines and line height match the frames', (tester) async {
      await loadAppFonts();
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: FText('Aa Bb\nहिन्दी\nCc', key: key, style: style),
            ),
          ),
        ),
      );
      final box = key.currentContext!.findRenderObject()! as RenderBox;
      expect(box.size.height, closeTo(style.lineHeight * 3, 0.01));

      // Same text, style and strut as FText builds, measured line by line.
      final painter = TextPainter(
        text: TextSpan(text: 'Aa Bb\nहिन्दी\nCc', style: style.textStyle()),
        strutStyle: style.strut,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 300);
      final first = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      // LineMetrics.baseline includes the strut's half-leading, so only its spacing is used.
      final lines = painter.computeLineMetrics();
      painter.dispose();
      expect(first, closeTo(style.baselineInLine, 0.01));
      expect(lines, hasLength(3));
      for (var i = 1; i < lines.length; i++) {
        expect(lines[i].baseline - lines[i - 1].baseline, closeTo(style.lineHeight, 0.01), reason: 'line $i');
      }
    });

    // Layout is not enough: SkParagraph paints glyphs at the baseline rounded to a whole
    // logical px, and FStyle.paintShift has to undo that. 'I' sits on the baseline, so its
    // last inked device row is the one just above the baseline (rounded at 3x).
    testWidgets('$name: glyphs are painted on the baseline', (tester) async {
      await loadAppFonts();
      tester.view
        ..physicalSize = const Size(600, 600)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      for (var step = 0; step < 6; step++) {
        final baseline = 100 + step / 6;
        final key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: const Color(0xFFFFFFFF),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 10, top: baseline - style.baselineInLine),
                    child: FText('IIII', style: style.copyWith(color: const Color(0xFF000000))),
                  ),
                ),
              ),
            ),
          ),
        );
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 3)))!;
        final data = (await tester.runAsync(() => image.toByteData()))!;
        var lastInked = -1;
        for (var y = 0; y < image.height; y++) {
          for (var x = 30; x < 120; x++) {
            if (data.getUint8((y * image.width + x) * 4) < 245) {
              lastInked = y;
              break;
            }
          }
        }
        image.dispose();
        expect(
          lastInked,
          (baseline * 3 + 0.5).floor() - 1,
          reason: 'baseline ${(baseline * 3).toStringAsFixed(2)} device px',
        );
      }
    });
  }
}
