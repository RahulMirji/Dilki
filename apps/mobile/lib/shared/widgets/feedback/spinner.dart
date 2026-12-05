import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The frames' spinner: a ring at 35% with a quarter arc, stroke 2.4, turning once a second.
/// [radius] is the ring radius (9 in buttons, 7 inline).
class DilkiSpinner extends StatefulWidget {
  const DilkiSpinner({super.key, required this.color, this.radius = 9});

  final Color color;
  final double radius;

  @override
  State<DilkiSpinner> createState() => _DilkiSpinnerState();
}

class _DilkiSpinnerState extends State<DilkiSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = (widget.radius + 1.2) * 2;
    return SizedBox.square(
      dimension: d,
      child: CustomPaint(painter: _SpinnerPainter(widget.color, widget.radius, _turn)),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter(this.color, this.radius, this.turn) : super(repaint: turn);

  final Color color;
  final double radius;
  final Animation<double> turn;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = color.withValues(alpha: color.a * 0.35);
    canvas.drawCircle(c, radius, ring);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    final start = -math.pi / 2 + turn.value * 2 * math.pi;
    canvas.drawArc(Rect.fromCircle(center: c, radius: radius), start, math.pi / 2, false, arc);
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) => old.color != color || old.radius != radius;
}
