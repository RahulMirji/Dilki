import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/script_widgets.dart' show CountdownBadge;
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

/// Live capture frame from the approved host-verification layout. Its parent controls
/// height so the script remains readable on smaller screens and with enlarged text.
class VideoCapturePreview extends StatelessWidget {
  const VideoCapturePreview({
    super.key,
    required this.camera,
    required this.remaining,
    required this.recording,
    required this.countdown,
    this.positioningExample,
    this.onSkipGuide,
    this.onReplayGuide,
    this.showFaceGuide = true,
    this.preserveCameraSemantics = false,
  });

  final Widget? camera;
  final Duration? remaining;
  final bool recording;
  final int? countdown;
  final PositioningExample? positioningExample;
  final VoidCallback? onSkipGuide;
  final VoidCallback? onReplayGuide;
  final bool showFaceGuide;
  final bool preserveCameraSemantics;

  @override
  Widget build(BuildContext context) {
    final left = remaining;
    final example = positioningExample;
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white, width: 2),
      ),
      child: Padding(
        // Playback fills the 9:16 frame; draw its border over the video instead of
        // insetting the picture and changing the available aspect ratio.
        padding: preserveCameraSemantics ? EdgeInsets.zero : const EdgeInsets.all(2),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(preserveCameraSemantics ? 22 : 20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (example != null)
                PositioningGuideImage(example: example)
              else if (preserveCameraSemantics)
                camera ?? const ColoredBox(color: AppColors.coralTint)
              else
                ExcludeSemantics(child: camera ?? const ColoredBox(color: AppColors.coralTint)),
              if (showFaceGuide) const IgnorePointer(child: CustomPaint(painter: _CaptureGuidePainter())),
              if (onSkipGuide != null || onReplayGuide != null)
                Positioned(
                  top: 12,
                  left: 12,
                  right: 80,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: VideoPreviewPill(
                      label: onSkipGuide != null ? l.verifyPositionSkip : l.verifyPositionReplay,
                      onTap: onSkipGuide ?? onReplayGuide!,
                    ),
                  ),
                ),
              if (example != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: LucideIcon(
                        example == PositioningExample.correct ? LucideGlyph.check : LucideGlyph.x,
                        color: example == PositioningExample.correct ? AppColors.success : AppColors.error,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              if (example == null && left != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: VideoPreviewPill(label: formatCountdown(left), recording: recording),
                ),
              if (countdown != null) Center(child: CountdownBadge(left: countdown!)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Matching timer and guide capsules, each retaining a 44 px touch target.
class VideoPreviewPill extends StatelessWidget {
  const VideoPreviewPill({super.key, required this.label, this.onTap, this.recording = false});
  final String label;
  final VoidCallback? onTap;
  final bool recording;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 108,
        height: 44,
        child: Center(
          child: Container(
            width: 108,
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (recording) ...[
                    const DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                      child: SizedBox.square(dimension: 7),
                    ),
                    const SizedBox(width: 6),
                  ],
                  FText(label, style: AppText.label, color: AppColors.white, maxLines: 1),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CaptureGuidePainter extends CustomPainter {
  const _CaptureGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.44),
          width: size.width * 0.62,
          height: size.height * 0.80,
        ),
      );
    canvas.drawPath(
      dashPath(guide, dashArray: CircularIntervalList<double>([8, 7])),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(_CaptureGuidePainter oldDelegate) => false;
}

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
