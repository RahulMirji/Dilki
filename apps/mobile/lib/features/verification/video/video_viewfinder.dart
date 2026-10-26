import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:path_drawing/path_drawing.dart';

/// The 08 viewfinder (`viewfinder()` in `_gen/screens_c.py`), [size] px square around its
/// centre: the [camera] in a 280 px circle (Coral Tint until it shows), the dashed face guide,
/// the 15 s ring (r 146, 4 px, Border with the done part in Blue) and, in Review, a play button.
class VideoViewfinder extends StatelessWidget {
  const VideoViewfinder({
    super.key,
    required this.camera,
    required this.ring,
    required this.playButton,
    this.playLabel,
    this.onPlay,
  });

  final Widget? camera;

  /// 0 to 1: the recorded share of the clip.
  final double ring;
  final bool playButton;
  final String? playLabel;
  final VoidCallback? onPlay;

  static const double size = 296;
  static const double radius = 140;
  static const double _c = size / 2;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: _c - radius,
            top: _c - radius,
            width: radius * 2,
            height: radius * 2,
            child: ExcludeSemantics(
              child: ClipOval(child: camera ?? const CustomPaint(painter: _PlaceholderPainter())),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: ring),
                duration: reduce ? Duration.zero : const Duration(seconds: 1),
                builder: (context, value, _) => CustomPaint(painter: _RingPainter(value)),
              ),
            ),
          ),
          if (playButton)
            Positioned(
              left: _c - 28,
              top: _c - 28,
              child: Semantics(
                button: true,
                label: playLabel,
                onTap: onPlay,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onPlay,
                  child: CustomPaint(
                    painter: const _PlayPainter(),
                    child: const SizedBox.square(
                      dimension: 56,
                      child: Padding(
                        padding: EdgeInsets.only(left: 18, top: 16),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: LucideIcon(LucideGlyph.play, color: AppColors.navy),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaceholderPainter extends CustomPainter {
  const _PlaceholderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.coralTint);
    canvas.drawCircle(size.center(const Offset(70, -80)), 70, Paint()..color = AppColors.blueTint);
  }

  @override
  bool shouldRepaint(_PlaceholderPainter oldDelegate) => false;
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ring);
  final double ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final guide = Path()..addOval(Rect.fromCenter(center: c.translate(0, -14), width: 184, height: 224));
    canvas.drawPath(
      dashPath(guide, dashArray: CircularIntervalList<double>([8, 8])),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.white.withValues(alpha: 0.95),
    );
    const r = VideoViewfinder.radius + 6;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(c, r, stroke..color = AppColors.border);
    if (ring >= 1) {
      canvas.drawCircle(c, r, stroke..color = AppColors.blue);
    } else if (ring > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * ring,
        false,
        stroke
          ..color = AppColors.blue
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ring != ring;
}

class _PlayPainter extends CustomPainter {
  const _PlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final disc = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width / 2));
    paintSvgShadow(canvas, disc, AppShadows.card);
    canvas.drawRRect(disc, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_PlayPainter oldDelegate) => false;
}
