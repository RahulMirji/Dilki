import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/side_drawer.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:flutter/widgets.dart';

/// A row of the 00.1 menu and the screen it opens.
enum DrawerEntry {
  switchToHost('24', LucideGlyph.arrowLeftRight),
  profileSettings('40', LucideGlyph.user),
  recharge('30', LucideGlyph.gem),
  transactions('31', LucideGlyph.receipt),
  earnings('32', LucideGlyph.wallet),
  callHistory('25', LucideGlyph.phone),
  blocked('41', LucideGlyph.userX),
  notifications('60', LucideGlyph.bell),
  language('01.1', LucideGlyph.languages),
  safety('59', LucideGlyph.shieldCheck),
  help('65', LucideGlyph.lifeBuoy),
  about('63', LucideGlyph.info);

  const DrawerEntry(this.screenId, this.glyph);
  final String screenId;
  final LucideGlyph glyph;

  /// The mode switches replace the stack; every other row pushes its screen.
  bool get switchesMode => this == switchToHost;

  /// The menu groups: user (with the host switch for an approved host) or host.
  static List<List<DrawerEntry>> groups({required bool host, required bool canSwitchToHost}) => host
      ? const [
          [profileSettings, earnings, callHistory],
          [notifications, language],
          [safety, help],
        ]
      : [
          if (canSwitchToHost) const [switchToHost],
          const [profileSettings, recharge, transactions],
          const [notifications, language],
          const [safety, help],
        ];

  String label(AppLocalizations l) => switch (this) {
    switchToHost => l.drawerSwitchToHost,
    profileSettings => l.drawerProfileSettings,
    recharge => l.navWallet,
    transactions => l.settingsPurchaseHistory,
    earnings => l.drawerEarnings,
    callHistory => l.drawerCallHistory,
    blocked => l.drawerBlocked,
    notifications => l.drawerNotifications,
    language => l.drawerLanguage,
    safety => l.drawerSafety,
    help => l.drawerHelp,
    about => l.drawerAbout,
  };
}

/// One drawer design with role-specific wallet and history destinations.
class SideDrawerView extends StatelessWidget {
  const SideDrawerView({
    super.key,
    required this.state,
    required this.host,
    required this.progress,
    required this.version,
    required this.avatarImage,
    required this.onEntry,
    required this.onProfile,
    required this.onEditProfile,
    required this.onLogOut,
    required this.onClose,
    required this.onRetry,
    this.pressed,
    this.labels,
    this.scrollController,
    this.dashboardBackground = false,
  });

  final ShellState state;
  final bool host;
  final double progress;
  final String? version;
  final ImageProvider? avatarImage;
  final ValueChanged<DrawerEntry> onEntry;
  final VoidCallback onProfile;
  final VoidCallback onEditProfile;
  final VoidCallback onLogOut;
  final VoidCallback onClose;
  final VoidCallback onRetry;
  final DrawerEntry? pressed;

  /// Labels drawn instead of the localized ones (the Hindi-Labels frame mixes languages).
  final Map<DrawerEntry, String>? labels;
  final ScrollController? scrollController;
  final bool dashboardBackground;

  String _label(AppLocalizations l, DrawerEntry entry) => labels?[entry] ?? entry.label(l);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = state;
    final summary = current is ShellLoaded ? current.summary : null;
    final groups = DrawerEntry.groups(host: host, canSwitchToHost: summary?.isApprovedHost ?? false);
    final failed = current is ShellFailed;
    final openProfile = failed ? onRetry : onProfile;
    return SideDrawer(
      progress: progress,
      dashboardBackground: dashboardBackground,
      header: Semantics(
        button: true,
        label: failed ? l.drawerLoadError : l.drawerProfileSettings,
        onTap: openProfile,
        explicitChildNodes: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openProfile,
          child: ProfileIdentityCard(
            compact: true,
            host: host,
            name: summary?.nickname ?? (failed ? l.drawerLoadError : null),
            image: summary == null ? null : avatarImage,
            loading: current is ShellLoading,
            onEdit: onEditProfile,
          ),
        ),
      ),
      groups: [
        for (final group in groups)
          [
            for (final entry in group)
              DrawerItem(
                label: _label(l, entry),
                glyph: entry.glyph,
                value: entry == DrawerEntry.language ? l.languageNativeName : null,
                onTap: () => onEntry(entry),
              ),
          ],
      ],
      logOut: DrawerItem(label: l.drawerLogOut, glyph: LucideGlyph.logOut, onTap: onLogOut),
      version: version == null ? null : l.drawerVersion(version!),
      closeLabel: l.drawerCloseMenu,
      onClose: onClose,
      pressed: pressed == null ? null : _label(l, pressed!),
      scrollController: scrollController,
    );
  }
}
