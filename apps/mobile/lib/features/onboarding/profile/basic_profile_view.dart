import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:frndu_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:frndu_mobile/features/onboarding/profile/profile_form_layout.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/buttons/link_row.dart';
import 'package:frndu_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/frndu_input.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/selection/chips.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The banner pinned under the TopBar.
enum ProfileBanner { error, offline }

/// What the avatar block shows.
class ProfileAvatarUi {
  const ProfileAvatarUi({
    this.photo,
    this.initial,
    this.uploading = false,
    this.rejected = false,
    this.accepted = false,
  });

  /// The local preview of the cropped photo.
  final ImageProvider? photo;

  /// The nickname's first letter (the fallback avatar), when there is one.
  final String? initial;
  final bool uploading;

  /// Moderation refused the photo: the default avatar and the message.
  final bool rejected;

  /// The profile has a photo (the server accepted it, or it is kept on this phone): the link
  /// reads "Change photo".
  final bool accepted;
}

/// 06 Basic Profile, drawn from its inputs (see `BasicProfileScreen` for the wiring). Values that
/// come from the server are null while the options load; their elements are left out then.
class BasicProfileView extends StatelessWidget {
  const BasicProfileView({
    super.key,
    required this.host,
    required this.avatar,
    required this.nicknameController,
    required this.nicknameFocus,
    required this.nicknameKey,
    required this.referralController,
    required this.referralFocus,
    required this.referralKey,
    required this.scrollController,
    required this.button,
    required this.onBack,
    required this.onSave,
    required this.onNicknameChanged,
    required this.onDateOfBirth,
    required this.onState,
    required this.onLanguage,
    required this.onReferralToggle,
    required this.onReferralChanged,
    this.onPhoto,
    this.banner,
    this.nicknameCount = 0,
    this.nicknameMax,
    this.nicknameFormatters = const [],
    this.nicknameError,
    this.dateOfBirth,
    this.age,
    this.minAge,
    this.datePickerOpen = false,
    this.stateName,
    this.statePickerOpen = false,
    this.languages,
    this.selectedLanguages = const [],
    this.languagesMin,
    this.languagesMax,
    this.referralAvailable = false,
    this.referralOpen = false,
    this.referralFormatters = const [],
    this.referralInvalid = false,
  });

  /// The host variant (Host-* frames): "callers" in the subtitle, Continue instead of Complete Setup.
  final bool host;
  final ProfileBanner? banner;
  final ProfileAvatarUi avatar;

  /// Takes a photo (opens the camera); null hides the photo controls (no photo limits from the
  /// server).
  final VoidCallback? onPhoto;

  final TextEditingController nicknameController;
  final FocusNode nicknameFocus;
  final GlobalKey nicknameKey;

  /// Characters typed (the counter); [nicknameMax] is the server's limit.
  final int nicknameCount;
  final int? nicknameMax;
  final List<TextInputFormatter> nicknameFormatters;

  /// The message under the nickname when the server refused it.
  final String? nicknameError;

  /// The chosen date, formatted for the field.
  final String? dateOfBirth;
  final int? age;
  final int? minAge;
  final bool datePickerOpen;
  final String? stateName;
  final bool statePickerOpen;
  final List<ProfileChoice>? languages;
  final List<String> selectedLanguages;
  final int? languagesMin;
  final int? languagesMax;

  /// The server sent referral rules (the row shows).
  final bool referralAvailable;
  final bool referralOpen;
  final TextEditingController referralController;
  final FocusNode referralFocus;
  final GlobalKey referralKey;
  final List<TextInputFormatter> referralFormatters;
  final bool referralInvalid;

  final ScrollController scrollController;
  final ButtonUi button;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final ValueChanged<String> onNicknameChanged;
  final VoidCallback onDateOfBirth;
  final VoidCallback onState;
  final ValueChanged<String> onLanguage;
  final VoidCallback onReferralToggle;
  final ValueChanged<String> onReferralChanged;

  /// Space at the end of the form: 24 px as drawn, plus 79 px because the 06 frames scroll the
  /// form that far past its end (Referral-Expanded and Referral-Error at 515).
  static const double tailSpace = 24 + 79;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final langMax = languagesMax;
    final atLimit = langMax != null && selectedLanguages.length >= langMax;

    return ProfileFormLayout(
      scrollController: scrollController,
      topBar: FrnduTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 5, total: 7, semanticLabel: l.stepOf(5, 7)),
      ),
      banner: switch (banner) {
        ProfileBanner.error => PersistentBanner(message: l.genericError, variant: BannerVariant.error),
        ProfileBanner.offline => PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
        null => null,
      },
      action: FrnduButton(
        label: host ? l.profileContinue : l.profileCompleteSetup,
        onPressed: button == ButtonUi.disabled ? null : onSave,
        loading: button == ButtonUi.loading,
        iconRight: button == ButtonUi.enabled ? LucideGlyph.arrowRight : null,
      ),
      children: [
        const SizedBox(height: 8),
        FText(l.profileTitle, style: AppText.h2),
        const SizedBox(height: 8),
        FText(host ? l.profileSubtitleHost : l.profileSubtitle, style: AppText.body),
        const SizedBox(height: 24),
        _AvatarBlock(avatar: avatar, onPhoto: onPhoto),
        if (avatar.rejected) ...[
          // err_msg() 8 px under the 20 px after the avatar (4 px into the link row), 306 wide.
          Transform.translate(
            offset: const Offset(0, -4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: InlineMessage(message: l.profilePhotoRejected),
            ),
          ),
          // 24 px after the message's one 19 px line; InlineMessage is 20 px tall for one line
          // (its icon), so 19 here.
          const SizedBox(height: 19),
        ] else
          const SizedBox(height: 12),
        _FieldLabel(
          label: l.profileNicknameLabel,
          counter: nicknameMax == null ? null : l.profileNicknameCount(nicknameCount, nicknameMax!),
          counterColor: nicknameMax != null && nicknameCount >= nicknameMax! ? AppColors.error : AppColors.slate,
        ),
        const SizedBox(height: 8),
        KeyedSubtree(
          key: nicknameKey,
          child: FrnduTextInput(
            controller: nicknameController,
            focusNode: nicknameFocus,
            hint: l.profileNicknameHint,
            semanticLabel: l.profileNicknameLabel,
            look: nicknameError == null ? FrnduInputLook.normal : FrnduInputLook.error,
            onChanged: onNicknameChanged,
            inputFormatters: nicknameFormatters,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.nickname],
          ),
        ),
        const SizedBox(height: 8),
        if (nicknameError != null)
          InlineMessage(message: nicknameError!)
        else
          FText(l.profileNicknameHelper, style: AppText.notice),
        const SizedBox(height: 24),
        _FieldLabel(label: l.profileDobLabel),
        const SizedBox(height: 8),
        FrnduPickerField(
          value: dateOfBirth,
          hint: l.profileDobHint,
          glyph: LucideGlyph.calendar,
          semanticLabel: l.profileDobLabel,
          focused: datePickerOpen,
          onTap: minAge == null ? null : onDateOfBirth,
          accessory: age == null ? null : _AgePill(label: l.profileAge(age!)),
        ),
        const SizedBox(height: 8),
        _Helper(text: minAge == null ? null : l.profileDobHelper(minAge!)),
        const SizedBox(height: 24),
        _FieldLabel(label: l.profileStateLabel),
        const SizedBox(height: 8),
        FrnduPickerField(
          value: stateName,
          hint: l.profileStateHint,
          glyph: LucideGlyph.chevronDown,
          semanticLabel: l.profileStateLabel,
          focused: statePickerOpen,
          onTap: languages == null ? null : onState,
        ),
        const SizedBox(height: 8),
        FText(l.profileStateHelper, style: AppText.notice),
        const SizedBox(height: 24),
        _FieldLabel(
          label: l.profileLanguagesLabel,
          counter: langMax == null ? null : l.profileLanguagesCount(selectedLanguages.length, langMax),
        ),
        const SizedBox(height: 4),
        _Helper(
          text: langMax == null || languagesMin == null
              ? null
              : atLimit
              ? l.profileLanguagesLimit(langMax)
              : l.profileLanguagesHelper(languagesMin!, langMax),
        ),
        const SizedBox(height: 12 - FrnduChip.touchPadding),
        if (languages != null)
          FrnduChipWrap(
            children: [
              for (final lang in languages!)
                FrnduChip(
                  label: lang.name,
                  state: selectedLanguages.contains(lang.code)
                      ? FrnduChipState.selected
                      : atLimit
                      ? FrnduChipState.disabled
                      : FrnduChipState.unselected,
                  onTap: () => onLanguage(lang.code),
                ),
            ],
          ),
        const SizedBox(height: 24 - FrnduChip.touchPadding),
        if (referralAvailable) ...[
          _ReferralToggle(label: l.profileReferralToggle, open: referralOpen, onTap: onReferralToggle),
          if (referralOpen) ...[
            const SizedBox(height: 8),
            KeyedSubtree(
              key: referralKey,
              child: FrnduTextInput(
                controller: referralController,
                focusNode: referralFocus,
                hint: l.profileReferralHint,
                semanticLabel: l.profileReferralToggle,
                look: referralInvalid ? FrnduInputLook.error : FrnduInputLook.normal,
                onChanged: onReferralChanged,
                inputFormatters: referralFormatters,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
              ),
            ),
            const SizedBox(height: 8),
            if (referralInvalid) InlineMessage(message: l.profileReferralInvalid) else const SizedBox(height: 19),
          ],
        ],
        const SizedBox(height: tailSpace),
      ],
    );
  }
}

/// The avatar (72, centered), its camera badge and the "Add photo" link row 68 px below its
/// top (`s06_form()`), 112 px in all.
class _AvatarBlock extends StatelessWidget {
  const _AvatarBlock({required this.avatar, required this.onPhoto});

  final ProfileAvatarUi avatar;
  final VoidCallback? onPhoto;

  static const double size = 72;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final linkLabel = avatar.accepted ? l.profileChangePhoto : l.profileAddPhoto;
    final face = FrnduAvatar(
      size: size,
      image: avatar.rejected ? null : avatar.photo,
      initial: avatar.rejected ? null : avatar.initial,
      busy: avatar.uploading,
    );
    return SizedBox(
      height: 112,
      child: LayoutBuilder(
        builder: (context, box) {
          final left = (box.maxWidth - size) / 2;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (onPhoto != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 68,
                  height: 44,
                  child: LinkRow(label: linkLabel, onTap: onPhoto),
                ),
              Positioned(
                left: left,
                top: 0,
                child: Semantics(
                  button: onPhoto != null,
                  label: linkLabel,
                  value: avatar.uploading ? l.profilePhotoUploading : null,
                  onTap: onPhoto,
                  excludeSemantics: true,
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onPhoto, child: face),
                ),
              ),
              // Camera badge: Cream ring r 14 and Blue r 12 at (+62, +62), camera 14 White.
              if (onPhoto != null)
                Positioned(
                  left: left + 48,
                  top: 48,
                  child: IgnorePointer(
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
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A field label (14/600 Navy) and an optional counter (13/400, right) on the baseline 15 of a
/// 20 px row.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.counter, this.counterColor = AppColors.slate});

  final String label;
  final String? counter;
  final Color counterColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: counter == null ? 0 : 64,
            top: 15 - AppText.label.baselineInLine,
            child: FText(label, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (counter != null)
            Positioned(
              right: 0,
              top: 15 - AppText.notice.baselineInLine,
              child: FText(counter!, style: AppText.notice, color: counterColor, maxLines: 1),
            ),
        ],
      ),
    );
  }
}

/// A one-line Notice helper whose text comes from the server's limits; it keeps its line while
/// they load.
class _Helper extends StatelessWidget {
  const _Helper({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) =>
      text == null ? SizedBox(height: AppText.notice.lineHeight) : FText(text!, style: AppText.notice);
}

/// "Age 28" (`age_pill()`): 26 high, Blue Tint, radius 13, 13/600 Blue on the baseline 17.5,
/// 10 px on each side.
class _AgePill extends StatelessWidget {
  const _AgePill({required this.label});

  final String label;

  static final _style = AppText.notice.copyWith(weight: FontWeight.w600, color: AppColors.blue);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: FrnduPickerField.accessoryHeight,
      decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(13)),
      // A whole-pixel width with the label centered, as the generator rounds the pill.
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

/// "Have a referral code?" (14/600 Blue on the baseline 27 of a 44 px row) with a 20 px chevron
/// 6 px after it.
class _ReferralToggle extends StatelessWidget {
  const _ReferralToggle({required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Align(
            alignment: Alignment.topLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The chevron 6 px after the label's whole-pixel width.
                IntrinsicWidth(
                  stepWidth: 1,
                  child: BaselineBox(
                    baseline: 27,
                    style: AppText.label,
                    child: FText(label, style: AppText.label, color: AppColors.blue, maxLines: 1),
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LucideIcon(
                    open ? LucideGlyph.chevronUp : LucideGlyph.chevronDown,
                    size: 20,
                    color: AppColors.blue,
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
