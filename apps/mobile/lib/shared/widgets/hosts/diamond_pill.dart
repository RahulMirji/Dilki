import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/diamond_icon.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// DiamondPill (`diamond_pill()` of the design generator): frosted, 40 high, gem 20 at x 14,
/// the already formatted [value] (14/600 Navy) from x 42 and, with [plus], a 28 px Blue Tint
/// circle with a plus 6 px from the right edge.
class DiamondPill extends StatelessWidget {
  const DiamondPill({
    super.key,
    required this.value,
    required this.semanticLabel,
    required this.onTap,
    this.plus = true,
    this.compact = false,
  });

  final String value;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool plus;

  /// Keeps the 40 px height with tighter padding around a bold balance and larger jewel.
  final bool compact;

  static double compactWidth(BuildContext context, String value, {bool plus = true}) {
    final measurement = TextPainter(
      text: TextSpan(
        text: value,
        style: AppText.button.textStyle(text: value, color: AppColors.navy),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = measurement.width + (plus ? 66 : 38);
    measurement.dispose();
    return width;
  }

  Widget _compactContent(BuildContext context) {
    final width = compactWidth(context, value, plus: plus);
    return SizedBox(
      width: width,
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            const DiamondIcon(size: 22),
            const SizedBox(width: 4),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: FText(value, style: AppText.button, color: AppColors.navy, maxLines: 1),
              ),
            ),
            if (plus) ...[
              const SizedBox(width: 4),
              const SizedBox.square(
                dimension: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                  child: Center(child: LucideIcon(LucideGlyph.plus, size: 16, color: AppColors.blue)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Glass(
          radius: 20,
          child: compact
              ? _compactContent(context)
              : SizedBox(
                  height: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(14, 10, 8, 0),
                        child: LucideIcon(LucideGlyph.gem, size: 20, color: AppColors.blue),
                      ),
                      BaselineBox(
                        baseline: 25,
                        style: AppText.label,
                        child: FText(value, style: AppText.label, color: AppColors.navy, maxLines: 1),
                      ),
                      if (plus) ...[
                        const SizedBox(width: 10),
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: SizedBox.square(
                            dimension: 28,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                              child: Center(child: LucideIcon(LucideGlyph.plus, size: 18, color: AppColors.blue)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ] else
                        const SizedBox(width: 14),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
