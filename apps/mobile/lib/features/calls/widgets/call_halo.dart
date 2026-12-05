import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:flutter/widgets.dart';

/// `call_halo()` of the design generator (`_gen/lib2.py`): the other person's photo in a
/// White rim with a soft Blue halo, optional glowing rings, orbit dots, a Cream veil ([dim])
/// and the Success online dot.
///
/// The widget is a square of [extent] centred on the photo: place it with
/// `Positioned(left: cx - CallHalo.extent / 2, top: cy - CallHalo.extent / 2)`.
class CallHalo extends StatelessWidget {
  const CallHalo({
    super.key,
    required this.photo,
    this.radius = 64,
    this.rings = true,
    this.dots = true,
    this.dim = false,
    this.online = false,
    this.semanticLabel,
  });

  /// The photo (from the API), or null for the Coral Tint disc alone.
  final ImageProvider? photo;
  final double radius;
  final bool rings;
  final bool dots;
  final bool dim;
  final bool online;
  final String? semanticLabel;

  /// Side of the square the default (r 64) halo is painted in (the orbit dots reach r + 85).
  static const double extent = 320;

  /// Side of the square for a halo of [radius]: the soft glow reaches 2.3 r, the dots r + 85.
  static double extentFor(double radius) =>
      radius == 64 ? extent : 2 * math.max(radius * 2.3, radius + 85).ceilToDouble();

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final side = extentFor(radius);
    final c = side / 2;
    final r = radius;
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: side,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _HaloBackPainter(radius: r, rings: rings, dots: dots),
              ),
            ),
            if (image != null)
              Positioned(
                left: c - r,
                top: c - r,
                width: 2 * r,
                height: 2 * r,
                child: ClipOval(
                  child: Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
                ),
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: _HaloFrontPainter(radius: r, dim: dim, online: online),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HaloBackPainter extends CustomPainter {
  const _HaloBackPainter({required this.radius, required this.rings, required this.dots});

  final double radius;
  final bool rings;
  final bool dots;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = radius;
    final haloR = (r * 2.3).roundToDouble();
    canvas.drawCircle(
      c,
      haloR,
      Paint()
        ..shader = ui.Gradient.radial(c, haloR, [
          AppColors.blue.withValues(alpha: 0.20),
          AppColors.blue.withValues(alpha: 0),
        ]),
    );
    void ring(double rr, double alpha, double width) => canvas.drawCircle(
      c,
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = AppColors.blue.withValues(alpha: alpha),
    );
    if (rings) {
      ring(r + 18, 0.18, 10);
      ring(r + 44, 0.16, 1.5);
      ring(r + 78, 0.12, 1.2);
      ring(r + 8, 0.45, 2);
    }
    if (dots) {
      final dot = Paint()..color = AppColors.blue.withValues(alpha: 0.55);
      for (final (deg, rr, d) in [
        (-130.0, r + 78, 6.0),
        (-30.0, r + 78, 5.0),
        (20.0, r + 82, 3.0),
        (150.0, r + 78, 7.0),
        (110.0, r + 70, 2.5),
        (60.0, r + 78, 3.5),
      ]) {
        final a = deg * math.pi / 180;
        // The generator writes the centres with one decimal.
        final x = ((c.dx + rr * math.cos(a)) * 10).round() / 10;
        final y = ((c.dy + rr * math.sin(a)) * 10).round() / 10;
        canvas.drawCircle(Offset(x, y), d, dot);
      }
    }
    final rim = RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r + 4), Radius.circular(r + 4));
    paintSvgShadow(canvas, rim, AppShadows.card);
    canvas.drawRRect(rim, Paint()..color = AppColors.white);
    canvas.drawCircle(c, r, Paint()..color = AppColors.coralTint);
  }

  @override
  bool shouldRepaint(_HaloBackPainter old) => old.radius != radius || old.rings != rings || old.dots != dots;
}

class _HaloFrontPainter extends CustomPainter {
  const _HaloFrontPainter({required this.radius, required this.dim, required this.online});

  final double radius;
  final bool dim;
  final bool online;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (dim) canvas.drawCircle(c, radius, Paint()..color = AppColors.cream.withValues(alpha: 0.45));
    if (online) {
      final a = math.pi / 4;
      final p = Offset(
        ((c.dx + radius * math.cos(a)) * 10).round() / 10,
        ((c.dy + radius * math.sin(a)) * 10).round() / 10,
      );
      canvas.drawCircle(p, 10, Paint()..color = AppColors.success);
      canvas.drawCircle(
        p,
        10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_HaloFrontPainter old) => old.radius != radius || old.dim != dim || old.online != online;
}
