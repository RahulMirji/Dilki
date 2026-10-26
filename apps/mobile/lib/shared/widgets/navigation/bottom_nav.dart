import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// One tab of [FrnduBottomNav].
class BottomNavItem {
  const BottomNavItem({required this.label, required this.glyph, this.badge, this.semanticsLabel});
  final String label;
  final LucideGlyph glyph;

  /// The badge text ("7", "99+"); null hides the badge.
  final String? badge;

  /// The screen reader label (for example with the unread count); [label] when null.
  final String? semanticsLabel;
}

/// The floating frosted tab bar of the frames (`_bar()` in the design generator).
///
/// Laid out at the bottom of its parent: a 56 px Cream fade above the bar, then the pill
/// (16 px side margins, 68 high, radius 34: Cream 60% under White 80% glass with `sh-card`)
/// whose bottom sits 8 px inside the bottom safe area. Each tab: the active tab's Blue Tint
/// pill (`min(cell - 8, 72)` x 56, radius 22), the 24 px icon 12 px from the top and the
/// 12/600 label (11/600 with five tabs) on the baseline 53, Blue when active, else Tertiary.
class FrnduBottomNav extends StatefulWidget {
  const FrnduBottomNav({super.key, required this.items, required this.active, required this.onTap, this.pressed});

  final List<BottomNavItem> items;
  final int active;
  final ValueChanged<int> onTap;

  /// A tab drawn pressed (its pill at 60%); tests use it to draw the pressed frame.
  final int? pressed;

  static const barHeight = 68.0;
  static const fadeHeight = 56.0;

  /// The bar's bottom edge above the screen's bottom for a bottom safe area [inset].
  static double bottomGap(double inset) => math.max(inset - 8, 12);

  /// The height the bar takes at the bottom of the screen (without the fade).
  static double occupiedHeight(double inset) => barHeight + bottomGap(inset);

  @override
  State<FrnduBottomNav> createState() => _FrnduBottomNavState();
}

class _FrnduBottomNavState extends State<FrnduBottomNav> {
  int? _down;

  @override
  Widget build(BuildContext context) {
    final gap = FrnduBottomNav.bottomGap(MediaQuery.paddingOf(context).bottom);
    final n = widget.items.length;
    final labelStyle = FStyle(size: n > 4 ? 11 : 12, weight: FontWeight.w600, lineHeight: 16);
    return SizedBox(
      height: FrnduBottomNav.fadeHeight + FrnduBottomNav.barHeight + gap,
      child: Stack(
        children: [
          // Cream fade under the floating bar (g-fade), from 56 px above the bar to the bottom.
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _FadePainter())),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: gap,
            height: FrnduBottomNav.barHeight,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: const _BarPainter(),
                child: Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: _Tab(
                          item: widget.items[i],
                          active: i == widget.active,
                          pressed: widget.pressed == i || _down == i,
                          labelStyle: labelStyle,
                          onDown: (down) => setState(() => _down = down ? i : null),
                          onTap: () => widget.onTap(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.active,
    required this.pressed,
    required this.labelStyle,
    required this.onDown,
    required this.onTap,
  });

  final BottomNavItem item;
  final bool active;
  final bool pressed;
  final FStyle labelStyle;
  final ValueChanged<bool> onDown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.blue : AppColors.tertiary;
    return Semantics(
      button: true,
      selected: active,
      label: item.semanticsLabel ?? item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onDown(true),
        onTapCancel: () => onDown(false),
        onTapUp: (_) => onDown(false),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) {
            final cw = c.maxWidth;
            final pw = math.min(cw - 8, 72.0);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (active || pressed)
                  Positioned(
                    left: (cw - pw) / 2,
                    top: 6,
                    width: pw,
                    height: 56,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.blueTint.withValues(alpha: active ? 1 : 0.6),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                Positioned(
                  left: cw / 2 - 12,
                  top: 12,
                  child: LucideIcon(item.glyph, size: 24, color: color),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: BaselineBox(
                    baseline: 53,
                    style: labelStyle,
                    child: FText(
                      item.label,
                      style: labelStyle,
                      color: color,
                      align: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (item.badge != null) Positioned(left: cw / 2 + 6, top: 7, child: _Badge(item.badge!)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Coral count badge: 16 high, at least 16 wide, 5 px side padding, 1.5 px White stroke,
/// 12/600 White text on the baseline 12.
class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;

  static const _style = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16, color: AppColors.white);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: AppColors.coral,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.white, width: 1.5, strokeAlign: BorderSide.strokeAlignCenter),
      ),
      child: BaselineBox(
        baseline: 12,
        style: _style,
        child: FText(text, style: _style, align: TextAlign.center, maxLines: 1),
      ),
    );
  }
}

class _FadePainter extends CustomPainter {
  const _FadePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = AppGradients.fade.shader(rect));
  }

  @override
  bool shouldRepaint(_FadePainter oldDelegate) => false;
}

class _BarPainter extends CustomPainter {
  const _BarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = svgRRect(Offset.zero & size, size.height / 2);
    canvas.drawRRect(rrect, Paint()..color = AppColors.cream.withValues(alpha: 0.6));
    paintGlass(canvas, rrect, opacity: 0.8);
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) => false;
}
