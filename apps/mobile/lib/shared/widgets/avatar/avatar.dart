import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The avatar of the frames (`avatar()` in the design generator), [size] 40, 48, 56 or 72.
///
/// With an [image]: the photo covering the circle from the top, on Coral Tint, with a 1.5 px White
/// ring. Without one (the fallback): a Blue Tint disc under a frosted circle (`g-glass`, 1.2 px
/// White rim, `sh-sm` shadow) showing the [initial] in Blue 700, or the Lucide `user` icon at half
/// the size when there is no initial either.
///
/// [busy] (an upload in progress) dims the photo with Navy 35% and turns a White quarter arc on a
/// White 40% ring.
class DilkiAvatar extends StatelessWidget {
  const DilkiAvatar({super.key, required this.size, this.image, this.initial, this.busy = false});

  final double size;
  final ImageProvider? image;

  /// The first letter of the name, already upper-cased.
  final String? initial;
  final bool busy;

  /// The initial's style per avatar size (`{40: 16, 48: 18, 56: 22, 72: 26}`, weight 700).
  static FStyle initialStyle(double size) {
    final base = switch (size) {
      40 => AppText.button,
      48 => AppText.h4,
      56 => AppText.h3,
      _ => AppText.h2,
    };
    return base.copyWith(letterSpacing: 0, color: AppColors.blue);
  }

  @override
  Widget build(BuildContext context) {
    final Widget face;
    if (image != null) {
      face = Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child: ColoredBox(
              color: AppColors.coralTint,
              child: Image(image: image!, fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true),
            ),
          ),
          const CustomPaint(painter: _RingPainter()),
        ],
      );
    } else {
      final style = initialStyle(size);
      face = CustomPaint(
        painter: const _FallbackPainter(),
        child: initial == null
            ? Center(
                child: LucideIcon(LucideGlyph.user, size: size / 2, color: AppColors.blue),
              )
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    // The generator: baseline at the center + 0.36 x the font size, to 0.1 px.
                    top: ((size / 2 + style.size * 0.36) * 10).roundToDouble() / 10 - style.baselineInLine,
                    child: FText(initial!, style: style, align: TextAlign.center, maxLines: 1),
                  ),
                ],
              ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: busy ? Stack(fit: StackFit.expand, children: [face, const _BusyRing()]) : face,
    );
  }
}

/// The 1.5 px White ring over a photo (circle `r - 0.75`).
class _RingPainter extends CustomPainter {
  const _RingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    canvas.drawCircle(
      size.center(Offset.zero),
      r - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}

/// Blue Tint disc, then the frosted circle `r - 0.6` with its `sh-sm` shadow and 1.2 px rim.
class _FallbackPainter extends CustomPainter {
  const _FallbackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = AppColors.blueTint);
    final glass = Rect.fromCircle(center: c, radius: r - 0.6);
    final rrect = RRect.fromRectAndRadius(glass, Radius.circular(r - 0.6));
    paintSvgShadow(canvas, rrect, AppShadows.small, alphaFrom: AppGradients.glass);
    canvas.drawOval(glass, Paint()..shader = AppGradients.glass.shader(glass));
    canvas.drawOval(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_FallbackPainter oldDelegate) => false;
}

/// Navy 35% over the photo, a White 40% ring 4 px wide and a White quarter arc that turns once a
/// second (an upload of unknown length: transfer, then the moderation scan).
class _BusyRing extends StatefulWidget {
  const _BusyRing();

  @override
  State<_BusyRing> createState() => _BusyRingState();
}

class _BusyRingState extends State<_BusyRing> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BusyPainter(_turn));
}

class _BusyPainter extends CustomPainter {
  _BusyPainter(this.turn) : super(repaint: turn);

  final Animation<double> turn;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = AppColors.navy.withValues(alpha: 0.35));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(c, r - 2, ring..color = AppColors.white.withValues(alpha: 0.4));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 2),
      -math.pi / 2 + turn.value * 2 * math.pi,
      math.pi / 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(_BusyPainter old) => false;
}
