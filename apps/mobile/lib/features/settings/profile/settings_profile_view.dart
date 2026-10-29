import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/features/settings/data/theme_choice.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/dialogs/frndu_dialog.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/selection/option_card.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Where 40 opens to a row's destination.
enum SettingsDestination {
  editProfile,
  notifications,
  language,
  theme,
  purchaseHistory,
  blocked,
  help,
  safety,
  about,
  terms,
  privacy,
  logOut,
  delete,
}

/// 40 Profile & Settings (`s40()` in `_gen/screens_h.py`), drawn from one state. As the user's
/// Profile tab root it sits in the app shell (tab title, bottom bar); for a host it is the pushed
/// "Account settings" page with a back button.
class SettingsProfileView extends StatelessWidget {
  const SettingsProfileView({
    super.key,
    required this.state,
    required this.host,
    required this.online,
    required this.showTheme,
    required this.theme,
    required this.version,
    required this.avatarImage,
    this.scrollController,
    required this.onBack,
    required this.onCopyId,
    required this.onRetry,
    required this.onOpen,
  });

  final SettingsProfileState state;

  /// The pushed host page (no Purchase history, no bar).
  final bool host;
  final bool online;

  /// The Theme row (feature flag `theme_picker`, see [ThemeChoice.featureFlag]).
  final bool showTheme;
  final ThemeChoice theme;

  /// "1.0.0"; the footer is hidden while it is unknown.
  final String? version;
  final ImageProvider? avatarImage;
  final ScrollController? scrollController;
  final VoidCallback onBack;
  final ValueChanged<String> onCopyId;
  final VoidCallback onRetry;
  final ValueChanged<SettingsDestination> onOpen;

  static const _contentTop = 103.0;

  /// The tab-root content scrolls under nothing but stops at the bar (64 high above the home
  /// inset); the pushed host page ends 24 px above the bottom edge.
  static double contentBottomInset(BuildContext context, {required bool host}) =>
      host ? 24 : MediaQuery.paddingOf(context).bottom + 64;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            bottom: contentBottomInset(context, host: host),
            child: ClipRect(
              child: SingleChildScrollView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
                child: _content(l),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: host
                ? FrnduTopBar(
                    title: l.settingsHostTitle,
                    leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                  )
                : FrnduTopBar(largeTitle: l.settingsTitle),
          ),
        ],
      ),
    );
  }

  Widget _content(AppLocalizations l) {
    String themeLabel(ThemeChoice c) => switch (c) {
      ThemeChoice.system => l.settingsThemeSystem,
      ThemeChoice.light => l.settingsThemeLight,
      ThemeChoice.dark => l.settingsThemeDark,
    };
    final account = [
      _Row(l.settingsEditProfile, LucideGlyph.user, SettingsDestination.editProfile),
      _Row(l.settingsNotifications, LucideGlyph.bell, SettingsDestination.notifications),
      _Row(l.settingsLanguage, LucideGlyph.languages, SettingsDestination.language, trailing: l.languageNativeName),
      if (showTheme) _Row(l.settingsTheme, LucideGlyph.sun, SettingsDestination.theme, trailing: themeLabel(theme)),
    ];
    final activity = [
      if (!host) _Row(l.settingsPurchaseHistory, LucideGlyph.receipt, SettingsDestination.purchaseHistory),
      _Row(l.settingsBlocked, LucideGlyph.userX, SettingsDestination.blocked),
    ];
    final help = [
      _Row(l.settingsHelp, LucideGlyph.lifeBuoy, SettingsDestination.help),
      _Row(l.settingsSafety, LucideGlyph.shieldCheck, SettingsDestination.safety),
    ];
    final about = [
      _Row(l.settingsAbout, LucideGlyph.info, SettingsDestination.about),
      _Row(l.settingsTerms, LucideGlyph.fileText, SettingsDestination.terms),
      _Row(l.settingsPrivacy, LucideGlyph.lock, SettingsDestination.privacy),
    ];
    final leave = [
      _Row(l.settingsLogOut, LucideGlyph.logOut, SettingsDestination.logOut, chevron: false),
      _Row(l.settingsDelete, LucideGlyph.trash2, SettingsDestination.delete, color: AppColors.error, chevron: false),
    ];
    final version = this.version;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!online) ...[
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
          const SizedBox(height: 12),
        ],
        switch (state) {
          SettingsProfileLoading() => Semantics(
            label: l.settingsLoading,
            child: const Skeleton(height: _MeCard.height, radius: 20),
          ),
          SettingsProfileFailed() => _MeCardError(onRetry: onRetry),
          SettingsProfileLoaded(:final profile) => _MeCard(
            name: profile.nickname,
            publicId: profile.publicId,
            image: avatarImage,
            onCopy: () => onCopyId(profile.publicId),
            onEdit: () => onOpen(SettingsDestination.editProfile),
          ),
        },
        const SizedBox(height: 24),
        _Group(title: l.settingsSectionAccount, rows: account, onOpen: onOpen),
        const SizedBox(height: 24),
        _Group(title: l.settingsSectionActivity, rows: activity, onOpen: onOpen),
        const SizedBox(height: 24),
        _Group(title: l.settingsSectionHelp, rows: help, onOpen: onOpen),
        const SizedBox(height: 24),
        _Group(title: l.settingsSectionAbout, rows: about, onOpen: onOpen),
        const SizedBox(height: 24),
        _Group(rows: leave, onOpen: onOpen),
        if (version != null)
          SizedBox(
            height: 48,
            child: LineText(
              l.settingsVersion(version),
              style: AppText.caption,
              baseline: 32,
              color: AppColors.tertiary,
              align: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

/// `me_card()`: a 96 px glass card with the 56 px avatar, the H4 name, the ID with its copy
/// button, and the Edit link on the right.
class _MeCard extends StatelessWidget {
  const _MeCard({
    required this.name,
    required this.publicId,
    required this.image,
    required this.onCopy,
    required this.onEdit,
  });

  final String name;
  final String publicId;
  final ImageProvider? image;
  final VoidCallback onCopy;
  final VoidCallback onEdit;

  static const height = 96.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final initial = name.trim().characters.first.toUpperCase();
    return SizedBox(
      height: height,
      child: Glass(
        radius: 20,
        child: Stack(
          children: [
            Positioned(
              left: 20,
              top: 20,
              child: FrnduAvatar(size: 56, image: image, initial: image == null ? initial : null),
            ),
            Positioned(
              left: 88,
              right: 76,
              top: 0,
              child: BaselineBox(
                baseline: 42,
                style: AppText.h4,
                child: FText(name, style: AppText.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            // The ID and its copy icon share one touch row (48 high, from y 28).
            Positioned(
              left: 88,
              right: 76,
              top: 28,
              height: 48,
              child: Align(
                alignment: Alignment.topLeft,
                child: Tap(
                  label: l.settingsCopyId,
                  onTap: onCopy,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: BaselineBox(
                          baseline: 36,
                          style: AppText.caption,
                          child: FText(
                            l.settingsUserId(publicId),
                            style: AppText.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 6, top: 23, right: 12),
                        child: LucideIcon(LucideGlyph.copy, size: 16, color: AppColors.slate),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 26,
              width: 76,
              height: 44,
              child: Tap(
                label: l.settingsEditProfile,
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: LineText(
                    l.settingsEdit,
                    style: AppText.label,
                    baseline: 27,
                    color: AppColors.blue,
                    align: TextAlign.end,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The account card when `GET /users/me` failed: the message and Try again. The menu stays usable.
class _MeCardError extends StatelessWidget {
  const _MeCardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Glass(
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          children: [
            const LucideIcon(LucideGlyph.cloudOff, color: AppColors.slate),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(liveRegion: true, child: FText(l.settingsLoadError, style: AppText.body)),
            ),
            const SizedBox(width: 12),
            Tap(
              label: l.settingsRetry,
              onTap: onRetry,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  child: FText(l.settingsRetry, style: AppText.label, color: AppColors.blue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row {
  const _Row(
    this.label,
    this.glyph,
    this.destination, {
    this.trailing,
    this.color = AppColors.navy,
    this.chevron = true,
  });

  final String label;
  final LucideGlyph glyph;
  final SettingsDestination destination;
  final String? trailing;
  final Color color;
  final bool chevron;
}

/// `group()`: an optional section label (14/600 Slate, 28 px) and a glass card of 56 px rows.
class _Group extends StatelessWidget {
  const _Group({this.title, required this.rows, required this.onOpen});

  final String? title;
  final List<_Row> rows;
  final ValueChanged<SettingsDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          SizedBox(
            height: 28,
            child: Semantics(
              header: true,
              child: LineText(title, style: AppText.label, baseline: 15, color: AppColors.slate),
            ),
          ),
        Glass(
          radius: 20,
          shadow: false,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                _MenuRow(row: rows[i], last: i == rows.length - 1, onTap: () => onOpen(rows[i].destination)),
            ],
          ),
        ),
      ],
    );
  }
}

/// `menu_row()`: 56 high, a 24 px icon at x 16, the 15/500 label at x 52 on the baseline 33, an
/// optional 14/500 Slate value and the chevron on the right, a divider from x 52 between rows.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.row, required this.last, required this.onTap});

  final _Row row;
  final bool last;
  final VoidCallback onTap;

  static const _trailingStyle = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final trailing = row.trailing;
    final right = row.chevron ? 44.0 : 16.0;
    return Semantics(
      button: true,
      label: trailing == null ? row.label : '${row.label}, $trailing',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Stack(
            children: [
              Positioned(left: 16, top: 16, child: LucideIcon(row.glyph, color: row.color)),
              Positioned(
                left: 52,
                right: right,
                top: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: BaselineBox(
                        baseline: 33,
                        style: AppText.bodyMedium,
                        child: FText(
                          row.label,
                          style: AppText.bodyMedium,
                          color: row.color,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 12),
                      BaselineBox(
                        baseline: 33,
                        style: _trailingStyle,
                        child: FText(trailing, style: _trailingStyle, maxLines: 1),
                      ),
                    ],
                  ],
                ),
              ),
              if (row.chevron)
                const Positioned(
                  right: 16,
                  top: 18,
                  child: LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
                ),
              if (!last)
                const Positioned(
                  left: 52,
                  right: 16,
                  bottom: 0,
                  height: 1,
                  child: ColoredBox(color: AppColors.cardBorder),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "ID copied" toast, 32 px above the bar (or the home inset on the host page).
class SettingsIdCopiedToast extends StatelessWidget {
  const SettingsIdCopiedToast({super.key, required this.host});

  final bool host;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Positioned(
      left: 24,
      right: 24,
      bottom: MediaQuery.paddingOf(context).bottom + (host ? 0 : 64) + 32,
      child: FrnduToast(message: l.settingsIdCopied),
    );
  }
}

/// The log-out confirmation (`dialog()` with the log-out icon): Log Out, with its spinner while
/// the session ends, and Cancel.
class SettingsLogOutDialog extends StatelessWidget {
  const SettingsLogOutDialog({super.key, required this.busy, required this.onConfirm, required this.onCancel});

  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduDialog(
      icon: LucideGlyph.logOut,
      title: l.settingsLogOutTitle,
      body: l.settingsLogOutBody,
      actions: [
        FrnduButton(label: l.settingsLogOut, loading: busy, onPressed: onConfirm),
        FrnduButton(label: l.settingsCancel, kind: FrnduButtonKind.ghost, onPressed: onCancel),
      ],
    );
  }
}

/// The theme sheet (`theme_sheet()`): the H3 title 24 px from the top, then 56 px rows of a
/// radio at x 30 and the 15/500 label at x 66 on the baseline 33; 24 px and the home inset below.
class ThemeSheet extends StatelessWidget {
  const ThemeSheet({super.key, required this.selected, required this.onSelect});

  final ThemeChoice selected;
  final ValueChanged<ThemeChoice> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      (ThemeChoice.system, l.settingsThemeSystem),
      (ThemeChoice.light, l.settingsThemeLight),
      (ThemeChoice.dark, l.settingsThemeDark),
    ];
    return FrnduSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(header: true, child: FText(l.settingsTheme, style: AppText.h3)),
            ),
            const SizedBox(height: 8),
            for (final (choice, label) in rows)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: choice == selected,
                child: Tap(
                  label: label,
                  selected: choice == selected,
                  onTap: () => onSelect(choice),
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 30, top: 16),
                          child: FrnduRadio(selected: choice == selected),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: LineText(label, style: AppText.bodyMedium, baseline: 33)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
