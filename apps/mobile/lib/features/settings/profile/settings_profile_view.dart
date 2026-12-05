import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:dilki_mobile/shared/widgets/selection/option_card.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Where 40 opens to a row's destination.
enum SettingsDestination {
  editProfile,
  notifications,
  language,
  theme,
  purchaseHistory,
  wallet,
  blocked,
  help,
  safety,
  about,
  terms,
  privacy,
  logOut,
  delete,
}

/// Shared account settings for the user and host Profile tabs and pushed account pages.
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
    required this.onRetry,
    required this.onOpen,
    this.fallbackName,
    this.stateName,
    this.languageNames = const {},
    this.tabRoot,
    this.optionsFailed = false,
    this.optionsFailure,
    this.diamondBalance,
  });
  final SettingsProfileState state;
  final bool host;
  final bool online;

  /// Controls Theme interaction. Its row remains visible when unsupported.
  final bool showTheme;
  final ThemeChoice theme;
  final String? version;
  final ImageProvider? avatarImage;
  final ScrollController? scrollController;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final ValueChanged<SettingsDestination> onOpen;
  final String? fallbackName;
  final String? stateName;
  final Map<String, String> languageNames;
  final bool? tabRoot;
  final bool optionsFailed;
  final AppFailure? optionsFailure;
  final String? diamondBalance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = state is SettingsProfileLoaded ? (state as SettingsProfileLoaded).profile : null;
    final name = profileText(profile?.nickname) ?? profileText(fallbackName);
    final dob = profile?.dateOfBirth;
    final gender = switch (profile?.gender) {
      Gender.male => l.genderMale,
      Gender.female => l.genderFemale,
      null => null,
    };
    final languages = profile == null || profile.languageCodes.isEmpty
        ? null
        : profile.languageCodes.map((code) => languageNames[code] ?? code).join(', ');
    final themeValue = !showTheme
        ? l.dashMetricUnavailable
        : switch (theme) {
            ThemeChoice.system => l.settingsThemeSystem,
            ThemeChoice.light => l.settingsThemeLight,
            ThemeChoice.dark => l.settingsThemeDark,
          };
    return ProfilePage(
      title: host ? l.settingsHostTitle : l.settingsTitle,
      onBack: (tabRoot ?? !host) ? null : onBack,
      tabRoot: tabRoot ?? !host,
      controller: scrollController,
      children: [
        if (!online) PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
        ProfileIdentityCard(
          key: const ValueKey('profile-identity'),
          name: name,
          image: avatarImage,
          loading: state is SettingsProfileLoading,
          onEdit: () => onOpen(SettingsDestination.editProfile),
          host: host,
        ),
        if (state is SettingsProfileFailed || optionsFailed)
          FailureStateCard(
            title: l.settingsLoadError,
            failure: state is SettingsProfileFailed ? (state as SettingsProfileFailed).failure : optionsFailure,
            online: online,
            onRetry: onRetry,
            retryLabel: l.settingsRetry,
            compact: true,
          ),
        if (!host)
          ProfileSection(
            key: const ValueKey('profile-wallet'),
            title: l.profileWalletTitle,
            child: ProfileCard(
              highlight: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ProfileIconTile(LucideGlyph.gem),
                      const SizedBox(width: 12),
                      Expanded(child: FText(l.profileDiamondBalance, style: ProfileText.value)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ProfileValue(diamondBalance, style: ProfileText.name),
                  const SizedBox(height: 14),
                  ProfileActionRow(
                    label: l.navWallet,
                    glyph: LucideGlyph.wallet,
                    compact: true,
                    onTap: () => onOpen(SettingsDestination.wallet),
                  ),
                  const SizedBox(height: 8),
                  ProfileActionRow(
                    label: l.settingsPurchaseHistory,
                    glyph: LucideGlyph.receipt,
                    compact: true,
                    onTap: () => onOpen(SettingsDestination.purchaseHistory),
                  ),
                ],
              ),
            ),
          ),
        ProfileSection(
          key: const ValueKey('profile-personal-details'),
          title: l.profilePersonalDetails,
          child: ProfileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ProfileDetailRow(label: l.profilePhoneLabel, glyph: LucideGlyph.phone, value: profile?.phoneMasked),
                ProfileDetailRow(
                  label: l.profileDobLabel,
                  glyph: LucideGlyph.calendar,
                  value: dob == null ? null : l.editProfileDobValue(dob),
                  locked: true,
                ),
                ProfileDetailRow(label: l.editProfileGender, glyph: LucideGlyph.user, value: gender, locked: true),
                ProfileDetailRow(
                  label: l.profileStateLabel,
                  glyph: LucideGlyph.mapPin,
                  value: stateName ?? profile?.stateCode,
                ),
                ProfileDetailRow(
                  label: l.profileLanguagesLabel,
                  glyph: LucideGlyph.languages,
                  value: languages,
                  last: true,
                ),
              ],
            ),
          ),
        ),
        _Group(
          title: l.settingsSectionAccount,
          rows: [
            _Row(l.settingsNotifications, LucideGlyph.bell, SettingsDestination.notifications),
            _Row(
              l.settingsLanguage,
              LucideGlyph.languages,
              SettingsDestination.language,
              trailing: l.languageNativeName,
            ),
            _Row(l.settingsTheme, LucideGlyph.sun, SettingsDestination.theme, trailing: themeValue, enabled: showTheme),
            _Row(l.settingsBlocked, LucideGlyph.userX, SettingsDestination.blocked),
          ],
          onOpen: onOpen,
        ),
        _Group(
          title: l.settingsSectionHelp,
          rows: [
            _Row(l.settingsHelp, LucideGlyph.lifeBuoy, SettingsDestination.help),
            _Row(l.settingsSafety, LucideGlyph.shieldCheck, SettingsDestination.safety),
          ],
          onOpen: onOpen,
        ),
        _Group(
          title: l.settingsSectionAbout,
          rows: [
            _Row(l.settingsAbout, LucideGlyph.info, SettingsDestination.about),
            _Row(l.settingsTerms, LucideGlyph.fileText, SettingsDestination.terms),
            _Row(l.settingsPrivacy, LucideGlyph.lock, SettingsDestination.privacy),
          ],
          onOpen: onOpen,
        ),
        ProfileCard(
          padding: EdgeInsets.zero,
          child: ProfileActionRow(
            label: l.settingsDelete,
            glyph: LucideGlyph.trash2,
            color: AppColors.error,
            onTap: () => onOpen(SettingsDestination.delete),
            last: true,
          ),
        ),
        DilkiButton(
          label: l.settingsLogOut,
          kind: DilkiButtonKind.destructive,
          iconLeft: LucideGlyph.logOut,
          onPressed: () => onOpen(SettingsDestination.logOut),
        ),
        FText(
          l.settingsVersion(version ?? l.dashMetricUnavailable),
          style: ProfileText.caption,
          align: TextAlign.center,
        ),
      ],
    );
  }
}

class _Row {
  const _Row(this.label, this.glyph, this.destination, {this.trailing, this.enabled = true});
  final String label;
  final LucideGlyph glyph;
  final SettingsDestination destination;
  final String? trailing;
  final bool enabled;
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows, required this.onOpen});
  final String title;
  final List<_Row> rows;
  final ValueChanged<SettingsDestination> onOpen;
  @override
  Widget build(BuildContext context) => ProfileSection(
    title: title,
    child: ProfileCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            ProfileActionRow(
              label: rows[i].label,
              glyph: rows[i].glyph,
              value: rows[i].trailing,
              onTap: rows[i].enabled ? () => onOpen(rows[i].destination) : null,
              last: i == rows.length - 1,
            ),
        ],
      ),
    ),
  );
}

class SettingsLogOutDialog extends StatelessWidget {
  const SettingsLogOutDialog({super.key, required this.busy, required this.onConfirm, required this.onCancel});

  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      icon: LucideGlyph.logOut,
      title: l.settingsLogOutTitle,
      body: l.settingsLogOutBody,
      actions: [
        DilkiButton(label: l.settingsLogOut, loading: busy, onPressed: onConfirm),
        DilkiButton(label: l.settingsCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel),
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
    return DilkiSheet(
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
                          child: DilkiRadio(selected: choice == selected),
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
