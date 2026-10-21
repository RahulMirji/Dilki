import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../icons/lucide_icon.dart';
import '../surfaces/glass.dart';

/// The TopBar (T1 Standard) of the frames: 56 high under the status bar, a 48 x 48 back or
/// close target at x 12 with a 44 px frosted circle and a 24 px Navy icon at x 24, an optional
/// step progress centered at y 26, and an optional right action mirrored at x 330.
class FrnduTopBar extends StatelessWidget {
  const FrnduTopBar({super.key, this.leading, this.center, this.trailing});

  final Widget? leading;
  final Widget? center;
  final Widget? trailing;

  static const height = 56.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          if (center != null) Positioned(left: 0, right: 0, top: 26, child: Center(child: center)),
          if (leading != null) Positioned(left: 12, top: 4, child: leading!),
          if (trailing != null) Positioned(right: 12, top: 4, child: trailing!),
        ],
      ),
    );
  }
}

/// The round frosted icon button of the TopBar (back, close, right action).
class TopBarButton extends StatelessWidget {
  const TopBarButton({super.key, required this.glyph, required this.onTap, required this.semanticLabel});

  final LucideGlyph glyph;
  final VoidCallback? onTap;
  final String semanticLabel;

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
              const Positioned(left: 2, top: 2, width: 44, height: 44, child: Glass(radius: 22)),
              Positioned(left: 12, top: 12, child: LucideIcon(glyph, color: AppColors.navy)),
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
