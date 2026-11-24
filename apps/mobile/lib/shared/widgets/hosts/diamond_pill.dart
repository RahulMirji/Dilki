import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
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
  });

  final String value;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool plus;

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
          child: SizedBox(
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
