import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

enum FrnduChipState { unselected, selected, disabled }

/// A selectable chip (`chip()` in the design generator): 40 high, fully rounded, the label
/// 14/600 centered on the baseline 25 with 16 px on each side. Unselected and disabled are
/// frosted without a shadow (Navy or Disabled Text label); selected is the `g-blue` gradient with
/// the `gl-blue` glow and a White label.
///
/// The chip sits in a 48 px tall touch target (4 px above and below, the frames' 8 px row gap),
/// so lay chips out with [FrnduChipWrap].
class FrnduChip extends StatelessWidget {
  const FrnduChip({super.key, required this.label, required this.state, required this.onTap});

  final String label;
  final FrnduChipState state;
  final VoidCallback onTap;

  static const double height = 40;

  /// Vertical touch padding on each side.
  static const double touchPadding = 4;

  @override
  Widget build(BuildContext context) {
    final selected = state == FrnduChipState.selected;
    final enabled = state != FrnduChipState.disabled;
    final color = switch (state) {
      FrnduChipState.selected => AppColors.white,
      FrnduChipState.unselected => AppColors.navy,
      FrnduChipState.disabled => AppColors.disabledText,
    };
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: touchPadding),
          child: CustomPaint(
            painter: _ChipPainter(selected: selected),
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BaselineBox(
                  baseline: 25,
                  style: AppText.label,
                  child: FText(label, style: AppText.label, color: color, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter({required this.selected});

  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, size.height / 2);
    if (!selected) {
      paintGlass(canvas, rrect, shadow: false);
      return;
    }
    paintSvgShadow(canvas, rrect, AppShadows.glowBlue, alphaFrom: AppGradients.blue);
    canvas.drawRRect(rrect, Paint()..shader = AppGradients.blue.shader(rect));
  }

  @override
  bool shouldRepaint(_ChipPainter old) => old.selected != selected;
}

/// Chips wrapped into rows (`chips_wrap()`): 8 px between chips, rows 48 px apart (40 + 8).
/// The first row's chips start 4 px below the top of this widget, the last row's end 4 px above
/// its bottom (the touch padding of [FrnduChip]).
class FrnduChipWrap extends StatelessWidget {
  const FrnduChipWrap({super.key, required this.children});

  final List<FrnduChip> children;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: children);
}
