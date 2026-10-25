import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The looks of the StatusPill: `PILL_KINDS` of the design generator (`_gen/lib2.py`),
/// named by what they mean. The comments list the generator labels that use each look.
enum StatusPillKind {
  /// Pending, Processing, Submitted, and any label the generator does not list.
  info(AppColors.blueTint, AppColors.blue),

  /// In review.
  review(AppColors.creamSurface, AppColors.navy, AppColors.warning),

  /// Not started, Refunded.
  neutral(AppColors.cardBorder, AppColors.slate),

  /// Completed, Verified, Success.
  success(AppColors.white, AppColors.success, AppColors.success),

  /// Failed, Rejected.
  failed(AppColors.coralTint, AppColors.error),

  /// Action needed, Warning, Suspended.
  warning(AppColors.white, AppColors.navy, AppColors.warning),

  /// Permanently banned, Final warning.
  critical(AppColors.white, AppColors.error, AppColors.error);

  const StatusPillKind(this.background, this.foreground, [this.border]);

  final Color background;
  final Color foreground;

  /// Drawn as a 1.5 px stroke centered on the pill edge, as SVG strokes are.
  final Color? border;
}

/// StatusPill (`status_pill()` of the design generator): [height] high (24 by default),
/// fully rounded, 10 px side padding, a 12/600 label on the baseline `height / 2 + 4`.
/// The width follows the label.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, this.kind = StatusPillKind.info, this.height = 24});

  final String label;
  final StatusPillKind kind;
  final double height;

  static final FStyle _style = AppText.caption.copyWith(weight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final border = kind.border;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kind.background,
        borderRadius: BorderRadius.circular(height / 2),
        border: border == null
            ? null
            : Border.all(color: border, width: 1.5, strokeAlign: BorderSide.strokeAlignCenter),
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: BaselineBox(
            baseline: height / 2 + 4,
            style: _style,
            child: FText(label, style: _style, color: kind.foreground, maxLines: 1),
          ),
        ),
      ),
    );
  }
}
