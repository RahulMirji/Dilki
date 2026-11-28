import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

enum BannerVariant { info, offline, warning, error, success, clock, lock, reason }

/// PersistentBanner (`banner()` in the design generator): frosted, radius 16, with the variant
/// tint at 70% on top; icon 20 at x 16, Notice Navy text from x 48; height
/// `max(44, lines x 19 + 24)`. An optional [actionLabel] (14/600 Blue) ends 16 px from the right
/// edge, on the baseline 5 px below the middle (`banner(..., action=)`).
class PersistentBanner extends StatelessWidget {
  const PersistentBanner({
    super.key,
    required this.message,
    this.variant = BannerVariant.info,
    this.glyph,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String message;
  final BannerVariant variant;
  final LucideGlyph? glyph;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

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
    final action = actionLabel;
    final banner = Semantics(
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
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 8 : 12),
              child: Row(
                children: [
                  LucideIcon(glyph ?? defaultGlyph, size: 20, color: iconColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FText(message, style: AppText.notice, color: AppColors.navy),
                  ),
                  // Room for the action, which is laid over the banner so its tap target can be 48 high.
                  if (action != null) SizedBox(width: _actionWidth(action)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (action == null) return banner;
    return Stack(
      children: [
        banner,
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          child: Semantics(
            button: true,
            label: action,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 16),
                child: Center(
                  child: FText(action, style: AppText.label, color: AppColors.blue),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The action label's width (14/600) plus the 12 px gap before it.
  static double _actionWidth(String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: AppText.label.textStyle()),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final w = painter.width + 12;
    painter.dispose();
    return w;
  }
}
