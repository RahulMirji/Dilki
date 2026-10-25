import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// `pill()` of the design generator: [height] high (default 32), fully rounded, 12 px side
/// padding, an optional 18 px icon then 6 px, and a 14/600 label on the baseline
/// `height / 2 + 5`. The width follows the label.
class FrnduPill extends StatelessWidget {
  const FrnduPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.glyph,
    this.height = 32,
    this.opacity = 1,
  });

  final String label;
  final Color background;
  final Color foreground;
  final LucideGlyph? glyph;
  final double height;

  /// Opacity of the background only (the generator's `op`).
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background.withValues(alpha: background.a * opacity),
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (glyph != null) ...[
            Padding(
              padding: EdgeInsets.only(top: (height - 18) / 2),
              child: LucideIcon(glyph!, size: 18, color: foreground),
            ),
            const SizedBox(width: 6),
          ],
          BaselineBox(
            baseline: height / 2 + 5,
            style: AppText.label,
            child: FText(label, style: AppText.label, color: foreground, maxLines: 1),
          ),
        ],
      ),
    );
  }
}
