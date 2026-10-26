import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_fonts.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// One row of the side drawer menu.
class DrawerItem {
  const DrawerItem({required this.label, required this.glyph, required this.onTap});
  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
}

/// Width of the drawer panel: 75% of the screen (292 of 390).
double sideDrawerWidth(double screenWidth) => (screenWidth * 0.75).roundToDouble();

/// The side drawer over its screen (`drawer()` in the design generator, 00.1).
///
/// [progress] runs 0 (closed) to 1 (open): the Navy scrim fades in to 40% and the panel
/// slides in from the left. The panel: Cream with the `sh-lg` shadow and two blurred clouds,
/// the [header] (from 9 px below the status bar), a Border divider, the scrolling [groups]
/// (8 px top padding, Border dividers between groups), a Card Border line, the pinned
/// [logOut] row 13 px below it and the [version] caption.
class SideDrawer extends StatelessWidget {
  const SideDrawer({
    super.key,
    required this.progress,
    required this.header,
    required this.groups,
    required this.logOut,
    required this.version,
    required this.closeLabel,
    required this.onClose,
    this.toast,
    this.pressed,
    this.scrollController,
  });

  final double progress;
  final Widget header;
  final List<List<DrawerItem>> groups;
  final DrawerItem logOut;
  final String? version;
  final String closeLabel;
  final VoidCallback onClose;

  /// A toast over the drawer ("ID copied"), 88 px above the bottom safe area.
  final String? toast;

  /// The label of a row drawn pressed (tests draw the pressed frame with it).
  final String? pressed;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final w = sideDrawerWidth(size.width);
    final offset = (1 - progress) * w;
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: closeLabel,
            onTap: onClose,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: ColoredBox(color: AppColors.navy.withValues(alpha: 0.4 * progress)),
            ),
          ),
        ),
        Positioned(
          left: -offset,
          top: 0,
          bottom: 0,
          width: w,
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            child: CustomPaint(
              painter: const _PanelPainter(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: pad.top + 9),
                  header,
                  const SizedBox(height: 11),
                  const ColoredBox(color: AppColors.border, child: SizedBox(height: 1)),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var g = 0; g < groups.length; g++) ...[
                            for (final item in groups[g]) DrawerRow(item: item, pressed: item.label == pressed),
                            if (g < groups.length - 1)
                              const Padding(
                                padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
                                child: ColoredBox(color: AppColors.border, child: SizedBox(height: 1)),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const ColoredBox(color: AppColors.cardBorder, child: SizedBox(height: 1)),
                  const SizedBox(height: 13),
                  DrawerRow(item: logOut, pressed: logOut.label == pressed),
                  // Caption 12/500 on the baseline 26 below the row (line top 13.64).
                  SizedBox(
                    height: 31.64,
                    child: version == null
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(left: 24, top: 13.64),
                            child: FText(version!, style: AppText.caption, maxLines: 1),
                          ),
                  ),
                  SizedBox(height: pad.bottom + 18.36),
                ],
              ),
            ),
          ),
        ),
        if (toast != null)
          Positioned(
            left: 24,
            right: 24,
            bottom: pad.bottom + 88,
            child: FrnduToast(message: toast!),
          ),
      ],
    );
  }
}

/// A drawer row (`menu_row()` with x 0, pad 24, no chevron): 24 px icon at x 24, Body
/// Medium label at x 60. One line: 56 high, baseline 33. A label that needs two lines in the
/// row's 192 px makes the row 64 high, the two lines centered (Hindi-Labels). Pressed: Blue Tint.
class DrawerRow extends StatefulWidget {
  const DrawerRow({super.key, required this.item, this.pressed = false});
  final DrawerItem item;
  final bool pressed;

  @override
  State<DrawerRow> createState() => _DrawerRowState();
}

class _DrawerRowState extends State<DrawerRow> {
  bool _down = false;

  bool _wraps(BuildContext context) {
    final style = AppText.bodyMedium;
    final painter = TextPainter(
      text: TextSpan(
        text: widget.item.label,
        style: style.textStyle(devanagari: containsDevanagari(widget.item.label)),
      ),
      strutStyle: style.strut,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: 192);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines > 1;
  }

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final wraps = _wraps(context);
    final label = FText(item.label, style: AppText.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis);
    return Semantics(
      button: true,
      label: item.label,
      onTap: item.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: item.onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: widget.pressed || _down ? AppColors.blueTint : null),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: wraps ? 64 : 56),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 24),
                Padding(
                  padding: EdgeInsets.only(top: wraps ? 20 : 16),
                  child: LucideIcon(item.glyph, size: 24, color: AppColors.navy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  // Devanagari labels sit in a two-line slot at the top (h - 44) / 2, as the
                  // frames draw translated labels (Hindi-Labels), wrapped or not.
                  child: wraps || containsDevanagari(item.label)
                      ? Padding(padding: EdgeInsets.fromLTRB(0, wraps ? 10 : 6, 24, wraps ? 10 : 6), child: label)
                      : Padding(
                          padding: const EdgeInsets.only(right: 24),
                          child: SizedBox(
                            height: 56,
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: BaselineBox(baseline: 33, style: AppText.bodyMedium, child: label),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The drawer's account card: frosted glass 12 px in from the panel sides, radius 24, 236
/// high; inside it the 72 px avatar, the H3 nickname, the ID caption with its copy button,
/// the [pill] and the Edit profile link (child positions from `drawer()`).
class DrawerAccountCard extends StatelessWidget {
  const DrawerAccountCard({
    super.key,
    required this.avatar,
    required this.onAvatar,
    required this.avatarLabel,
    required this.name,
    required this.idLabel,
    required this.copyLabel,
    required this.onCopy,
    required this.pill,
    required this.pillRight,
    required this.editLabel,
    required this.onEdit,
  });

  final Widget avatar;
  final VoidCallback? onAvatar;
  final String avatarLabel;

  /// The nickname; null while loading (a skeleton bar is drawn by the caller in [avatar]'s place).
  final Widget name;
  final Widget idLabel;
  final String copyLabel;
  final VoidCallback? onCopy;
  final Widget? pill;

  /// The pill's right edge from the card's left edge.
  final double pillRight;
  final String editLabel;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: 236,
        child: CustomPaint(
          painter: const _CardPainter(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 12,
                top: 15,
                child: Semantics(
                  button: true,
                  label: avatarLabel,
                  onTap: onAvatar,
                  child: GestureDetector(onTap: onAvatar, child: avatar),
                ),
              ),
              // H3 on the baseline 177 (card top 56).
              Positioned(left: 12, right: 12, top: 121 - AppText.h3.baselineInLine, child: name),
              Positioned(
                left: 12,
                top: 144 - AppText.caption.baselineInLine,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    idLabel,
                    Semantics(
                      button: true,
                      label: copyLabel,
                      onTap: onCopy,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onCopy,
                        // 44 hit area; the 16 px icon 8 px after the text, 131 from the card top.
                        child: Transform.translate(
                          offset: const Offset(-4, -10.64),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Padding(
                              padding: EdgeInsets.only(left: 12, top: 10),
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: LucideIcon(LucideGlyph.copy, size: 16, color: AppColors.slate),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (pill != null)
                Positioned(
                  left: 0,
                  width: pillRight,
                  top: 163,
                  child: Align(alignment: Alignment.centerRight, child: pill),
                ),
              Positioned(
                left: 12,
                top: 231 - AppText.label.baselineInLine,
                child: Semantics(
                  button: true,
                  label: editLabel,
                  onTap: onEdit,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onEdit,
                    child: FText(editLabel, style: AppText.label, color: AppColors.blue),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// DiamondPill (frosted, 40 high): gem 20 at 14, the 14/600 label at 42, and with [plus] a
/// 28 px Blue Tint circle with a Blue plus 6 px from the right edge.
class DiamondPill extends StatelessWidget {
  const DiamondPill({super.key, required this.label, required this.plus, required this.onTap, this.semanticsLabel});
  final String label;
  final bool plus;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel ?? label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: const _PillPainter(),
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 14),
                const LucideIcon(LucideGlyph.gem, size: 20, color: AppColors.blue),
                const SizedBox(width: 8),
                SizedBox(
                  height: 40,
                  child: BaselineBox(
                    baseline: 25,
                    style: AppText.label,
                    child: FText(label, style: AppText.label, maxLines: 1),
                  ),
                ),
                if (plus) ...[
                  const SizedBox(width: 10),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: const LucideIcon(LucideGlyph.plus, size: 18, color: AppColors.blue),
                  ),
                  const SizedBox(width: 6),
                ] else
                  const SizedBox(width: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillPainter extends CustomPainter {
  const _PillPainter();
  @override
  void paint(Canvas canvas, Size size) => paintGlass(canvas, svgRRect(Offset.zero & size, size.height / 2));
  @override
  bool shouldRepaint(_PillPainter oldDelegate) => false;
}

class _CardPainter extends CustomPainter {
  const _CardPainter();
  @override
  void paint(Canvas canvas, Size size) => paintGlass(canvas, svgRRect(Offset.zero & size, 24));
  @override
  bool shouldRepaint(_CardPainter oldDelegate) => false;
}

/// Cream panel with the `sh-lg` shadow, and the clipped blurred clouds: Blue ellipse at
/// (240, 40) 140 x 130 at 36%, Coral ellipse at (20, 820) 120 x 110 at 24.5%. The Coral
/// cloud keeps its distance from the bottom edge.
class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    paintSvgShadow(canvas, RRect.fromRectAndRadius(rect, Radius.zero), AppShadows.large);
    canvas.drawRect(rect, Paint()..color = AppColors.cream);
    canvas.save();
    canvas.clipRect(rect);
    canvas.saveLayer(
      rect.inflate(90),
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: AppShadows.blurXl,
          sigmaY: AppShadows.blurXl,
          tileMode: TileMode.decal,
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(240, 40), width: 280, height: 260),
      Paint()..color = AppColors.blue.withValues(alpha: 0.36),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(20, size.height - 24), width: 240, height: 220),
      Paint()..color = AppColors.coral.withValues(alpha: 0.245),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) => false;
}
