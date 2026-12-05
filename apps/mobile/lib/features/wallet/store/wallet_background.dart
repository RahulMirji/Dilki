import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/wallet_colors.dart';
import 'package:flutter/widgets.dart';

/// Wallet-specific glow positions and fine curves measured from the reference.
class WalletBackground extends StatelessWidget {
  const WalletBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: const _WalletBackdrop(), child: child);
}

class _WalletBackdrop extends CustomPainter {
  const _WalletBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = WalletColors.cream);
    void glow(Offset center, double radius, Color color) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0.78), color.withValues(alpha: 0)],
            stops: const [0, 0.38, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(Offset(size.width * 1.03, size.height * 0.055), size.width * 0.68, WalletColors.blueGlow);
    glow(Offset(-size.width * 0.08, size.height * 0.9), size.width * 0.77, WalletColors.coralGlow);
    final line = Paint()
      ..color = AppColors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(Offset(size.width * 1.4, -size.width * 0.093), size.width * 0.677, line);
    canvas.drawCircle(Offset(-size.width * 0.19, size.height * 0.98), size.width * 0.4, line);
  }

  @override
  bool shouldRepaint(_WalletBackdrop oldDelegate) => false;
}
