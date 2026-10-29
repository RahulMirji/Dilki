import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_fonts.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';

/// Text laid out the way the frames lay it out (see [FStyle]): each line is
/// `style.lineHeight` tall and its baseline sits where the design generator puts it.
class FText extends StatelessWidget {
  const FText(
    this.text, {
    super.key,
    required this.style,
    this.color,
    this.weight,
    this.align = TextAlign.start,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
    this.textWidthBasis,
  }) : span = null;

  /// Rich text. [span] children inherit [style]; give them their own color, weight or
  /// decoration with [FStyle.textStyle].
  const FText.rich(
    InlineSpan this.span, {
    super.key,
    required this.style,
    this.color,
    this.weight,
    this.align = TextAlign.start,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
    this.textWidthBasis,
  }) : text = null;

  final String? text;
  final InlineSpan? span;
  final FStyle style;
  final Color? color;
  final FontWeight? weight;
  final TextAlign align;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? semanticsLabel;

  /// [TextWidthBasis.longestLine] sizes wrapped text to its longest line (chat bubbles).
  final TextWidthBasis? textWidthBasis;

  @override
  Widget build(BuildContext context) {
    final plain = text ?? span!.toPlainText();
    final base = style.textStyle(color: color, weight: weight, devanagari: containsDevanagari(plain));
    // Paint-only shift (layout is unchanged), see [FStyle.paintShift].
    return Transform.translate(
      offset: Offset(0, style.paintShift),
      child: Text.rich(
        span ?? TextSpan(text: text),
        style: base,
        strutStyle: style.strut,
        textAlign: align,
        maxLines: maxLines,
        overflow: overflow,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
      ),
    );
  }
}

/// Places a single line of text so its glyphs sit on a baseline [baseline] px below the top
/// of this box, as the frames do for labels drawn at an explicit baseline (button labels,
/// pills, rows).
///
/// Layout keeps the exact line box (`baseline - baselineInLine` from the top), so a column of
/// BaselineBoxes adds up as before. FText paints on its line top + [FStyle.frameBaselineInLine]
/// (the generator's 0.1 px rounding of text blocks), so a paint-only shift of
/// `baselineInLine - frameBaselineInLine` puts the glyphs back on [baseline] itself.
class BaselineBox extends StatelessWidget {
  const BaselineBox({super.key, required this.baseline, required this.style, required this.child});

  final double baseline;
  final FStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = baseline - style.baselineInLine;
    final onBaseline = style.baselineInLine - style.frameBaselineInLine;
    if (top >= 0) {
      return Padding(
        padding: EdgeInsets.only(top: top),
        child: onBaseline == 0 ? child : Transform.translate(offset: Offset(0, onBaseline), child: child),
      );
    }
    return Transform.translate(offset: Offset(0, top + onBaseline), child: child);
  }
}
