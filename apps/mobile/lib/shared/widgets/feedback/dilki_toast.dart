import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Toast (`toast()`): at least 48 high, radius 24, Navy at 92% with the `sh-card` shadow.
/// The White icon and Body Medium text share measured flow so recovery copy can wrap.
class DilkiToast extends StatelessWidget {
  const DilkiToast({super.key, required this.message, this.glyph = LucideGlyph.checkCircle});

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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: LucideIcon(glyph, size: 20, color: AppColors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FText(message, style: AppText.bodyMedium, color: AppColors.white),
                ),
              ],
            ),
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
