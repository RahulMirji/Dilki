import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

/// Checkbox (`checkbox()` in the design generator): a 24 px box with radius 8 in the middle of
/// a 48 x 48 touch area. Unchecked: White with a 1.5 px Placeholder border; checked: Blue
/// with a 16 px White check (2 px stroke). [onChanged] null makes it inert.
///
/// It reports itself to screen readers as a checkbox; give it the text it belongs to with
/// [semanticLabel], or put it in a `MergeSemantics` with that text.
class FrnduCheckbox extends StatelessWidget {
  const FrnduCheckbox({super.key, required this.checked, required this.onChanged, this.semanticLabel});

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  static const size = 48.0;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Semantics(
      checked: checked,
      enabled: onChanged != null,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged(!checked),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: SizedBox.square(
              dimension: 24,
              child: checked
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Center(child: LucideIcon(LucideGlyph.check, size: 16, color: AppColors.white)),
                    )
                  : const CustomPaint(painter: _UncheckedPainter()),
            ),
          ),
        ),
      ),
    );
  }
}

/// The unchecked box: the frame draws it 0.75 px inside the 24 px square (22.5 wide) so the
/// 1.5 px border stays within it.
class _UncheckedPainter extends CustomPainter {
  const _UncheckedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(const Rect.fromLTWH(0.75, 0.75, 22.5, 22.5), 8);
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.placeholder,
    );
  }

  @override
  bool shouldRepaint(_UncheckedPainter oldDelegate) => false;
}
