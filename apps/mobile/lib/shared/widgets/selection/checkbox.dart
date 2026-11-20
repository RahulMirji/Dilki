import 'package:dilki_mobile/core/theme/app_colors.dart';

import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// Checkbox (`checkbox()` in the design generator): a 24 px box with radius 8 in the middle of
/// a 48 x 48 touch area. Unchecked: White with a 1.5 px Placeholder border; checked: Blue
/// with a 16 px White check (2 px stroke). [onChanged] null makes it inert.
///
/// It reports itself to screen readers as a checkbox; give it the text it belongs to with
/// [semanticLabel], or put it in a `MergeSemantics` with that text.
///
/// [locked]: the unchecked box in Skeleton with a Disabled border and a 12 px Tertiary lock
/// (11A until the guidelines are done). [highlight]: the 48 px touch area tinted Blue Tint
/// (radius 12), the short highlight when the box unlocks.
class DilkiCheckbox extends StatelessWidget {
  const DilkiCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
    this.semanticLabel,
    this.locked = false,
    this.highlight = false,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final bool locked;
  final bool highlight;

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
        child: DecoratedBox(
          decoration: highlight
              ? const BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.all(Radius.circular(12)))
              : const BoxDecoration(),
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
                    : locked
                    ? const CustomPaint(
                        painter: _UncheckedPainter(fill: AppColors.skeleton, border: AppColors.disabledButton),
                        child: Center(child: LucideIcon(LucideGlyph.lock, size: 12, color: AppColors.tertiary)),
                      )
                    : const CustomPaint(painter: _UncheckedPainter()),
              ),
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
  const _UncheckedPainter({this.fill = AppColors.white, this.border = AppColors.placeholder});

  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(const Rect.fromLTWH(0.75, 0.75, 22.5, 22.5), 8);
    canvas.drawRRect(rrect, Paint()..color = fill);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_UncheckedPainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.border != border;
}
