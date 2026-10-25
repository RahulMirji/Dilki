import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The bottom action area of the frames (`action_area()` in the design generator): the
/// [children] (buttons 56 high, link rows 44, notes, an [UploadProgress]) stacked with 12 px
/// gaps, 24 px side margins, the last one ending 16 px above the home indicator.
///
/// [cover] paints a solid band from 24 px above the first child to the bottom of the
/// screen, for screens whose content scrolls under the actions.
class ActionArea extends StatelessWidget {
  const ActionArea({super.key, required this.children, this.cover});

  final List<Widget> children;
  final Color? cover;

  static const double gap = 12;
  static const double bottomGap = 16;

  @override
  Widget build(BuildContext context) {
    final column = Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.paddingOf(context).bottom + bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: gap), children[i]],
        ],
      ),
    );
    if (cover == null) return column;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(left: 0, right: 0, top: -24, bottom: 0, child: ColoredBox(color: cover!)),
        column,
      ],
    );
  }
}

/// The upload progress item of the action area: a 14/600 Navy label centered on a 20 px
/// line, 8 px gap, then an 8 px bar (radius 4) in Border with the done part in Blue.
class UploadProgress extends StatelessWidget {
  const UploadProgress({super.key, required this.label, required this.fraction});

  final String label;

  /// 0 to 1, from the upload's real progress.
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final f = fraction.clamp(0.0, 1.0);
    return Semantics(
      label: label,
      value: '${(f * 100).round()}%',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 20,
            child: Align(
              alignment: Alignment.topCenter,
              child: BaselineBox(
                baseline: 15,
                style: AppText.label,
                child: FText(label, style: AppText.label, maxLines: 1),
              ),
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) => SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: (c.maxWidth * f).roundToDouble(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
