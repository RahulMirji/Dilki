import 'package:flutter/painting.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_fonts.dart';

/// A text style as the frames define it: size, weight, line height, letter spacing, color.
///
/// The frames place every line's baseline at `top + (lineHeight - size) / 2 + 0.78 * size`
/// inside a line box of `lineHeight`. Flutter's default text layout puts the baseline lower
/// (`lineHeight / 2 + 0.408 * size` for Plus Jakarta Sans), so [strut] forces line metrics
/// that reproduce the frame baseline exactly while keeping each line `lineHeight` tall:
///
///   strut height h and leading l (multiples of size) with h + l = lineHeight / size and
///   l / 2 + h * ascent / (ascent + descent) = (lineHeight / size - 1) / 2 + 0.78
///   => h = 0.28 / (ascent / (ascent + descent) - 0.5) = 0.8647 for Plus Jakarta Sans.
///
/// The strut always uses Plus Jakarta Sans metrics, so Indian-script runs sit on the same
/// baseline as the frames draw them.
class FStyle {
  const FStyle({
    required this.size,
    required this.weight,
    required this.lineHeight,
    this.letterSpacing = 0,
    this.color = AppColors.navy,
  });

  final double size;
  final FontWeight weight;
  final double lineHeight;
  final double letterSpacing;
  final Color color;

  static const double _ascentShare = AppFonts.jakartaAscent / (AppFonts.jakartaAscent + AppFonts.jakartaDescent);

  /// Strut height multiplier (see the class comment).
  static const double strutHeight = 0.28 / (_ascentShare - 0.5);

  /// Distance from the top of a line box to its baseline.
  double get baselineInLine => (lineHeight - size) / 2 + 0.78 * size;

  /// [baselineInLine] as the frames draw it. The generator writes every baseline with one
  /// decimal (`y="{base:.1f}"` in `text()`), so an h3 line (21.16) is drawn at 21.2. At 3x
  /// those 0.04 px decide which device row a glyph snaps to: an h3 title at a whole-pixel top
  /// painted one device px (0.33 px) high on the exact baseline.
  double get frameBaselineInLine => (baselineInLine * 10).round() / 10;

  /// SkParagraph lays a line out with the exact baseline but paints its glyphs at the
  /// baseline rounded to a whole logical pixel (`floor(baseline + 0.5)` in
  /// `TextLine::buildTextBlob`), so a 16/22 label would be drawn 0.48 px above the frame's
  /// baseline. Translating the painted text by this amount puts the glyphs on the frame's
  /// baseline ([frameBaselineInLine]). Every line height is a whole number, so one shift is
  /// right for every line.
  double get paintShift => frameBaselineInLine - (baselineInLine + 0.5).floorToDouble();

  /// The strut must scale ascent and descent proportionally: with `even` distribution the
  /// (negative) height delta would be split in half and the baseline would drop ~0.13 em.
  StrutStyle get strut => StrutStyle(
    fontFamily: AppFonts.jakarta,
    fontSize: size,
    height: strutHeight,
    leading: lineHeight / size - strutHeight,
    leadingDistribution: TextLeadingDistribution.proportional,
    forceStrutHeight: true,
  );

  /// The style for [text]: set in the family of its Indian script when it has one (see
  /// [fontFamilyFor]), with the other bundled families as fallbacks.
  TextStyle textStyle({Color? color, FontWeight? weight, String text = '', TextDecoration? decoration}) {
    final c = color ?? this.color;
    final family = fontFamilyFor(text);
    return TextStyle(
      inherit: false,
      fontFamily: family,
      fontFamilyFallback: _fallbacks[family],
      fontSize: size,
      fontWeight: weight ?? this.weight,
      letterSpacing: letterSpacing,
      color: c,
      decoration: decoration,
      decorationColor: c,
      textBaseline: TextBaseline.alphabetic,
    );
  }

  static final _fallbacks = {
    for (final f in [AppFonts.jakarta, ...AppFonts.indic]) f: [AppFonts.jakarta, ...AppFonts.indic]..remove(f),
  };

  FStyle copyWith({double? size, FontWeight? weight, double? lineHeight, double? letterSpacing, Color? color}) {
    return FStyle(
      size: size ?? this.size,
      weight: weight ?? this.weight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      color: color ?? this.color,
    );
  }
}

/// The named styles of `design.md` §3, plus the few extra size and weight pairs the frames use.
abstract final class AppText {
  static const display = FStyle(size: 36, weight: FontWeight.w700, lineHeight: 44, letterSpacing: -0.8);
  static const h1 = FStyle(size: 32, weight: FontWeight.w700, lineHeight: 40, letterSpacing: -0.6);
  static const h2 = FStyle(size: 26, weight: FontWeight.w700, lineHeight: 34, letterSpacing: -0.4);
  static const h3 = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30, letterSpacing: -0.2);
  static const h4 = FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26);
  static const bodyLarge = FStyle(size: 17, weight: FontWeight.w400, lineHeight: 26, color: AppColors.slate);
  static const body = FStyle(size: 15, weight: FontWeight.w400, lineHeight: 22, color: AppColors.slate);
  static const bodyMedium = FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22);
  static const label = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
  static const caption = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18, color: AppColors.slate);
  static const button = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22, color: AppColors.white);
  static const notice = FStyle(size: 13, weight: FontWeight.w400, lineHeight: 19, color: AppColors.slate);

  /// Text typed into an input (16/500) and its hint (16/400, Placeholder).
  static const input = FStyle(size: 16, weight: FontWeight.w500, lineHeight: 22);
  static const inputHint = FStyle(size: 16, weight: FontWeight.w400, lineHeight: 22, color: AppColors.placeholder);

  /// One OTP digit (22/700).
  static const otpDigit = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30);
}
