import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_controls.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_layout.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_avatar_picker.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

export 'package:dilki_mobile/shared/widgets/profile/profile_avatar_picker.dart' show ProfileAvatarUi;

/// Feedback between navigation and the page introduction.
enum ProfileBanner { error, offline }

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
    this.onLanguage,
    required this.onReferralToggle,
    required this.onReferralChanged,
    this.onPhoto,
    this.avatarGender,
    this.selectedAvatarPresetId,
    this.onAvatarPreset,
    this.banner,
    this.failure,
    this.actionLabel,
    this.nicknameEnabled = true,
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
  final AppFailure? failure;
  final String? actionLabel;
  final bool nicknameEnabled;
  final ProfileAvatarUi avatar;

  /// Takes a photo (opens the camera); null disables the edit control (no photo limits from the
  /// server).
  final VoidCallback? onPhoto;
  final String? avatarGender;
  final String? selectedAvatarPresetId;
  final ValueChanged<PresetAvatarTheme>? onAvatarPreset;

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
  final ValueChanged<String>? onLanguage;
  final VoidCallback onReferralToggle;
  final ValueChanged<String> onReferralChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return ProfileFormLayout(
      scrollController: scrollController,
      topBar: DilkiTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 5, total: 7, semanticLabel: l.stepOf(5, 7)),
      ),
      action: ProfileSubmitButton(
        label: actionLabel ?? (host ? l.profileContinue : l.profileCompleteSetup),
        onPressed: button == ButtonUi.disabled ? null : onSave,
        loading: button == ButtonUi.loading,
      ),
      banner: banner == null
          ? null
          : ProfileStatusBanner(
              message: banner == ProfileBanner.offline
                  ? l.offlineBanner
                  : FailureMessage.resolve(l, title: l.profileTitle, failure: failure).body,
              offline: banner == ProfileBanner.offline,
            ),
      children: [
        Semantics(
          header: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: FText(l.profileTitle, style: AppText.h1)),
              const SizedBox(width: 8),
              const CustomPaint(size: Size(24, 24), painter: _IntroAccentPainter()),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FText(host ? l.profileSubtitleHost : l.profileSubtitle, style: AppText.bodyLarge),
        const SizedBox(height: 12),
        ProfileFullWidth(
          child: ProfileAvatarPicker(
            key: ValueKey(avatarGender),
            avatar: avatar,
            onPhoto: onPhoto,
            gender: avatarGender,
            selectedPresetId: selectedAvatarPresetId,
            onPreset: onAvatarPreset,
          ),
        ),
        if (avatar.rejected) ...[const SizedBox(height: 8), InlineMessage(message: l.profilePhotoRejected)],
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: nicknameFocus,
          builder: (context, _) => _FieldLabel(
            label: l.profileNicknameLabel,
            glyph: LucideGlyph.user,
            counter: nicknameMax == null || (nicknameCount == 0 && !nicknameFocus.hasFocus)
                ? null
                : l.profileNicknameCount(nicknameCount, nicknameMax!),
            counterColor: nicknameMax != null && nicknameCount >= nicknameMax! ? AppColors.error : AppColors.slate,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: nicknameKey,
          child: ProfileTextInput(
            enabled: nicknameEnabled,
            controller: nicknameController,
            focusNode: nicknameFocus,
            hint: l.profileNicknameHint,
            label: l.profileNicknameLabel,
            error: nicknameError != null,
            onChanged: onNicknameChanged,
            inputFormatters: nicknameFormatters,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.nickname],
          ),
        ),
        if (nicknameError != null) ...[const SizedBox(height: 8), InlineMessage(message: nicknameError!)],
        const SizedBox(height: 16),
        _FieldLabel(label: l.profileDobLabel, glyph: LucideGlyph.calendar),
        const SizedBox(height: 4),
        ProfilePickerField(
          value: dateOfBirth,
          hint: l.profileDobHint,
          glyph: LucideGlyph.calendar,
          label: l.profileDobLabel,
          focused: datePickerOpen,
          onTap: minAge == null ? null : onDateOfBirth,
          accessory: age == null ? null : _AgePill(label: l.profileAge(age!)),
        ),
        if (minAge != null && dateOfBirth != null) ...[
          const SizedBox(height: 8),
          _Helper(text: l.profileDobHelper(minAge!)),
        ],
        const SizedBox(height: 16),
        _FieldLabel(label: l.profileStateLabel, glyph: LucideGlyph.mapPin),
        const SizedBox(height: 4),
        ProfilePickerField(
          value: stateName,
          hint: l.profileStateHint,
          glyph: LucideGlyph.chevronDown,
          label: l.profileStateLabel,
          focused: statePickerOpen,
          onTap: minAge == null ? null : onState,
        ),
        if (languages != null && languagesMin != null && languagesMax != null) ...[
          const SizedBox(height: 16),
          _FieldLabel(
            label: l.profileLanguagesLabel,
            glyph: LucideGlyph.globe,
            counter: l.profileLanguagesCount(selectedLanguages.length, languagesMax!),
          ),
          const SizedBox(height: 12),
          DilkiChipWrap(
            children: [
              for (final language in languages!)
                DilkiChip(
                  label: language.name,
                  state: selectedLanguages.contains(language.code)
                      ? DilkiChipState.selected
                      : onLanguage == null || selectedLanguages.length >= languagesMax!
                      ? DilkiChipState.disabled
                      : DilkiChipState.unselected,
                  onTap: () => onLanguage?.call(language.code),
                ),
            ],
          ),
        ],
        if (referralAvailable) ...[
          const SizedBox(height: 16),
          _ReferralToggle(label: l.profileReferralToggle, open: referralOpen, onTap: onReferralToggle),
          if (referralOpen) ...[
            const SizedBox(height: 8),
            KeyedSubtree(
              key: referralKey,
              child: ProfileTextInput(
                controller: referralController,
                focusNode: referralFocus,
                hint: l.profileReferralHint,
                label: l.profileReferralToggle,
                error: referralInvalid,
                onChanged: onReferralChanged,
                inputFormatters: referralFormatters,
                textCapitalization: TextCapitalization.characters,
              ),
            ),
            const SizedBox(height: 8),
            if (referralInvalid) InlineMessage(message: l.profileReferralInvalid),
          ],
        ],
      ],
    );
  }
}

class _IntroAccentPainter extends CustomPainter {
  const _IntroAccentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.blue
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(3, 9), const Offset(5, 1), paint);
    canvas.drawLine(const Offset(10, 14), const Offset(18, 6), paint);
    canvas.drawLine(const Offset(16, 22), const Offset(24, 21), paint);
  }

  @override
  bool shouldRepaint(_IntroAccentPainter oldDelegate) => false;
}

/// Natural-height labels and counters wrap with large type instead of using fixed baselines.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.glyph, this.counter, this.counterColor = AppColors.slate});

  final String label;
  final LucideGlyph glyph;
  final String? counter;
  final Color counterColor;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 24),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          LucideIcon(glyph, size: 20, color: AppColors.navy),
          const SizedBox(width: 8),
          Expanded(
            child: FText(label, style: AppText.button, color: AppColors.navy),
          ),
          if (counter != null) ...[
            const SizedBox(width: 8),
            FText(counter!, style: AppText.caption, color: counterColor),
          ],
        ],
      ),
    ),
  );
}

/// Reserve one helper line while the server's age limits load.
class _Helper extends StatelessWidget {
  const _Helper({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) => text == null ? const SizedBox.shrink() : FText(text!, style: AppText.notice);
}

/// Age remains a separate accessory, never overlaid on the selected date.
class _AgePill extends StatelessWidget {
  const _AgePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(8)),
    child: FText(label, style: AppText.caption, color: AppColors.blue),
  );
}

/// Optional referral disclosure keeps a full touch target and wraps translated labels.
class _ReferralToggle extends StatelessWidget {
  const _ReferralToggle({required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: open,
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.blue,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 48),
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Row(
        children: [
          Flexible(
            child: FText(label, style: AppText.label, color: AppColors.blue),
          ),
          const SizedBox(width: 8),
          LucideIcon(open ? LucideGlyph.chevronUp : LucideGlyph.chevronDown, size: 20, color: AppColors.blue),
        ],
      ),
    ),
  );
}
