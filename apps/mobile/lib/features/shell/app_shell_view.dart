import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/navigation/bottom_nav.dart';

/// 00 App Shell: the tab root [child] with the floating bottom bar over its bottom edge. The
/// bar is hidden while the keyboard is open (Keyboard-Bar-Hidden).
class AppShellView extends StatelessWidget {
  const AppShellView({
    super.key,
    required this.tab,
    required this.child,
    required this.unreadChats,
    required this.onTab,
    this.pressed,
    this.overlay,
  });

  final ShellTab tab;
  final Widget child;

  /// Drawn over the bar (a tab root's toast or dialog, which the frames paint above the bar).
  final Widget? overlay;

  /// The Messages badge; null while unknown (no badge).
  final int? unreadChats;
  final ValueChanged<ShellTab> onTab;

  /// A tab drawn pressed (Tab-Pressed).
  final ShellTab? pressed;

  static String? badgeText(AppLocalizations l, int? count) {
    if (count == null || count <= 0) return null;
    return count > 99 ? l.navBadgeOverflow : '$count';
  }

  String _label(AppLocalizations l, ShellTab t) => switch (t) {
    ShellTab.explore => l.navExplore,
    ShellTab.messages || ShellTab.hostMessages => l.navMessages,
    ShellTab.wallet => l.navWallet,
    ShellTab.profile || ShellTab.hostProfile => l.navProfile,
    ShellTab.hostDashboard => l.navDashboard,
    ShellTab.hostLeaderboard => l.navLeaderboard,
    ShellTab.hostEarnings => l.navEarnings,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final tabs = tab.bar;
    final badge = badgeText(l, unreadChats);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (!keyboardOpen)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FrnduBottomNav(
              items: [
                for (final t in tabs)
                  BottomNavItem(
                    label: _label(l, t),
                    glyph: t.glyph,
                    badge: t.isMessages ? badge : null,
                    semanticsLabel: t.isMessages && badge != null
                        ? l.navUnreadSemantics(_label(l, t), unreadChats!)
                        : null,
                  ),
              ],
              active: tabs.indexOf(tab),
              pressed: pressed == null ? null : tabs.indexOf(pressed!),
              onTap: (i) => onTab(tabs[i]),
            ),
          ),
        ?overlay,
      ],
    );
  }
}
