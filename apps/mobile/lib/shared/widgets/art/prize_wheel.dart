import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_fonts.dart';

/// The fills of the wheel's segments, in turn: Blue, Cream, Coral, Blue Tint. Each pairs with
/// the label color at the same index of [_labelColors].
const _fills = [AppColors.blue, AppColors.cream, AppColors.coral, AppColors.blueTint];
const _labelColors = [AppColors.white, AppColors.navy, AppColors.white, AppColors.navy];

/// A prize wheel: [labels] in equal segments clockwise from the top, a Navy rim with White
/// studs, and a White hub. [turns] rotates the wheel clockwise (1.0 is a full turn); the
/// pointer is not part of the wheel. Labels are already localized ("10% OFF"); with
/// [labels] empty it draws six unlabeled segments (the banner's small wheel).
class PrizeWheelPainter extends CustomPainter {
  const PrizeWheelPainter({required this.labels, this.turns = 0, this.labelSize});

  final List<String> labels;
  final double turns;

  /// Font size of the labels; by default it follows the wheel's size.
  final double? labelSize;

  static const _sixth = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final n = labels.isEmpty ? _sixth : labels.length;
    final sweep = 2 * math.pi / n;
    final rim = r * 0.09;
    final face = r - rim;

    paintSvgShadow(
      canvas,
      RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r), Radius.circular(r)),
      AppShadows.card,
    );
    canvas.drawCircle(c, r, Paint()..color = AppColors.navy);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turns * 2 * math.pi);
    final rect = Rect.fromCircle(center: Offset.zero, radius: face);
    for (var i = 0; i < n; i++) {
      // Segment i is centered on angle i * sweep, measured clockwise from the top.
      final start = -math.pi / 2 + i * sweep - sweep / 2;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = _fills[i % _fills.length]);
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(start) * face, math.sin(start) * face),
        Paint()
          ..color = AppColors.white.withValues(alpha: 0.5)
          ..strokeWidth = math.max(1, r * 0.012),
      );
      if (labels.isNotEmpty) _label(canvas, labels[i], i * sweep, face, _labelColors[i % _labelColors.length], r);
    }
    canvas.restore();

    // Studs on the rim, fixed (they do not turn with the face).
    final studs = n * 2;
    for (var i = 0; i < studs; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / studs;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r - rim / 2),
        rim * 0.28,
        Paint()..color = i.isEven ? AppColors.white : AppColors.cream,
      );
    }
    // A soft sheen over the top half of the face.
    final sheen = SvgGradient(0, 0, 0, 1, [
      (0, AppColors.white.withValues(alpha: 0.18)),
      (0.5, AppColors.white.withValues(alpha: 0)),
    ]);
    canvas.drawCircle(c, face, Paint()..shader = sheen.shader(Rect.fromCircle(center: c, radius: face)));

    canvas.drawCircle(c, r * 0.16, Paint()..color = AppColors.white);
    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..color = AppColors.navy,
    );
    canvas.drawCircle(c, r * 0.06, Paint()..color = AppColors.coral);
  }

  /// [text] along the segment's center line, reading outward from the hub.
  void _label(Canvas canvas, String text, double angle, double face, Color color, double r) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppFonts.jakarta,
          fontFamilyFallback: const [AppFonts.devanagari],
          fontSize: labelSize ?? r * 0.105,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    canvas.save();
    canvas.rotate(angle - math.pi / 2);
    final x = face * 0.92 - tp.width;
    tp.paint(canvas, Offset(math.max(face * 0.2, x), -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(PrizeWheelPainter old) =>
      old.turns != turns || old.labelSize != labelSize || !_same(old.labels, labels);

  static bool _same(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The wheel's pointer: a Coral pin with a White rim, pointing down at the segment on top.
class WheelPointerPainter extends CustomPainter {
  const WheelPointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w / 2, h)
      ..cubicTo(w * 0.15, h * 0.55, 0, h * 0.42, 0, w / 2)
      ..arcToPoint(Offset(w, w / 2), radius: Radius.circular(w / 2))
      ..cubicTo(w, h * 0.42, w * 0.85, h * 0.55, w / 2, h)
      ..close();
    canvas.drawShadow(path, AppColors.navy, 3, false);
    canvas.drawPath(path, Paint()..color = AppColors.coral);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.white,
    );
    canvas.drawCircle(Offset(w / 2, w / 2), w * 0.17, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(WheelPointerPainter old) => false;
}
