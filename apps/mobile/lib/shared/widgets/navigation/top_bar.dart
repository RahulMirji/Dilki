import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The TopBar (T1 Standard) of the frames: 56 high under the status bar, a 48 x 48 back or
/// close target at x 12 with a 44 px frosted circle and a 24 px Navy icon at x 24, an optional
/// step progress centered at y 26, and an optional right action mirrored at x 330.
class FrnduTopBar extends StatelessWidget {
  const FrnduTopBar({super.key, this.leading, this.center, this.trailing, this.title, this.titleColor = AppColors.navy});

  final Widget? leading;

  /// Centered at y 26 (the step progress).
  final Widget? center;
  final Widget? trailing;

  /// The centered H4 title (18/700) on the baseline 34 of the bar, between the buttons.
  final String? title;
  final Color titleColor;

  static const height = 56.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          if (title != null)
            Positioned(
              left: 64,
              right: 64,
              top: 0,
              child: Center(
                child: BaselineBox(
                  baseline: 34,
                  style: AppText.h4,
                  child: FText(
                    title!,
                    style: AppText.h4,
                    color: titleColor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    align: TextAlign.center,
                  ),
                ),
              ),
            ),
          if (center != null) Positioned(left: 0, right: 0, top: 26, child: Center(child: center)),
          if (leading != null) Positioned(left: 12, top: 4, child: leading!),
          if (trailing != null) Positioned(right: 12, top: 4, child: trailing!),
        ],
      ),
    );
  }
}

/// The round icon button of the TopBar (back, close, right action): a 44 px frosted circle
/// with a 24 px Navy icon, or on a dark background ([onDark]) a White 18% circle with a White
/// icon. The touch target is 48 x 48.
class TopBarButton extends StatelessWidget {
  const TopBarButton({
    super.key,
    required this.glyph,
    required this.onTap,
    required this.semanticLabel,
    this.onDark = false,
  });

  final LucideGlyph glyph;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(
            children: [
              Positioned(
                left: 2,
                top: 2,
                width: 44,
                height: 44,
                child: onDark
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                      )
                    : const Glass(radius: 22),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: LucideIcon(glyph, color: onDark ? AppColors.white : AppColors.navy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The onboarding step bar: [total] bars of 20 x 5 with 6 px gaps; the current step is Blue.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total, this.semanticLabel});

  final int step;
  final int total;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= total; i++) ...[
          if (i > 1) const SizedBox(width: 6),
          Container(
            width: 20,
            height: 5,
            decoration: BoxDecoration(
              color: i == step ? AppColors.blue : AppColors.disabledButton,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        ],
      ],
    );
    return Semantics(label: semanticLabel, excludeSemantics: true, child: bars);
  }
}
