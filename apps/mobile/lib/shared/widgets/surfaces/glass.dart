import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_effects.dart';

/// A frosted surface (`glass()` in the design generator) behind [child].
class Glass extends StatelessWidget {
  const Glass({super.key, required this.radius, this.shadow = true, this.opacity, this.edge = true, this.child});

  final double radius;
  final bool shadow;

  /// White at this opacity instead of the `g-glass` gradient.
  final double? opacity;
  final bool edge;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: GlassPainter(radius: radius, shadow: shadow, opacity: opacity, edge: edge),
      child: child,
    );
  }
}

class GlassPainter extends CustomPainter {
  const GlassPainter({required this.radius, this.shadow = true, this.opacity, this.edge = true});

  final double radius;
  final bool shadow;
  final double? opacity;
  final bool edge;

  @override
  void paint(Canvas canvas, Size size) {
    paintGlass(canvas, svgRRect(Offset.zero & size, radius), shadow: shadow, opacity: opacity, edge: edge);
  }

  @override
  bool shouldRepaint(GlassPainter old) =>
      old.radius != radius || old.shadow != shadow || old.opacity != opacity || old.edge != edge;
}
