import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

/// The 06A viewfinder (`lp_viewfinder()` in `_gen/screens_i.py`), 416 px square around its
/// centre: a Blue halo (r 208), a thin Blue ring (r 152), a White disc (r 138) with the card
/// shadow, and the [content] (camera or photo) in a 260 px circle on Blue Tint. While live,
/// a dashed face guide and a Blue 50% ring; once [captured], a Success ring and check badge.
/// [noFace] dims the circle and shows the scan icon (No-Face).
class LivePhotoViewfinder extends StatelessWidget {
  const LivePhotoViewfinder({super.key, required this.content, required this.captured, this.noFace = false});

  final Widget? content;
  final bool captured;
  final bool noFace;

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
            Positioned.fill(
              child: CustomPaint(
                painter: _FrontPainter(captured: captured, noFace: noFace),
              ),
            ),
            if (noFace)
              const Positioned(
                left: _c - 28,
                top: _c - 28,
                child: LucideIcon(LucideGlyph.scanFace, size: 56, color: AppColors.blue),
              ),
            if (captured)
              const Positioned(
                left: _c + 82,
                top: _c + 82,
                child: LucideIcon(LucideGlyph.check, size: 20, color: AppColors.white),
              ),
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
    // `g-halo`: Blue 20% in the centre to 0 at the edge.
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
  const _FrontPainter({required this.captured, required this.noFace});

  final bool captured;
  final bool noFace;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (!captured) {
      final guide = Path()..addOval(Rect.fromCenter(center: c.translate(0, -10), width: 168, height: 208));
      canvas.drawPath(
        dashPath(guide, dashArray: CircularIntervalList<double>([8, 8])),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.white,
      );
    }
    canvas.drawCircle(
      c,
      138,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = captured ? AppColors.success : AppColors.blue.withValues(alpha: 0.5),
    );
    if (captured) {
      final badge = c.translate(92, 92);
      canvas.drawCircle(badge, 18, Paint()..color = AppColors.success);
      canvas.drawCircle(
        badge,
        18,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.white,
      );
    }
    if (noFace) {
      canvas.drawCircle(c, LivePhotoViewfinder.radius, Paint()..color = AppColors.navy.withValues(alpha: 0.08));
    }
  }

  @override
  bool shouldRepaint(_FrontPainter old) => old.captured != captured || old.noFace != noFace;
}
