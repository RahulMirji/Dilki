import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// Lucide Power, rendered as a vector with the app's rounded outline treatment.
/// Geometry: https://lucide.dev/icons/power (ISC license).
class PowerIcon extends StatelessWidget {
  const PowerIcon({super.key, required this.color, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _PowerPainter(color)),
  );
}

class _PowerPainter extends CustomPainter {
  const _PowerPainter(this.color);
  final Color color;

  static final Path _path = () {
    final path = Path();
    const LucidePath('M12 2v10').addTo(path);
    const LucidePath('M18.4 6.6a9 9 0 1 1-12.77.04').addTo(path);
    return path;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      _path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PowerPainter oldDelegate) => oldDelegate.color != color;
}
