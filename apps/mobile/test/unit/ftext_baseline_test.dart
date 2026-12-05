import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

/// FText must put each baseline where the design generator does:
/// line top + (lineHeight - size) / 2 + 0.78 * size, with lines exactly lineHeight apart,
/// also when a line is Devanagari. The glyphs are painted on that baseline as the generator
/// writes it, to 0.1 px (FStyle.frameBaselineInLine).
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

  /// Paints [child] (black 'IIII' on white) at 3x and returns its last inked device row. 'I'
  /// sits on the baseline, so that row is the one just above the baseline (rounded at 3x).
  Future<int> lastInkedRow(WidgetTester tester, Widget child) async {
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
              child: Padding(padding: const EdgeInsets.only(left: 10), child: child),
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
    return lastInked;
  }

  Future<void> atThreeX(WidgetTester tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(600, 600)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  test('frameBaselineInLine is baselineInLine to one decimal, as the generator writes it', () {
    expect(AppText.h3.baselineInLine, closeTo(21.16, 1e-9));
    expect(AppText.h3.frameBaselineInLine, 21.2);
    expect(AppText.h4.frameBaselineInLine, 18.0);
    expect(AppText.button.frameBaselineInLine, 15.5);
    expect(AppText.notice.frameBaselineInLine, 13.1);
    for (final MapEntry(key: name, value: style) in styles.entries) {
      expect((style.frameBaselineInLine - style.baselineInLine).abs(), lessThanOrEqualTo(0.05), reason: name);
    }
  });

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
    // logical px, and FStyle.paintShift has to undo that. A text block whose line box starts
    // at a whole pixel (as the frames place blocks) is painted on the generator's baseline,
    // top + baselineInLine to 0.1 px: an h3 title at top 100 on 121.2, not 121.16.
    testWidgets('$name: a text block is painted on the frame baseline', (tester) async {
      await atThreeX(tester);
      for (final top in const [100.0, 101.0, 102.0]) {
        final row = await lastInkedRow(
          tester,
          Padding(
            padding: EdgeInsets.only(top: top),
            child: FText('IIII', style: style.copyWith(color: const Color(0xFF000000))),
          ),
        );
        final baseline = top + style.frameBaselineInLine;
        expect(
          row,
          (baseline * 3 + 0.5).floor() - 1,
          reason: 'top $top, baseline ${(baseline * 3).toStringAsFixed(2)} device px',
        );
      }
    });

    // Labels at an explicit baseline (t1() in the generator) go through BaselineBox.
    testWidgets('$name: BaselineBox paints the glyphs on its baseline', (tester) async {
      await atThreeX(tester);
      for (var step = 0; step < 6; step++) {
        final baseline = 100 + step / 6;
        final row = await lastInkedRow(
          tester,
          BaselineBox(
            baseline: baseline,
            style: style,
            child: FText('IIII', style: style.copyWith(color: const Color(0xFF000000))),
          ),
        );
        expect(
          row,
          (baseline * 3 + 0.5).floor() - 1,
          reason: 'baseline ${(baseline * 3).toStringAsFixed(2)} device px',
        );
      }
    });
  }
}
