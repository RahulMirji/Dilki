import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

/// Circular camera viewfinder, 416 px square around its centre: a Blue halo (r 208), a thin
/// Blue ring (r 152), a White disc (r 138) with the card shadow, and [content] in a 260 px
/// circle on Blue Tint with a dashed face guide and Blue 50% ring.
class CameraViewfinder extends StatelessWidget {
  const CameraViewfinder({super.key, required this.content});

  final Widget? content;

  static const double size = 416;
  static const double _c = size / 2;
  static const double radius = 130;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(child: CustomPaint(painter: _BackPainter())),
            Positioned(
              left: _c - radius,
              top: _c - radius,
              width: radius * 2,
              height: radius * 2,
              child: ClipOval(
                child: ColoredBox(color: AppColors.blueTint, child: content ?? const SizedBox.expand()),
              ),
            ),
            const Positioned.fill(child: CustomPaint(painter: _FrontPainter())),
          ],
        ),
      ),
    );
  }
}

class _BackPainter extends CustomPainter {
  const _BackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      208,
      Paint()
        ..shader = ui.Gradient.radial(c, 208, [
          AppColors.blue.withValues(alpha: 0.20),
          AppColors.blue.withValues(alpha: 0),
        ]),
    );
    canvas.drawCircle(
      c,
      152,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.blue.withValues(alpha: 0.14),
    );
    final disc = RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: 138), const Radius.circular(138));
    paintSvgShadow(canvas, disc, AppShadows.card);
    canvas.drawRRect(disc, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_BackPainter oldDelegate) => false;
}

class _FrontPainter extends CustomPainter {
  const _FrontPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final guide = Path()..addOval(Rect.fromCenter(center: c.translate(0, -10), width: 168, height: 208));
    canvas.drawPath(
      dashPath(guide, dashArray: CircularIntervalList<double>([8, 8])),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.white,
    );
    canvas.drawCircle(
      c,
      138,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.blue.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_FrontPainter old) => false;
}
