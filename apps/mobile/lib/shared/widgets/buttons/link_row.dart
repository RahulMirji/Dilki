import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// A text link in a 44 px touch row, label 14/600 centered on the baseline 27 (`link_row()`).
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, required this.onTap, this.color = AppColors.blue});

  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          width: double.infinity,
          child: Align(
            alignment: Alignment.topCenter,
            child: BaselineBox(
              baseline: 27,
              style: AppText.label,
              child: FText(label, style: AppText.label, color: color, maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}
