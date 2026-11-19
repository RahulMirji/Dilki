import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

/// A decorative gem (the offer popup's pile, the offer banner): the Lucide gem filled Cream to
/// Warning top to bottom, a White facet on its left and the White outline on top. Decoration
/// only, so it has no semantics.
class GemArt extends StatelessWidget {
  const GemArt({super.key, required this.size, this.alpha = 1});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _GemFill(alpha: alpha),
            ),
            LucideIcon(
              LucideGlyph.gem,
              size: size,
              color: AppColors.white.withValues(alpha: alpha),
              strokeWidth: 1.6,
            ),
          ],
        ),
      ),
    );
  }
}

/// The filled body of the Lucide gem (`M6 3h12l4 6-10 13L2 9Z` in its 24 px box).
class _GemFill extends CustomPainter {
  const _GemFill({required this.alpha});

  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final path = Path()
      ..moveTo(6 * s, 3 * s)
      ..lineTo(18 * s, 3 * s)
      ..lineTo(22 * s, 9 * s)
      ..lineTo(12 * s, 22 * s)
      ..lineTo(2 * s, 9 * s)
      ..close();
    final fill = SvgGradient(0, 0, 0, 1, [
      (0, AppColors.cream.withValues(alpha: alpha)),
      (1, AppColors.warning.withValues(alpha: alpha * 0.9)),
    ]);
    canvas.drawPath(path, Paint()..shader = fill.shader(Offset.zero & size));
    // A facet of light on the left side.
    canvas.drawPath(
      Path()
        ..moveTo(6 * s, 3 * s)
        ..lineTo(8 * s, 9 * s)
        ..lineTo(12 * s, 22 * s)
        ..lineTo(2 * s, 9 * s)
        ..close(),
      Paint()..color = AppColors.white.withValues(alpha: alpha * 0.28),
    );
  }

  @override
  bool shouldRepaint(_GemFill old) => old.alpha != alpha;
}
