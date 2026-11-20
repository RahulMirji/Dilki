import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/pickers/photo_source_sheet.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the page body shows.
enum EditProfileBody { loading, failed, form }

/// The toasts of 40.1, 24 px above the Save button.
enum EditProfileToast { dobLocked, genderLocked, saved, saveFailed, photoFailed }

/// The form's values, already formatted for display.
class EditProfileForm {
  const EditProfileForm({
    required this.nicknameController,
    required this.nicknameFocus,
    required this.nicknameCount,
    required this.nicknameMax,
    required this.nicknameError,
    required this.stateName,
    required this.dateOfBirth,
    required this.age,
    required this.gender,
    required this.languages,
    required this.selectedLanguages,
    required this.languagesMax,
    required this.avatarImage,
    required this.avatarInitial,
    required this.uploading,
    required this.canSave,
    required this.saving,
  });

  final TextEditingController nicknameController;
  final FocusNode nicknameFocus;
  final int nicknameCount;
  final int nicknameMax;
  final String? nicknameError;
  final String? stateName;
  final DateTime dateOfBirth;
  final int age;

  /// Null when the account has no gender on record (the row is left out).
  final String? gender;
  final List<ProfileChoice> languages;
  final List<String> selectedLanguages;
  final int languagesMax;
  final ImageProvider? avatarImage;
  final String? avatarInitial;
  final bool uploading;
  final bool canSave;
  final bool saving;
}

/// 40.1 Edit Profile (`s401()` in `_gen/screens_h.py`): the avatar with "Change photo", the
/// nickname, the State picker, the locked date of birth and gender, the languages, and Save
/// pinned at the bottom.
class EditProfileView extends StatelessWidget {
  const EditProfileView({
    super.key,
    required this.body,
    required this.online,
    required this.onBack,
    required this.onRetry,
    this.form,
    this.toast,
    this.scrollController,
    this.onPhoto,
    this.onNicknameChanged,
    this.onState,
    this.onLocked,
    this.onLanguage,
    this.onSave,
  });

  final EditProfileBody body;
  final bool online;

  /// Required when [body] is [EditProfileBody.form].
  final EditProfileForm? form;
  final EditProfileToast? toast;
  final ScrollController? scrollController;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final VoidCallback? onPhoto;
  final ValueChanged<String>? onNicknameChanged;
  final VoidCallback? onState;

  /// A locked row was tapped: true for the date of birth, false for gender.
  final ValueChanged<bool>? onLocked;
  final ValueChanged<String>? onLanguage;
  final VoidCallback? onSave;

  /// The form runs on behind the Save button to the bottom edge; scrolled to its end it stops
  /// 16 px above the button (`page(bottom=top - 16)` of the frames).
  static const double formGap = 16;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final form = this.form;
    final topBar = DilkiTopBar(
      title: l.editProfileTitle,
      leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
    );
    final actions = form == null
        ? const SizedBox.shrink()
        : ActionArea(
            children: [
              DilkiButton(
                label: l.editProfileSave,
                loading: form.saving,
                onPressed: form.canSave && online ? onSave : null,
              ),
            ],
          );
    final Widget content = switch (body) {
      EditProfileBody.loading => Center(
        child: Semantics(
          label: l.settingsLoading,
          child: const DilkiSpinner(color: AppColors.blue),
        ),
      ),
      EditProfileBody.failed => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: EmptyState(
            glyph: LucideGlyph.cloudOff,
            title: l.editProfileLoadError,
            actionGap: 20,
            actions: [
              DilkiButton(label: l.editProfileRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
              DilkiButton(label: l.editProfileGoBack, kind: DilkiButtonKind.ghost, onPressed: onBack),
            ],
          ),
        ),
      ),
      EditProfileBody.form => ClipRect(
        child: UnderActionArea(
          gap: formGap,
          actions: actions,
          builder: (context, endPadding) => SingleChildScrollView(
            controller: scrollController,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 20, 24, endPadding),
            child: _Form(form: form!, online: online, host: this),
          ),
        ),
      ),
    };
    final toast = this.toast;
    return DilkiBackground(
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: mq.padding.top),
              topBar,
              Expanded(child: content),
            ],
          ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              // `toast(666)`: 24 px above the 56 px button that ends 16 px above the home inset.
              bottom: mq.padding.bottom + ActionArea.bottomGap + 56 + 24,
              child: DilkiToast(
                message: switch (toast) {
                  EditProfileToast.dobLocked => l.editProfileDobLocked,
                  EditProfileToast.genderLocked => l.editProfileGenderLocked,
                  EditProfileToast.saved => l.editProfileSaved,
                  EditProfileToast.saveFailed => l.editProfileSaveFailed,
                  EditProfileToast.photoFailed => l.editProfilePhotoFailed,
                },
                glyph: switch (toast) {
                  EditProfileToast.dobLocked || EditProfileToast.genderLocked => LucideGlyph.lock,
                  EditProfileToast.saved => LucideGlyph.checkCircle,
                  EditProfileToast.saveFailed || EditProfileToast.photoFailed => LucideGlyph.alertCircle,
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.form, required this.online, required this.host});

  final EditProfileForm form;
  final bool online;
  final EditProfileView host;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final atLimit = form.selectedLanguages.length >= form.languagesMax;
    final error = form.nicknameError;
    final gender = form.gender;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!online) ...[
          PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
          const SizedBox(height: 12),
        ],
        _AvatarBlock(
          image: form.avatarImage,
          initial: form.avatarInitial,
          uploading: form.uploading,
          label: l.editProfileChangePhoto,
          onPhoto: host.onPhoto,
        ),
        const SizedBox(height: 8),
        _FieldLabel(
          label: l.profileNicknameLabel,
          counter: l.profileNicknameCount(form.nicknameCount, form.nicknameMax),
        ),
        const SizedBox(height: 4),
        DilkiTextInput(
          controller: form.nicknameController,
          focusNode: form.nicknameFocus,
          hint: l.profileNicknameHint,
          semanticLabel: l.profileNicknameLabel,
          look: error == null ? DilkiInputLook.normal : DilkiInputLook.error,
          onChanged: host.onNicknameChanged,
          inputFormatters: [LengthLimitingTextInputFormatter(form.nicknameMax)],
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.nickname],
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          InlineMessage(message: error),
          // 16 px after the message's 19 px line; InlineMessage is 20 px for one line (its icon).
          const SizedBox(height: 15),
        ] else
          const SizedBox(height: 16),
        _FieldLabel(label: l.profileStateLabel),
        const SizedBox(height: 4),
        DilkiPickerField(
          value: form.stateName,
          hint: l.profileStateHint,
          glyph: LucideGlyph.chevronDown,
          semanticLabel: l.profileStateLabel,
          onTap: host.onState,
        ),
        const SizedBox(height: 16),
        Glass(
          radius: 20,
          shadow: false,
          child: Column(
            children: [
              _LockedRow(
                label: l.profileDobLabel,
                value: l.editProfileDobValue(form.dateOfBirth),
                pill: l.profileAge(form.age),
                last: gender == null,
                onTap: host.onLocked == null ? null : () => host.onLocked!(true),
              ),
              if (gender != null)
                _LockedRow(
                  label: l.editProfileGender,
                  value: gender,
                  last: true,
                  onTap: host.onLocked == null ? null : () => host.onLocked!(false),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FText(l.editProfileLockedNote, style: AppText.notice),
        const SizedBox(height: 16),
        _FieldLabel(label: l.profileLanguagesLabel),
        const SizedBox(height: 8 - DilkiChip.touchPadding),
        DilkiChipWrap(
          children: [
            for (final lang in form.languages)
              DilkiChip(
                label: lang.name,
                state: form.selectedLanguages.contains(lang.code)
                    ? DilkiChipState.selected
                    : atLimit
                    ? DilkiChipState.disabled
                    : DilkiChipState.unselected,
                onTap: () => host.onLanguage?.call(lang.code),
              ),
          ],
        ),
        const SizedBox(height: 24 - DilkiChip.touchPadding),
      ],
    );
  }
}

/// The 72 px avatar (centered), its camera badge, and the "Change photo" link row 4 px under it.
class _AvatarBlock extends StatelessWidget {
  const _AvatarBlock({
    required this.image,
    required this.initial,
    required this.uploading,
    required this.label,
    required this.onPhoto,
  });

  final ImageProvider? image;
  final String? initial;
  final bool uploading;
  final String label;
  final VoidCallback? onPhoto;

  static const double size = 72;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Semantics(
            button: onPhoto != null,
            label: label,
            onTap: onPhoto,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPhoto,
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    DilkiAvatar(size: size, image: image, initial: initial, busy: uploading),
                    // Camera badge: Cream ring r 14 and Blue r 12 at (+62, +62), camera 14 White.
                    Positioned(
                      left: 48,
                      top: 48,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle),
                          padding: const EdgeInsets.all(5),
                          child: const LucideIcon(LucideGlyph.camera, size: 14, color: AppColors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: LinkRow(label: label, onTap: onPhoto),
        ),
      ],
    );
  }
}

/// A field label (14/600 Navy) and an optional counter (12/500 Slate, right) on the baseline 15
/// of a 20 px row.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.counter});

  final String label;
  final String? counter;

  @override
  Widget build(BuildContext context) {
    final counter = this.counter;
    return SizedBox(
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: LineText(label, style: AppText.label, baseline: 15)),
          if (counter != null) ...[
            const SizedBox(width: 12),
            LineText(counter, style: AppText.caption, baseline: 15, align: TextAlign.end),
          ],
        ],
      ),
    );
  }
}

/// `locked_card()` row: 56 high, the 12/500 Slate label on the baseline 22, the 15/500 value on
/// the baseline 42 with an optional muted pill 10 px after it, an 18 px lock on the right, and a
/// divider between rows. Tapping it explains why it is locked.
class _LockedRow extends StatelessWidget {
  const _LockedRow({required this.label, required this.value, required this.last, required this.onTap, this.pill});

  final String label;
  final String value;
  final String? pill;
  final bool last;
  final VoidCallback? onTap;

  /// Where the label's line box ends (its baseline is 22).
  static final double _labelBottom = 22 - AppText.caption.baselineInLine + AppText.caption.lineHeight;

  @override
  Widget build(BuildContext context) {
    final pill = this.pill;
    return Tap(
      label: [label, value, ?pill].join(', '),
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Stack(
          children: [
            Positioned(
              left: 16,
              right: 44,
              top: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineText(label, style: AppText.caption, baseline: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: LineText(value, style: AppText.bodyMedium, baseline: 42 - _labelBottom),
                      ),
                      if (pill != null) ...[
                        const SizedBox(width: 10),
                        // Centered on y 37 of the row.
                        Transform.translate(
                          offset: Offset(0, 37 - 13 - _labelBottom),
                          child: _MutedPill(label: pill),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Positioned(
              right: 18,
              top: 19,
              child: LucideIcon(LucideGlyph.lock, size: 18, color: AppColors.tertiary),
            ),
            if (!last)
              const Positioned(
                left: 16,
                right: 16,
                bottom: 0,
                height: 1,
                child: ColoredBox(color: AppColors.cardBorder),
              ),
          ],
        ),
      ),
    );
  }
}

/// The read-only "Age 28" pill (`age_pill(muted=True)`): 26 high, Card Border fill, radius 13,
/// 13/600 Slate on the baseline 17.5, 10 px on each side.
class _MutedPill extends StatelessWidget {
  const _MutedPill({required this.label});

  final String label;

  static final _style = AppText.notice.copyWith(weight: FontWeight.w600, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: DilkiPickerField.accessoryHeight,
      decoration: BoxDecoration(color: AppColors.cardBorder, borderRadius: BorderRadius.circular(13)),
      child: IntrinsicWidth(
        stepWidth: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: BaselineBox(
            baseline: 17.5,
            style: _style,
            child: FText(label, style: _style, align: TextAlign.center, maxLines: 1),
          ),
        ),
      ),
    );
  }
}

/// The photo sheet of 40.1 (`overflow_sheet()`): rows of 56 with a 24 px icon at x 24 and the
/// 15/500 label at x 60 on the baseline 33; Remove photo in Error.
class EditPhotoSheet extends StatelessWidget {
  const EditPhotoSheet({super.key, required this.onSelect});

  final ValueChanged<PhotoSourceChoice> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget row(PhotoSourceChoice choice, String label, LucideGlyph glyph, Color color) => Tap(
      label: label,
      onTap: () => onSelect(choice),
      child: SizedBox(
        height: 56,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 24, top: 16),
              child: LucideIcon(glyph, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LineText(label, style: AppText.bodyMedium, baseline: 33, color: color),
            ),
          ],
        ),
      ),
    );
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(PhotoSourceChoice.camera, l.profileTakePhoto, LucideGlyph.camera, AppColors.navy),
            row(PhotoSourceChoice.gallery, l.profileChooseFromGallery, LucideGlyph.image, AppColors.navy),
            row(PhotoSourceChoice.remove, l.profileRemovePhoto, LucideGlyph.trash2, AppColors.error),
          ],
        ),
      ),
    );
  }
}
