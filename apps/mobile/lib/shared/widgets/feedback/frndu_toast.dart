import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Toast (`toast()`): 48 high, radius 24, Navy at 92% with the `sh-card` shadow; a White
/// 20 px icon at x 16 and Body Medium White text on the baseline 29 from x 44.
class FrnduToast extends StatelessWidget {
  const FrnduToast({super.key, required this.message, this.glyph = LucideGlyph.checkCircle});

  final String message;
  final LucideGlyph glyph;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: message,
      excludeSemantics: true,
      child: CustomPaint(
        painter: const _ToastPainter(),
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned(left: 16, top: 14, child: LucideIcon(glyph, size: 20, color: AppColors.white)),
              Positioned(
                left: 44,
                right: 16,
                top: 0,
                child: BaselineBox(
                  baseline: 29,
                  style: AppText.bodyMedium,
                  child: FText(
                    message,
                    style: AppText.bodyMedium,
                    color: AppColors.white,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToastPainter extends CustomPainter {
  const _ToastPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, 24);
    paintSvgShadow(canvas, rrect, AppShadows.card, alpha: 0.92);
    canvas.drawRRect(rrect, Paint()..color = AppColors.navy.withValues(alpha: 0.92));
  }

  @override
  bool shouldRepaint(_ToastPainter oldDelegate) => false;
}
