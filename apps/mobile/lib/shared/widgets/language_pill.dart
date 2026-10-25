import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The language pill of 01 (`lang_pill()`): 40 high, White with a 1 px Border, globe 24 at
/// x 14, the current language 14/600 from x 46 on the baseline 25, chevron 16 right after the
/// label and 14 px padding on the right.
class LanguagePill extends StatelessWidget {
  const LanguagePill({super.key, required this.label, required this.onTap, required this.semanticLabel});

  final String label;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      value: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          // DecoratedBox, not Container: a Container would inset its child by the border width.
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, strokeAlign: BorderSide.strokeAlignCenter),
            ),
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LucideIcon(LucideGlyph.globe, color: AppColors.navy),
                    ),
                    const SizedBox(width: 8),
                    BaselineBox(
                      baseline: 25,
                      style: AppText.label,
                      child: FText(label, style: AppText.label, maxLines: 1),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LucideIcon(LucideGlyph.chevronDown, size: 16, color: AppColors.slate),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
