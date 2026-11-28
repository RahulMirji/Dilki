import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// Verification ring, solid success badge, then an immediate illustration reveal.
class VerificationSuccessMark extends StatefulWidget {
  const VerificationSuccessMark({super.key, required this.child});

  final Widget child;

  @override
  State<VerificationSuccessMark> createState() => _VerificationSuccessMarkState();
}

class _VerificationSuccessMarkState extends State<VerificationSuccessMark> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    // Keep the artwork mounted during the badge so revealing it reuses the decoded image.
    child: widget.child,
    builder: (context, illustration) {
      final time = _controller.value;
      final verifying = time < 0.5;
      final success = time >= 0.5 && time < 1;
      final entry = Curves.easeOutCubic.transform(((time - 0.5) / 0.1).clamp(0.0, 1.0));
      return Stack(
        alignment: Alignment.center,
        children: [
          Opacity(key: const ValueKey('verification-illustration'), opacity: success ? 0 : 1, child: illustration),
          if (verifying)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Center(
                    child: SizedBox.square(
                      dimension: 176,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.scrim),
                          ),
                          CustomPaint(
                            key: const ValueKey('verification-progress'),
                            painter: _VerificationRing(time * 2),
                          ),
                          const Center(
                            child: LucideIcon(LucideGlyph.video, color: AppColors.white, size: 44, strokeWidth: 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (success)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Center(
                    child: Transform.scale(
                      scale: 0.96 + 0.04 * entry,
                      child: SizedBox.square(
                        dimension: 176,
                        child: DecoratedBox(
                          key: const ValueKey('verification-overlay'),
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.success),
                          child: Opacity(
                            opacity: entry,
                            child: const Center(
                              child: LucideIcon(LucideGlyph.check, color: AppColors.white, size: 120, strokeWidth: 10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _VerificationRing extends CustomPainter {
  const _VerificationRing(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(bounds, paint..color = AppColors.border);
    canvas.drawArc(bounds, -math.pi / 2, math.pi * 2 * progress, false, paint..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(_VerificationRing oldDelegate) => progress != oldDelegate.progress;
}
