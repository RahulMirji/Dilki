import 'package:dilki_mobile/shared/widgets/icons/diamond_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

part 'lucide_data.g.dart';

/// One element of a Lucide icon on its 24 x 24 grid.
sealed class LucideElement {
  const LucideElement();

  void addTo(Path path);
}

class LucidePath extends LucideElement {
  const LucidePath(this.d);

  final String d;

  @override
  void addTo(Path path) => path.addPath(parseSvgPathData(d), Offset.zero);
}

class LucideCircle extends LucideElement {
  const LucideCircle(this.cx, this.cy, this.r);

  final double cx;
  final double cy;
  final double r;

  @override
  void addTo(Path path) => path.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
}

class LucideEllipse extends LucideElement {
  const LucideEllipse(this.cx, this.cy, this.rx, this.ry);

  final double cx;
  final double cy;
  final double rx;
  final double ry;

  @override
  void addTo(Path path) => path.addOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2));
}

class LucideRect extends LucideElement {
  const LucideRect(this.x, this.y, this.width, this.height, this.rx);

  final double x;
  final double y;
  final double width;
  final double height;
  final double rx;

  @override
  void addTo(Path path) {
    final rect = Rect.fromLTWH(x, y, width, height);
    if (rx <= 0) {
      path.addRect(rect);
    } else {
      path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rx.clamp(0, width / 2).toDouble())));
    }
  }
}

/// A Lucide outline icon exactly as the frames draw it: `size` box, rounded caps and joins,
/// and a stroke of [strokeWidth] screen px whatever the size (the generator scales the
/// stroke against the icon scale).
/// The currency gem uses the shared full-colour jewel instead of an outline.
class LucideIcon extends StatelessWidget {
  const LucideIcon(
    this.glyph, {
    super.key,
    this.size = 24,
    required this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  final LucideGlyph glyph;
  final double size;
  final Color color;
  final double strokeWidth;
  final String? semanticLabel;

  static final Map<LucideGlyph, Path> _cache = {};

  static Path pathOf(LucideGlyph glyph) => _cache.putIfAbsent(glyph, () {
    final path = Path();
    for (final element in _kLucide[glyph]!) {
      element.addTo(path);
    }
    return path;
  });

  @override
  Widget build(BuildContext context) {
    if (glyph == LucideGlyph.gem) return DiamondIcon(size: size, semanticLabel: semanticLabel);
    final icon = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LucidePainter(glyph, color, strokeWidth)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: icon);
    return Semantics(label: semanticLabel, child: icon);
  }
}

class _LucidePainter extends CustomPainter {
  _LucidePainter(this.glyph, this.color, this.strokeWidth);

  final LucideGlyph glyph;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      LucideIcon.pathOf(glyph),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LucidePainter old) => old.glyph != glyph || old.color != color || old.strokeWidth != strokeWidth;
}
