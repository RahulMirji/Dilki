import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// The centred hero of the system and notice screens (`hero()` in `_gen/screens_g.py`):
/// a soft [background] ellipse (0.75 by 0.57 of [diameter], 6 px lower), a White disc of
/// [diameter], the icon of [iconSize] in [color] (2 px strokes) and Coral sparks above right.
///
/// The widget is [diameter] wide and tall, centred on the hero centre; the ellipse and the
/// sparks paint outside it.
class IconHero extends StatelessWidget {
  const IconHero({
    super.key,
    required this.glyph,
    this.color = AppColors.blue,
    this.background = AppColors.blueTint,
    this.diameter = 112,
    this.iconSize = 56,
  });

  final LucideGlyph glyph;
  final Color color;
  final Color background;
  final double diameter;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    if (glyph == LucideGlyph.checkCircle && color == AppColors.success) {
      return SuccessMark(size: diameter);
    }
    final r = diameter / 2;
    final rx = diameter * 0.75;
    final ry = diameter * 0.57;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: diameter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: r - rx,
              top: r + 6 - ry,
              child: SoftBlob(rx: rx, ry: ry, color: background),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: r - iconSize / 2,
              top: r - iconSize / 2,
              child: LucideIcon(glyph, size: iconSize, color: color),
            ),
            Positioned(
              left: r + r - 2,
              top: -10,
              child: const Sparks(color: AppColors.coral),
            ),
          ],
        ),
      ),
    );
  }
}
