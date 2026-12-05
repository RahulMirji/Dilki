import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

enum DilkiChipState { unselected, selected, disabled }

/// A selectable chip (`chip()` in the design generator): 40 high, fully rounded, the label
/// 14/600 centered on the baseline 25 with 16 px on each side. Unselected and disabled are
/// frosted without a shadow (Navy or Disabled Text label); selected is the `g-blue` gradient with
/// the `gl-blue` glow and a White label.
///
/// The chip sits in a 48 px tall touch target (4 px above and below, the frames' 8 px row gap),
/// so lay chips out with [DilkiChipWrap].
class DilkiChip extends StatelessWidget {
  const DilkiChip({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.chipHeight = height,
    this.horizontalPadding = 16,
  });

  final String label;
  final DilkiChipState state;
  final VoidCallback onTap;

  /// [height], or 36 for the compact filter chips (`chips_wrap(..., h=36)`); the touch target
  /// grows to keep 48 px.
  final double chipHeight;
  final double horizontalPadding;

  static const double height = 40;

  /// Vertical touch padding on each side.
  static const double touchPadding = 4;

  @override
  Widget build(BuildContext context) {
    final selected = state == DilkiChipState.selected;
    final enabled = state != DilkiChipState.disabled;
    final color = switch (state) {
      DilkiChipState.selected => AppColors.white,
      DilkiChipState.unselected => AppColors.navy,
      DilkiChipState.disabled => AppColors.disabledText,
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
          padding: EdgeInsets.symmetric(vertical: touchPadding + (height - chipHeight) / 2),
          child: CustomPaint(
            painter: _ChipPainter(selected: selected),
            child: SizedBox(
              height: chipHeight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: BaselineBox(
                  // The label is on the baseline h / 2 + 5.
                  baseline: chipHeight / 2 + 5,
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
/// its bottom (the touch padding of [DilkiChip]).
class DilkiChipWrap extends StatelessWidget {
  const DilkiChipWrap({super.key, required this.children, this.chipHeight = DilkiChip.height});

  final List<DilkiChip> children;

  /// The [DilkiChip.chipHeight] of the children: rows stay `chipHeight + 8` apart while each
  /// chip keeps its 48 px touch target.
  final double chipHeight;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: chipHeight - DilkiChip.height, children: children);
}
