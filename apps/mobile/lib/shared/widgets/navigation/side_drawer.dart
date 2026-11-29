import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// One row of the side drawer menu.
class DrawerItem {
  const DrawerItem({required this.label, required this.glyph, required this.onTap, this.value});
  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final String? value;
}

/// A phone drawer leaves a visible scrim; larger screens cap the panel at 360 px.
double sideDrawerWidth(double screenWidth) => (screenWidth * 0.86).clamp(0.0, 360.0).roundToDouble();

/// Shared user/host drawer with the existing dashboard canvas and glass surfaces.
/// The footer sits at the bottom when content fits. The entire drawer scrolls when
/// compact screens or enlarged text need more room, keeping every action reachable.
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
    this.dashboardBackground = false,
  });

  static const logoutKey = ValueKey('drawer-logout');
  final double progress;
  final Widget header;
  final List<List<DrawerItem>> groups;
  final DrawerItem logOut;
  final String? version;
  final String closeLabel;
  final VoidCallback onClose;

  /// A toast over the drawer, 88 px above the bottom safe area.
  final String? toast;

  /// The label of a row drawn pressed (tests draw the pressed frame with it).
  final String? pressed;
  final ScrollController? scrollController;
  final bool dashboardBackground;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final pad = MediaQuery.paddingOf(context);
      final width = sideDrawerWidth(size.width);
      final panelLeft = -(1 - progress) * width;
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
            left: panelLeft,
            top: 0,
            bottom: 0,
            width: width,
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              child: CustomPaint(
                painter: _PanelPainter(viewport: size, panelLeft: panelLeft, dashboard: dashboardBackground),
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      controller: scrollController,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  header,
                                  const SizedBox(height: 16),
                                  for (var group = 0; group < groups.length; group++) ...[
                                    for (final item in groups[group])
                                      DrawerRow(item: item, pressed: item.label == pressed),
                                    if (group < groups.length - 1)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                        child: ColoredBox(
                                          color: HostDashboardColors.divider,
                                          child: SizedBox(height: 1),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    DrawerRow(
                                      key: logoutKey,
                                      item: logOut,
                                      destructive: true,
                                      pressed: logOut.label == pressed,
                                    ),
                                    if (version != null) ...[
                                      const SizedBox(height: 8),
                                      FText(version!, style: ProfileText.caption, align: TextAlign.center),
                                    ],
                                  ],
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
            ),
          ),
          if (toast != null)
            Positioned(
              left: 16,
              width: width - 32,
              bottom: pad.bottom + 88,
              child: DilkiToast(message: toast!),
            ),
        ],
      );
    },
  );
}

/// Content-sized, accessible menu row with the app's icon tiles and trailing values.
class DrawerRow extends StatefulWidget {
  const DrawerRow({super.key, required this.item, this.pressed = false, this.destructive = false});
  final DrawerItem item;
  final bool pressed;
  final bool destructive;

  @override
  State<DrawerRow> createState() => _DrawerRowState();
}

class _DrawerRowState extends State<DrawerRow> {
  bool _down = false;

  void _set(bool value) => setState(() => _down = value);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final destructive = widget.destructive;
    final color = destructive ? AppColors.coral : HostDashboardColors.ink;
    return Semantics(
      button: true,
      label: [item.label, ?item.value].join(', '),
      onTap: item.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: item.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: destructive
                ? AppColors.coralTint
                : widget.pressed || _down
                ? AppColors.blueTint
                : null,
            borderRadius: BorderRadius.circular(16),
            border: destructive ? Border.all(color: AppColors.white.withValues(alpha: 0.8)) : null,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                if (destructive)
                  SizedBox.square(
                    dimension: 36,
                    child: Center(child: LucideIcon(item.glyph, color: color, size: 22)),
                  )
                else
                  ProfileIconTile(item.glyph, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: FText(item.label, style: AppText.button, color: color),
                ),
                if (item.value != null) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.38),
                    child: FText(item.value!, style: ProfileText.caption, align: TextAlign.end),
                  ),
                ],
                if (!destructive) ...[
                  const SizedBox(width: 8),
                  const LucideIcon(LucideGlyph.chevronRight, size: 18, color: HostDashboardColors.slate),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clip the page's full-screen canvas into the panel without moving its artwork.
class _PanelPainter extends CustomPainter {
  const _PanelPainter({required this.viewport, required this.panelLeft, required this.dashboard});

  final Size viewport;
  final double panelLeft;
  final bool dashboard;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    paintSvgShadow(canvas, RRect.fromRectAndRadius(rect, Radius.zero), AppShadows.large);
    canvas.save();
    canvas.clipRect(rect);
    // Cancel the panel's slide so both sides of its edge use the same coordinates.
    canvas.translate(-panelLeft, 0);
    if (dashboard) {
      const DashboardCloudPainter().paint(canvas, viewport);
    } else {
      const CloudPainter().paint(canvas, viewport);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) =>
      oldDelegate.viewport != viewport || oldDelegate.panelLeft != panelLeft || oldDelegate.dashboard != dashboard;
}
