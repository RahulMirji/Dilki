import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/art/art_spec.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

enum OptionCardState { unselected, selected, disabled }

/// The option card of the frames (`option_card()` in the design generator): full width
/// (342 in the frames), [height] high, radius 20.
///
/// The 56 px [leading] circle sits 16 px from the left edge. The title (16/700, on the
/// baseline 18 of a 24 px line) and the optional [description] (Notice, 200 wide, 2 px below
/// that line) start 88 px from the left edge. A [FrnduRadio] is centered 24 px from the right
/// edge. All three are centered on the card's height; text that needs more room (large text
/// scale, longer translations) makes the card taller, keeping 8 px above and below.
///
/// Unselected: frosted glass with the card shadow. Selected: Blue Tint at 90% with a 1.5 px
/// Blue border and the card shadow. Disabled: White at 40% with the glass rim and no shadow,
/// Disabled Text, no radio.
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.title,
    required this.leading,
    this.description,
    this.state = OptionCardState.unselected,
    this.height = 72,
    this.onTap,
  });

  final String title;
  final String? description;

  /// 56 x 56: an [OptionIconCircle] or an [OptionArt].
  final Widget leading;
  final OptionCardState state;
  final double height;

  /// Null makes the card inert (disabled, or a choice that can no longer change).
  final VoidCallback? onTap;

  static final _titleStyle = AppText.h4.copyWith(size: 16);

  @override
  Widget build(BuildContext context) {
    final disabled = state == OptionCardState.disabled;
    final selected = state == OptionCardState.selected;
    final textColor = disabled ? AppColors.disabledText : null;
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 24,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 18 - _titleStyle.baselineInLine,
                child: FText(title, style: _titleStyle, color: textColor, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
        if (description != null)
          Transform.translate(
            offset: const Offset(0, 2),
            child: FText(description!, style: AppText.notice, color: textColor),
          ),
      ],
    );

    return Semantics(
      label: description == null ? title : '$title\n$description',
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: !disabled,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _OptionCardPainter(state),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      heightFactor: 1,
                      child: SizedBox(width: 200, child: texts),
                    ),
                  ),
                  if (!disabled) FrnduRadio(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionCardPainter extends CustomPainter {
  const _OptionCardPainter(this.state);

  final OptionCardState state;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    switch (state) {
      case OptionCardState.unselected:
        paintGlass(canvas, svgRRect(bounds, 20));
      case OptionCardState.disabled:
        paintGlass(canvas, svgRRect(bounds, 20), shadow: false, opacity: 0.4);
      case OptionCardState.selected:
        // The 1.5 px border is drawn inside the card bounds (x + 0.75, w - 1.5); the shadow
        // follows the whole shape, mostly the 90% fill.
        paintSvgShadow(canvas, svgRRect(bounds, 20.75), AppShadows.card, alpha: 0.9);
        final inner = svgRRect(bounds.deflate(0.75), 20);
        canvas.drawRRect(inner, Paint()..color = AppColors.blueTint.withValues(alpha: 0.9));
        canvas.drawRRect(
          inner,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = AppColors.blue,
        );
    }
  }

  @override
  bool shouldRepaint(_OptionCardPainter old) => old.state != state;
}

/// The radio of the option cards (`radio()`): a 22 px circle, White at 85% with a 2 px border
/// (Blue when [selected], Disabled Text otherwise) and a 12 px Blue dot when [selected].
/// Decorative: the card carries the semantics.
class FrnduRadio extends StatelessWidget {
  const FrnduRadio({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(dimension: 24, child: CustomPaint(painter: _RadioPainter(selected))),
    );
  }
}

class _RadioPainter extends CustomPainter {
  const _RadioPainter(this.selected);

  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 11, Paint()..color = AppColors.white.withValues(alpha: 0.85));
    canvas.drawCircle(
      c,
      11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = selected ? AppColors.blue : AppColors.disabledText,
    );
    if (selected) canvas.drawCircle(c, 6, Paint()..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(_RadioPainter old) => old.selected != selected;
}

/// The icon circle of an option card (`icon_circle()`): 56 px in [background] with a 24 px
/// [glyph]. On a [selected] card a Blue Tint circle is drawn White, as `option_card()` does.
class OptionIconCircle extends StatelessWidget {
  const OptionIconCircle(
    this.glyph, {
    super.key,
    this.background = AppColors.blueTint,
    this.color = AppColors.blue,
    this.selected = false,
  });

  final LucideGlyph glyph;
  final Color background;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected && background == AppColors.blueTint ? AppColors.white : background,
        shape: BoxShape.circle,
      ),
      child: LucideIcon(glyph, color: color),
    );
  }
}

/// An exported 56 px portrait (`face_circle()`; the art includes its tint circle) placed by
/// its anchor, the circle centre.
class OptionArt extends StatelessWidget {
  const OptionArt(this.spec, {super.key});

  final ArtSpec spec;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [Positioned(left: 28 + spec.dx, top: 28 + spec.dy, child: ArtImage(spec))],
      ),
    );
  }
}
