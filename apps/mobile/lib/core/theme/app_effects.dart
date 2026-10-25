import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';

/// An SVG `feDropShadow` as the frames define it.
///
/// The sigma is the SVG `stdDeviation` and is painted with `MaskFilter.blur(sigma)`, which
/// uses the same Gaussian sigma. (A `BoxShadow.blurRadius` would need
/// `(sigma - 0.5) / 0.57735`; these painters avoid that conversion.)
class SvgShadow {
  const SvgShadow({this.dx = 0, required this.dy, required this.sigma, required this.color, required this.opacity});

  final double dx;
  final double dy;
  final double sigma;
  final Color color;
  final double opacity;
}

/// The eight filters every frame defines (`<defs>` of each SVG).
abstract final class AppShadows {
  /// `sh-card`: cards, inputs, glass circles.
  static const card = SvgShadow(dy: 10, sigma: 14, color: AppColors.blue, opacity: 0.08);

  /// `sh-lg`: bottom sheets and dialogs (casts upward).
  static const large = SvgShadow(dy: -8, sigma: 24, color: AppColors.navy, opacity: 0.10);

  /// `sh-sm`: small elements (avatar fallback, switch knob, slider thumb).
  static const small = SvgShadow(dy: 4, sigma: 6, color: AppColors.navy, opacity: 0.06);

  /// `gl-blue`: primary button glow.
  static const glowBlue = SvgShadow(dy: 10, sigma: 12, color: AppColors.blue, opacity: 0.32);

  /// `gl-coral`: coral button glow.
  static const glowCoral = SvgShadow(dy: 10, sigma: 12, color: AppColors.coral, opacity: 0.30);

  /// `gl-red`: destructive button glow.
  static const glowRed = SvgShadow(dy: 8, sigma: 10, color: AppColors.error, opacity: 0.30);

  /// `blur-xl` (background clouds) and `blur-md`.
  static const blurXl = 28.0;
  static const blurMd = 10.0;
}

/// An SVG linear gradient in `objectBoundingBox` units: (x1, y1) to (x2, y2) in the unit
/// square of the shape's bounding box. Painted through a matrix so a diagonal gradient on a
/// wide shape skews exactly as SVG does.
class SvgGradient {
  const SvgGradient(this.x1, this.y1, this.x2, this.y2, this.stops);

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final List<(double, Color)> stops;

  ui.Shader shader(Rect bbox) {
    final m = Float64List.fromList(<double>[
      bbox.width, 0, 0, 0, //
      0, bbox.height, 0, 0,
      0, 0, 1, 0,
      bbox.left, bbox.top, 0, 1,
    ]);
    return ui.Gradient.linear(
      Offset(x1, y1),
      Offset(x2, y2),
      [for (final s in stops) s.$2],
      [for (final s in stops) s.$1],
      TileMode.clamp,
      m,
    );
  }

  /// The gradient's alpha profile carried onto [color] at [opacity]: what an SVG drop shadow
  /// of a shape filled with this gradient looks like (feDropShadow uses the source alpha).
  SvgGradient shadowOf(Color color, double opacity) =>
      SvgGradient(x1, y1, x2, y2, [for (final s in stops) (s.$1, color.withValues(alpha: opacity * s.$2.a))]);
}

/// The six gradients every frame defines.
abstract final class AppGradients {
  /// `g-glass`: frosted surfaces, White 82% to 56% top to bottom.
  static final glass = SvgGradient(0, 0, 0, 1, [
    (0, AppColors.white.withValues(alpha: 0.82)),
    (1, AppColors.white.withValues(alpha: 0.56)),
  ]);

  /// `g-edge`: the bright 1.2 px rim of frosted surfaces, White 100% to 35% diagonally.
  static final edge = SvgGradient(0, 0, 1, 1, [(0, AppColors.white), (1, AppColors.white.withValues(alpha: 0.35))]);

  /// `g-blue`: primary buttons and selected chips, Blue 82% to 100% diagonally.
  static final blue = SvgGradient(0, 0, 1, 1, [(0, AppColors.blue.withValues(alpha: 0.82)), (1, AppColors.blue)]);

  /// `g-coral`: coral buttons, Coral 84% to 100% diagonally.
  static final coral = SvgGradient(0, 0, 1, 1, [(0, AppColors.coral.withValues(alpha: 0.84)), (1, AppColors.coral)]);

  /// `g-fade`: Cream fade under the floating tab bar.
  static final fade = SvgGradient(0, 0, 0, 1, [
    (0, AppColors.cream.withValues(alpha: 0)),
    (0.55, AppColors.cream.withValues(alpha: 0.85)),
    (1, AppColors.cream.withValues(alpha: 0.95)),
  ]);
}

/// A rounded rect with SVG `rx`/`ry` semantics: each radius is clamped to half its side.
RRect svgRRect(Rect rect, double rx, [double? ry]) {
  final x = rx.clamp(0.0, rect.width / 2).toDouble();
  final y = (ry ?? rx).clamp(0.0, rect.height / 2).toDouble();
  return RRect.fromRectAndRadius(rect, Radius.elliptical(x, y));
}

/// Paints [shadow] for a shape [rrect] whose fill alpha follows [alphaFrom] (a gradient) or is
/// a constant [alpha].
void paintSvgShadow(Canvas canvas, RRect rrect, SvgShadow shadow, {SvgGradient? alphaFrom, double alpha = 1}) {
  final shifted = rrect.shift(Offset(shadow.dx, shadow.dy));
  final paint = Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.sigma);
  if (alphaFrom != null) {
    paint.shader = alphaFrom.shadowOf(shadow.color, shadow.opacity).shader(shifted.outerRect);
  } else {
    paint.color = shadow.color.withValues(alpha: shadow.opacity * alpha);
  }
  canvas.drawRRect(shifted, paint);
}

/// The frosted surface of the frames (`glass()` in the design generator): `sh-card` shadow,
/// `g-glass` fill (or White at [opacity]) and the 1.2 px `g-edge` rim.
void paintGlass(Canvas canvas, RRect rrect, {bool shadow = true, double? opacity, bool edge = true}) {
  final rect = rrect.outerRect;
  if (shadow) {
    paintSvgShadow(
      canvas,
      rrect,
      AppShadows.card,
      alphaFrom: opacity == null ? AppGradients.glass : null,
      alpha: opacity ?? 1,
    );
  }
  final fill = Paint();
  if (opacity == null) {
    fill.shader = AppGradients.glass.shader(rect);
  } else {
    fill.color = AppColors.white.withValues(alpha: opacity);
  }
  canvas.drawRRect(rrect, fill);
  if (edge) {
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = AppGradients.edge.shader(rect),
    );
  }
}
