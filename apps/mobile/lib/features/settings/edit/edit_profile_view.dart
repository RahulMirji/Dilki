import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_avatar_picker.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _fieldHeight = DilkiInputBox.height * 0.9;

/// What the page body shows.
enum EditProfileBody { loading, failed, form }

/// The toasts of 40.1, above the bottom safe area.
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
    this.avatarGender,
    this.selectedAvatarPresetId,
    this.personalAvatar,
    this.canPersist = true,
    this.dirty = false,
  });

  final TextEditingController nicknameController;
  final FocusNode nicknameFocus;
  final int nicknameCount;
  final int nicknameMax;
  final String? nicknameError;
  final String? stateName;
  final DateTime? dateOfBirth;
  final int? age;

  /// Null when the account has no gender on record (the row is left out).
  final String? gender;
  final List<ProfileChoice> languages;
  final List<String> selectedLanguages;
  final int languagesMax;
  final ImageProvider? avatarImage;
  final String? avatarGender;
  final String? selectedAvatarPresetId;
  final ProfileAvatarUi? personalAvatar;
  final String? avatarInitial;
  final bool uploading;
  final bool canSave;
  final bool saving;
  final bool canPersist;
  final bool dirty;
}

/// 40.1 Edit Profile (`s401()` in `_gen/screens_h.py`): the shared onboarding avatar picker, the
/// nickname, State, locked date of birth and gender, languages, and the top save check.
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
    this.onAvatarPreset,
    this.onPersonalAvatar,
    this.onNicknameChanged,
    this.onState,
    this.onLocked,
    this.onLanguage,
    this.onSave,
    this.failure,
    this.photoFailure,
    this.photoMessage,
    this.saveFailure,
    this.onRetryPhoto,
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
  final ValueChanged<PresetAvatarTheme>? onAvatarPreset;
  final VoidCallback? onPersonalAvatar;
  final ValueChanged<String>? onNicknameChanged;
  final VoidCallback? onState;

  /// A locked row was tapped: true for the date of birth, false for gender.
  final ValueChanged<bool>? onLocked;
  final ValueChanged<String>? onLanguage;
  final VoidCallback? onSave;
  final AppFailure? failure;
  final AppFailure? photoFailure;
  final String? photoMessage;
  final AppFailure? saveFailure;
  final VoidCallback? onRetryPhoto;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final form = this.form;
    final topBar = DilkiTopBar(
      title: l.editProfileTitle,
      leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
      trailing: form == null
          ? null
          : ProfileEditButton(
              saveMode: true,
              changed: form.dirty,
              saving: form.saving,
              canSave: form.canSave && online,
              onSave: onSave,
            ),
    );
    final Widget content = switch (body) {
      EditProfileBody.loading => Center(
        child: Semantics(
          label: l.settingsLoading,
          child: const DilkiSpinner(color: AppColors.blue),
        ),
      ),
      EditProfileBody.failed => FailureStateRegion(
        child: FailureStateCard(
          title: l.editProfileLoadError,
          failure: failure,
          online: online,
          onRetry: onRetry,
          retryLabel: l.editProfileRetry,
          onBack: onBack,
          backLabel: l.editProfileGoBack,
        ),
      ),
      EditProfileBody.form => SingleChildScrollView(
        controller: scrollController,
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(0, 16, 0, mq.viewInsets.bottom + mq.padding.bottom + 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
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
              bottom: mq.padding.bottom + mq.viewInsets.bottom + 24,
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
    final editable = form.canPersist && !form.saving;
    final gender = form.gender;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final child in <Widget>[
          if (!form.canPersist) ...[PersistentBanner(message: l.profileEditingUnavailable), const SizedBox(height: 12)],
          if (!online) ...[
            PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
            const SizedBox(height: 12),
          ],
          if (host.saveFailure != null) ...[
            FailureStateCard(
              title: l.editProfileSaveFailedTitle,
              failure: host.saveFailure,
              online: online,
              onRetry: host.onSave,
              retryLabel: l.editProfileSave,
              compact: true,
            ),
            const SizedBox(height: 16),
          ],
          ProfileAvatarPicker(
            key: ValueKey(form.avatarGender),
            avatar: ProfileAvatarUi(
              photo: form.avatarImage,
              initial: form.avatarInitial,
              uploading: form.uploading,
              accepted: form.avatarImage != null,
            ),
            gender: form.avatarGender,
            selectedPresetId: form.selectedAvatarPresetId,
            personalAvatar: form.personalAvatar,
            onPersonal: editable && !form.uploading ? host.onPersonalAvatar : null,
            onPhoto: editable && !form.uploading ? host.onPhoto : null,
            onPreset: editable && !form.uploading ? host.onAvatarPreset : null,
          ),
          if (host.photoFailure != null || host.photoMessage != null) ...[
            const SizedBox(height: 12),
            if (host.photoFailure != null)
              FailureStateCard(
                title: l.editProfilePhotoFailedTitle,
                failure: host.photoFailure,
                online: online,
                onRetry: host.onRetryPhoto,
                retryLabel: l.editProfileRetry,
                compact: true,
              )
            else
              PersistentBanner(message: host.photoMessage!, variant: BannerVariant.error),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          _FieldLabel(
            label: l.profileNicknameLabel,
            counter: l.profileNicknameCount(form.nicknameCount, form.nicknameMax),
          ),
          const SizedBox(height: 4),
          DilkiTextInput(
            fieldHeight: _fieldHeight,
            controller: form.nicknameController,
            focusNode: form.nicknameFocus,
            hint: l.profileNicknameHint,
            semanticLabel: l.profileNicknameLabel,
            look: !editable
                ? DilkiInputLook.disabled
                : error == null
                ? DilkiInputLook.normal
                : DilkiInputLook.error,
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
            fieldHeight: _fieldHeight,
            look: editable ? DilkiInputLook.normal : DilkiInputLook.disabled,
            value: form.stateName,
            hint: l.profileStateHint,
            glyph: LucideGlyph.chevronDown,
            semanticLabel: l.profileStateLabel,
            onTap: editable ? host.onState : null,
          ),
          const SizedBox(height: 16),
          _FieldLabel(label: l.profileDobLabel),
          const SizedBox(height: 4),
          _LockedField(
            label: l.profileDobLabel,
            value: form.dateOfBirth == null ? l.dashMetricUnavailable : l.editProfileDobValue(form.dateOfBirth!),
            pill: form.age == null ? l.dashMetricUnavailable : l.profileAge(form.age!),
            onTap: host.onLocked == null ? null : () => host.onLocked!(true),
          ),
          const SizedBox(height: 16),
          _FieldLabel(label: l.editProfileGender),
          const SizedBox(height: 4),
          _LockedField(
            label: l.editProfileGender,
            value: gender ?? l.dashMetricUnavailable,
            onTap: host.onLocked == null ? null : () => host.onLocked!(false),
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
                  state: !editable
                      ? DilkiChipState.disabled
                      : form.selectedLanguages.contains(lang.code)
                      ? DilkiChipState.selected
                      : atLimit
                      ? DilkiChipState.disabled
                      : DilkiChipState.unselected,
                  onTap: () => host.onLanguage?.call(lang.code),
                ),
            ],
          ),
          const SizedBox(height: 24 - DilkiChip.touchPadding),
        ])
          Padding(
            padding: EdgeInsets.symmetric(horizontal: child is ProfileAvatarPicker ? 0 : 24),
            child: child,
          ),
      ],
    );
  }
}

/// A field label (15.4/600 Navy) and an optional counter (12/500 Slate, right).
/// Natural height keeps labels above their fields when text is enlarged.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.counter});

  final String label;
  final String? counter;

  static final _style = AppText.label.copyWith(
    size: AppText.label.size * 1.1,
    lineHeight: AppText.label.lineHeight * 1.1,
  );

  @override
  Widget build(BuildContext context) {
    final counter = this.counter;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: FText(label, style: _style)),
          if (counter != null) ...[
            const SizedBox(width: 12),
            FText(counter, style: AppText.caption, align: TextAlign.end),
          ],
        ],
      ),
    );
  }
}

/// An input-shaped locked value. Its label sits above the field, like Nickname and State.
class _LockedField extends StatelessWidget {
  const _LockedField({required this.label, required this.value, required this.onTap, this.pill});

  final String label;
  final String value;
  final String? pill;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tap(
    label: [label, value, ?pill].join(', '),
    onTap: onTap,
    child: Glass(
      radius: _fieldHeight / 2,
      shadow: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _fieldHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11.2),
          child: Row(
            children: [
              Expanded(child: FText(value, style: AppText.input)),
              if (pill != null) ...[const SizedBox(width: 12), _MutedPill(label: pill!)],
              const SizedBox(width: 12),
              const LucideIcon(LucideGlyph.lock, size: 20, color: AppColors.slate),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Read-only age, aligned at the field's trailing edge before the lock.
class _MutedPill extends StatelessWidget {
  const _MutedPill({required this.label});

  final String label;

  static final _style = AppText.notice.copyWith(weight: FontWeight.w600, color: AppColors.slate);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: AppColors.cardBorder, borderRadius: BorderRadius.circular(16)),
    child: FText(label, style: _style, align: TextAlign.center, maxLines: 1),
  );
}
