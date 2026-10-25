import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';

/// A loading placeholder (`skeleton()` in the design generator): a Skeleton colored rect of
/// [height] with the SVG corner radius [radius] (8 by default, clamped per side as SVG does,
/// so a 14 px bar has 8 x 7 corners). [width] null fills the available width.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, required this.height, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: CustomPaint(painter: _SkeletonPainter(radius)),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  const _SkeletonPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(svgRRect(Offset.zero & size, radius), Paint()..color = AppColors.skeleton);
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) => old.radius != radius;
}
