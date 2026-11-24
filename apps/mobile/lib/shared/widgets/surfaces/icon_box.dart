import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// `icon_box()`: a rounded square (default 48, radius 12, Blue Tint) with a centered icon
/// (default 24, Blue).
class IconBox extends StatelessWidget {
  const IconBox(
    this.glyph, {
    super.key,
    this.size = 48,
    this.background = AppColors.blueTint,
    this.color = AppColors.blue,
    this.iconSize = 24,
    this.radius = 12,
  });

  final LucideGlyph glyph;
  final double size;
  final Color background;
  final Color color;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: LucideIcon(glyph, size: iconSize, color: color),
    );
  }
}
