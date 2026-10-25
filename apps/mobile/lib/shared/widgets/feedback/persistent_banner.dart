import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

enum BannerVariant { info, offline, warning, error, success, clock, lock, reason }

/// PersistentBanner (`banner()` in the design generator): frosted, radius 16, with the variant
/// tint at 70% on top; icon 20 at x 16, Notice Navy text from x 48; height
/// `max(44, lines x 19 + 24)`.
class PersistentBanner extends StatelessWidget {
  const PersistentBanner({super.key, required this.message, this.variant = BannerVariant.info, this.glyph});

  final String message;
  final BannerVariant variant;
  final LucideGlyph? glyph;

  (Color bg, Color icon, LucideGlyph glyph) get _look => switch (variant) {
    BannerVariant.info => (AppColors.blueTint, AppColors.blue, LucideGlyph.info),
    BannerVariant.offline => (AppColors.blueTint, AppColors.blue, LucideGlyph.wifiOff),
    BannerVariant.warning => (AppColors.coralTint, AppColors.warning, LucideGlyph.alertTriangle),
    BannerVariant.error => (AppColors.coralTint, AppColors.error, LucideGlyph.alertCircle),
    BannerVariant.success => (AppColors.blueTint, AppColors.success, LucideGlyph.checkCircle),
    BannerVariant.clock => (AppColors.blueTint, AppColors.blue, LucideGlyph.clock),
    BannerVariant.lock => (AppColors.coralTint, AppColors.navy, LucideGlyph.lock),
    BannerVariant.reason => (AppColors.coralTint, AppColors.navy, LucideGlyph.info),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, iconColor, defaultGlyph) = _look;
    return Semantics(
      liveRegion: true,
      label: message,
      excludeSemantics: true,
      child: CustomPaint(
        painter: const GlassPainter(radius: 16, shadow: false),
        child: DecoratedBox(
          decoration: BoxDecoration(color: bg.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  LucideIcon(glyph ?? defaultGlyph, size: 20, color: iconColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FText(message, style: AppText.notice, color: AppColors.navy),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
