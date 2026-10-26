import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_fonts.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/features/shell/shell_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/navigation/side_drawer.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// A row of the 00.1 menu and the screen it opens.
enum DrawerEntry {
  switchToHost('24', LucideGlyph.arrowLeftRight),
  switchToUser('13', LucideGlyph.arrowLeftRight),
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
  bool get switchesMode => this == switchToHost || this == switchToUser;

  /// The menu groups: user (with the host switch for an approved host) or host.
  static List<List<DrawerEntry>> groups({required bool host, required bool canSwitchToHost}) => host
      ? const [
          [switchToUser],
          [profileSettings, earnings, callHistory],
          [notifications, language],
          [safety, help, about],
        ]
      : [
          if (canSwitchToHost) const [switchToHost],
          const [profileSettings, recharge, transactions],
          const [blocked, notifications, language],
          const [safety, help, about],
        ];

  String label(AppLocalizations l) => switch (this) {
    switchToHost => l.drawerSwitchToHost,
    switchToUser => l.drawerSwitchToUser,
    profileSettings => l.drawerProfileSettings,
    recharge => l.drawerRecharge,
    transactions => l.drawerTransactions,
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

/// 00.1 Side Drawer drawing one state.
class SideDrawerView extends StatelessWidget {
  const SideDrawerView({
    super.key,
    required this.state,
    required this.host,
    required this.progress,
    required this.version,
    required this.avatarImage,
    required this.idCopied,
    required this.onEntry,
    required this.onProfile,
    required this.onPill,
    required this.onCopy,
    required this.onLogOut,
    required this.onClose,
    required this.onRetry,
    this.pressed,
    this.labels,
    this.scrollController,
  });

  final ShellState state;

  /// Host mode (opened from 24): the host menu and the earnings pill.
  final bool host;
  final double progress;
  final String? version;

  /// The account photo (from `avatar_url`); null draws the initial.
  final ImageProvider? avatarImage;
  final bool idCopied;
  final ValueChanged<DrawerEntry> onEntry;
  final VoidCallback onProfile;
  final VoidCallback onPill;
  final ValueChanged<String> onCopy;
  final VoidCallback onLogOut;
  final VoidCallback onClose;
  final VoidCallback onRetry;
  final DrawerEntry? pressed;

  /// Labels drawn instead of the localized ones (the Hindi-Labels frame mixes languages).
  final Map<DrawerEntry, String>? labels;
  final ScrollController? scrollController;

  String _label(AppLocalizations l, DrawerEntry e) => labels?[e] ?? e.label(l);

  /// The nickname as the frames fit it: whole when narrower than 240 px, else its first 16
  /// characters and an ellipsis.
  static String fitNickname(String name, TextScaler scaler) {
    final p = TextPainter(
      text: TextSpan(
        text: name,
        style: AppText.h3.textStyle(devanagari: containsDevanagari(name)),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final fits = p.width < 240;
    p.dispose();
    if (fits) return name;
    final chars = name.characters;
    return '${chars.take(16)}…';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final summary = s is ShellLoaded ? s.summary : null;
    final groups = DrawerEntry.groups(host: host, canSwitchToHost: summary?.isApprovedHost ?? false);
    return SideDrawer(
      progress: progress,
      header: _header(context, l, summary),
      groups: [
        for (final g in groups)
          [for (final e in g) DrawerItem(label: _label(l, e), glyph: e.glyph, onTap: () => onEntry(e))],
      ],
      logOut: DrawerItem(label: l.drawerLogOut, glyph: LucideGlyph.logOut, onTap: onLogOut),
      version: version == null ? null : l.drawerVersion(version!),
      closeLabel: l.drawerCloseMenu,
      onClose: onClose,
      toast: idCopied ? l.drawerIdCopied : null,
      pressed: pressed == null ? null : _label(l, pressed!),
      scrollController: scrollController,
    );
  }

  Widget _header(BuildContext context, AppLocalizations l, ShellSummary? summary) {
    final numbers = NumberFormat.decimalPattern(l.localeName);
    final Widget name;
    final Widget id;
    Widget? pill;
    if (summary != null) {
      name = FText(
        fitNickname(summary.nickname, MediaQuery.textScalerOf(context)),
        style: AppText.h3,
        maxLines: 1,
        overflow: TextOverflow.clip,
      );
      id = FText(l.drawerUserId(summary.publicId), style: AppText.caption, maxLines: 1);
      final earnings = summary.availableEarnings;
      pill = host
          ? (earnings == null
                ? null
                : DiamondPill(label: l.drawerAvailable(numbers.format(earnings)), plus: false, onTap: onPill))
          : DiamondPill(label: numbers.format(summary.diamondBalance), plus: true, onTap: onPill);
    } else if (state is ShellFailed) {
      name = Semantics(
        button: true,
        onTap: onRetry,
        child: GestureDetector(
          onTap: onRetry,
          child: FText(l.drawerLoadError, style: AppText.caption, maxLines: 2),
        ),
      );
      id = const SizedBox.shrink();
    } else {
      name = const Align(alignment: Alignment.centerLeft, child: Skeleton(width: 140, height: 22));
      id = const Skeleton(width: 90, height: 12);
    }
    final initial = summary == null || summary.nickname.isEmpty
        ? null
        : summary.nickname.characters.first.toUpperCase();
    return DrawerAccountCard(
      avatar: FrnduAvatar(size: 72, image: summary == null ? null : avatarImage, initial: initial),
      avatarLabel: l.drawerProfileSettings,
      onAvatar: summary == null ? null : onProfile,
      name: name,
      idLabel: id,
      copyLabel: l.drawerCopyId,
      onCopy: summary == null ? null : () => onCopy(summary.publicId),
      pill: pill,
      pillRight: host ? 208 : 132,
      editLabel: l.drawerEditProfile,
      onEdit: onProfile,
    );
  }
}
