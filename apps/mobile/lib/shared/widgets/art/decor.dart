import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// `sparks()` of the design generator: two short rounded strokes. Painted from the anchor
/// point (the start of the first stroke), which is this widget's top-left; nothing is laid
/// out, so place it in a [Stack] with `Positioned(left: x, top: y)`.
class Sparks extends StatelessWidget {
  const Sparks({super.key, required this.color, this.flip = false, this.scale = 1});

  final Color color;
  final bool flip;
  final double scale;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.zero,
    painter: SparksPainter(color: color, flip: flip, scale: scale),
  );
}

class SparksPainter extends CustomPainter {
  const SparksPainter({required this.color, this.flip = false, this.scale = 1});

  final Color color;
  final bool flip;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final d = flip ? -1.0 : 1.0;
    final s = scale;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(d * 4 * s, 12 * s), paint);
    final b = Offset(d * 14 * s, 10 * s);
    canvas.drawLine(b, b + Offset(d * 10 * s, -7 * s), paint);
  }

  @override
  bool shouldRepaint(SparksPainter old) => old.color != color || old.flip != flip || old.scale != scale;
}

/// `soft_blob()`: a filled ellipse with radii [rx] and [ry], optional opacity and rotation
/// (degrees, around its center). The widget is 2 * rx by 2 * ry; position it by its
/// center minus the radii.
class SoftBlob extends StatelessWidget {
  const SoftBlob({
    super.key,
    required this.rx,
    required this.ry,
    required this.color,
    this.opacity = 1,
    this.rotation = 0,
  });

  final double rx;
  final double ry;
  final Color color;
  final double opacity;
  final double rotation;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(rx * 2, ry * 2),
    painter: _SoftBlobPainter(
      color: color.withValues(alpha: color.a * opacity),
      rotation: rotation,
    ),
  );
}

class _SoftBlobPainter extends CustomPainter {
  const _SoftBlobPainter({required this.color, required this.rotation});

  final Color color;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.save();
    if (rotation != 0) {
      canvas
        ..translate(center.dx, center.dy)
        ..rotate(rotation * math.pi / 180)
        ..translate(-center.dx, -center.dy);
    }
    canvas.drawOval(Offset.zero & size, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SoftBlobPainter old) => old.color != color || old.rotation != rotation;
}
