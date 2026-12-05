import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/host_earnings_colors.dart';
import 'package:flutter/widgets.dart';

/// One continuous surface behind the header and the scrolling earnings report.
class HostEarningsBackground extends StatelessWidget {
  const HostEarningsBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: const _Background(), child: child);
}

class _Background extends CustomPainter {
  const _Background();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = HostEarningsColors.cream);
    void glow(Offset center, double radius, Color color, double opacity) {
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * .8),
              color.withValues(alpha: 0),
            ],
            stops: const [0, .35, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(Offset(size.width * .08, size.height * .08), size.width * .8, HostEarningsColors.warm, .55);
    glow(Offset(size.width * 1.04, size.height * .10), size.width * .78, HostEarningsColors.blueGlow, 1);
    glow(Offset(-size.width * .14, size.height * .97), size.width * .96, HostEarningsColors.coralGlow, .85);
    final arc = Paint()
      ..color = AppColors.white.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(Offset(size.width * 1.41, -size.width * .03), size.width * .677, arc);
    canvas.drawCircle(Offset(-size.width * .28, size.height * 1.065), size.width * .455, arc);
  }

  @override
  bool shouldRepaint(_Background oldDelegate) => false;
}
