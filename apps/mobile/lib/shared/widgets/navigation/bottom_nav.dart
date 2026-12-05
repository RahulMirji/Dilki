import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart' show Tooltip, TooltipTriggerMode;
import 'package:flutter/widgets.dart';

/// One tab of [DilkiBottomNav].
class BottomNavItem {
  const BottomNavItem({required this.label, required this.glyph, this.badge, this.semanticsLabel});
  final String label;
  final LucideGlyph glyph;

  /// The badge text ("7", "99+"); null hides the badge.
  final String? badge;

  /// The screen reader label (for example with the unread count); [label] when null.
  final String? semanticsLabel;
}

/// A floating liquid-glass capsule shared by the user and host navigation.
///
/// The 68 px capsule retains its existing floating position and safe-area gap. One
/// clipped backdrop blur frosts the surface behind every tab. Each icon sits in a
/// glass circle; the selected circle lifts slightly and gains a primary-blue upper
/// arc. Tab names remain available to screen readers and through long-press tooltips.
class DilkiBottomNav extends StatefulWidget {
  const DilkiBottomNav({
    super.key,
    required this.items,
    required this.active,
    required this.onTap,
    this.pressed,
    this.dashboardStyle = false,
  });

  final List<BottomNavItem> items;

  /// Retains the host dashboard's existing 12 px horizontal inset.
  final bool dashboardStyle;
  final int active;
  final ValueChanged<int> onTap;

  /// A tab drawn pressed; tests use it to draw the pressed frame.
  final int? pressed;

  static const barHeight = 68.0;

  /// The bar's bottom edge above the screen's bottom for a bottom safe area [inset].
  static double bottomGap(double inset) => math.max(inset - 8, 12);

  /// The height the bar takes at the bottom of the screen (without the fade).
  static double occupiedHeight(double inset) => barHeight + bottomGap(inset);

  @override
  State<DilkiBottomNav> createState() => _DilkiBottomNavState();
}

class _DilkiBottomNavState extends State<DilkiBottomNav> {
  int? _down;

  @override
  Widget build(BuildContext context) {
    final gap = DilkiBottomNav.bottomGap(MediaQuery.paddingOf(context).bottom);
    final n = widget.items.length;
    final radius = BorderRadius.circular(DilkiBottomNav.barHeight / 2);
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideInset = widget.dashboardStyle ? 12.0 : 16.0;
        // Four user tabs occupy four of the five host-sized cells, centered on screen.
        final horizontalInset = n == 4 ? sideInset + (constraints.maxWidth - sideInset * 2) / 10 : sideInset;
        return Padding(
          padding: EdgeInsets.fromLTRB(horizontalInset, 0, horizontalInset, gap),
          child: SizedBox(
            height: DilkiBottomNav.barHeight,
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(color: AppColors.navy.withValues(alpha: 0.1), blurRadius: 22, offset: const Offset(0, 8)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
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
                                onDown: (down) => setState(() => _down = down ? i : null),
                                onTap: () => widget.onTap(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.active,
    required this.pressed,
    required this.onDown,
    required this.onTap,
  });

  final BottomNavItem item;
  final bool active;
  final bool pressed;
  final ValueChanged<bool> onDown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: active,
      label: item.semanticsLabel ?? item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        triggerMode: TooltipTriggerMode.longPress,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => onDown(true),
          onTapCancel: () => onDown(false),
          onTapUp: (_) => onDown(false),
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, c) {
              final cw = c.maxWidth;
              final diameter = math.min(cw - 8, 56.0);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: active ? 1 : 0),
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      builder: (context, selection, _) => Transform.translate(
                        offset: Offset(0, -2 * selection),
                        child: AnimatedScale(
                          scale: pressed ? 0.95 : 1,
                          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
                          curve: Curves.easeOutCubic,
                          child: SizedBox.square(
                            dimension: diameter,
                            child: CustomPaint(
                              painter: _GlassDiscPainter(selection),
                              child: Center(
                                child: LucideIcon(
                                  item.glyph,
                                  size: 24,
                                  color: Color.lerp(AppColors.slate, AppColors.blue, selection)!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (item.badge != null)
                    Positioned(right: math.max(3, (cw - diameter) / 2 - 4), top: 5, child: _Badge(item.badge!)),
                ],
              );
            },
          ),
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

class _BarPainter extends CustomPainter {
  const _BarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(size.height / 2));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.white.withValues(alpha: 0.76),
            AppColors.white.withValues(alpha: 0.52),
            AppColors.white.withValues(alpha: 0.66),
          ],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.white.withValues(alpha: 0.38), AppColors.white.withValues(alpha: 0.8)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) => false;
}

class _GlassDiscPainter extends CustomPainter {
  const _GlassDiscPainter(this.selection);
  final double selection;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    final center = rect.center;
    final radius = rect.width / 2;
    if (selection > 0) {
      canvas.drawCircle(
        center + const Offset(0, 4),
        radius - 1,
        Paint()
          ..color = AppColors.blue.withValues(alpha: 0.24 * selection)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.white.withValues(alpha: 0.48 + 0.4 * selection),
            AppColors.white.withValues(alpha: 0.12 + 0.56 * selection),
            AppColors.blueTint.withValues(alpha: 0.15 + 0.5 * selection),
          ],
        ).createShader(rect),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.white.withValues(alpha: 0.4), AppColors.white.withValues(alpha: 0.9)],
        ).createShader(rect),
    );
    if (selection > 0) {
      canvas.drawArc(
        rect,
        -5 * math.pi / 6,
        2 * math.pi / 3,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = AppColors.blue.withValues(alpha: selection),
      );
    }
  }

  @override
  bool shouldRepaint(_GlassDiscPainter oldDelegate) => selection != oldDelegate.selection;
}
