import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/avatar_choice_sheet.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart'
    show ageOn, avatarEncoderProvider;
import 'package:dilki_mobile/features/onboarding/profile/camera/avatar_camera_screen.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_controller.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_view.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/pickers/state_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_avatar_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 40.1 Edit Profile, pushed from 40. Saves the changed fields with `PATCH /users/me`, shows
/// "Profile updated" and goes back; leaving with unsaved edits asks first.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nickname = TextEditingController();
  final _nicknameFocus = FocusNode();
  final _scroll = ScrollController();
  Timer? _toastTimer;
  EditProfileToast? _toast;
  bool _dialogOpen = false;
  bool _photoBusy = false;
  bool _leaving = false;
  bool _closing = false;
  Uint8List? _previewBytes;
  ImageProvider? _preview;

  /// How long a toast stays; the saved toast shows this long before the page closes.
  static const _toastDuration = Duration(milliseconds: 1500);

  EditProfileController get _ctrl => ref.read(editProfileControllerProvider.notifier);

  @override
  void dispose() {
    _toastTimer?.cancel();
    _nickname.dispose();
    _nicknameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  void _showToast(EditProfileToast toast) {
    _toastTimer?.cancel();
    setState(() => _toast = toast);
    _toastTimer = Timer(_toastDuration, () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _syncNickname(String value) {
    if (_nickname.text == value) return;
    _nickname.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  Future<void> _close() async {
    setState(() => _closing = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen(isApprovedHostOrNull(ref.read(sessionProvider)) ? '26' : '40');
    }
  }

  /// Asks before unsaved edits are dropped. Returns true when the page may close.
  Future<bool> _confirmLeave() async {
    if (_dialogOpen) return false;
    final s = ref.read(editProfileControllerProvider);
    if (s is! EditProfileReady || !s.dirty) return true;
    _dialogOpen = true;
    final discard = await showDilkiDialog<bool>(
      context,
      barrierDismissible: false,
      builder: (ctx) {
        final l = AppLocalizations.of(ctx);
        return DilkiDialog(
          title: l.editProfileUnsavedTitle,
          body: l.editProfileUnsavedBody,
          actions: [
            DilkiButton(
              label: l.editProfileDiscard,
              kind: DilkiButtonKind.destructive,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            DilkiButton(
              label: l.editProfileKeepEditing,
              kind: DilkiButtonKind.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ],
        );
      },
    );
    _dialogOpen = false;
    return mounted && (discard ?? false);
  }

  Future<void> _back() async {
    _unfocus();
    if (_leaving) return;
    // A save in flight finishes first: Discard then would close the page and save anyway.
    final s = ref.read(editProfileControllerProvider);
    if (s is EditProfileReady && s.saving) return;
    if (await _confirmLeave() && mounted) {
      _leaving = true;
      await _close();
    }
  }

  Future<void> _photo(AvatarRules rules) async {
    if (_photoBusy) return;
    _unfocus();
    _photoBusy = true;
    try {
      final current = ref.read(editProfileControllerProvider);
      if (current is! EditProfileReady || current.saving || current.uploading) return;
      final hasPersonalPhoto =
          current.photo is EditPhotoReady ||
          (current.photo is EditPhotoCurrent &&
              current.profile.avatarUrl != null &&
              current.profile.avatarPresetId == null);
      final choice = await showAvatarChoiceSheet(context, hasAvatar: hasPersonalPhoto);
      if (choice == null || !mounted || _leaving) return;
      final Uint8List? picked;
      switch (choice) {
        case TakePhotoAction():
          picked = await pushAvatarCamera(context);
        case PickGalleryAction():
          picked = await ref.read(photoPickerProvider).pick(PhotoSource.gallery, maxDimension: rules.maxDimension);
        case RemovePhotoAction():
          _ctrl.removePhoto();
          return;
        case RetryPhotoAction():
          return;
      }
      if (picked == null || !mounted || _leaving) return;
      if (picked.length > rules.maxInputBytes) {
        _ctrl.reportPhotoIssue(EditPhotoIssue.tooLarge);
        return;
      }
      final jpeg = await ref.read(avatarEncoderProvider)(picked, rules);
      if (!mounted || _leaving) return;
      await _ctrl.uploadPhoto(jpeg);
    } on CancelledFailure {
      // Closing the picker is not a failed upload.
    } on UnexpectedFailure catch (error) {
      if (mounted) {
        _ctrl.reportPhotoIssue(
          error.detail == 'photo exceeds input size limit' ? EditPhotoIssue.tooLarge : EditPhotoIssue.unreadable,
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        final denied = {
          'photo_access_denied',
          'photo_access_restricted',
          'camera_access_denied',
          'camera_access_restricted',
        }.contains(error.code);
        _ctrl.reportPhotoIssue(denied ? EditPhotoIssue.permission : EditPhotoIssue.unreadable);
      }
    } on Object {
      // A photo the platform could not give or decode: the form keeps the photo it had.
      if (mounted) _ctrl.reportPhotoIssue(EditPhotoIssue.unreadable);
    } finally {
      _photoBusy = false;
    }
  }

  Future<void> _pickState(EditProfileReady r) async {
    _unfocus();
    final l = AppLocalizations.of(context);
    final states = r.options.states;
    final selected = states.indexWhere((s) => s.code == r.stateCode);
    final picked = await showStatePickerSheet(
      context,
      title: l.profileStateSheetTitle,
      searchHint: l.profileStateSearchHint,
      closeLabel: l.profileClose,
      options: [for (final s in states) PickerOption(id: s.code, label: s.name)],
      selectedId: r.stateCode,
      // Opens with the current state in view, five rows from the top.
      initialScrollOffset: selected < 5 ? 0 : (selected - 5) * StatePickerSheet.rowHeight,
    );
    if (picked != null && mounted && !_leaving) _ctrl.setStateCode(picked.id);
  }

  Future<void> _save() async {
    if (_leaving) return;
    _unfocus();
    final draft = ref.read(editProfileControllerProvider);
    final languagesChanged = draft is EditProfileReady && draft.change.languageCodes != null;
    final outcome = await _ctrl.save();
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case SaveOutcome.saved:
        final saved = ref.read(editProfileControllerProvider);
        if (saved is EditProfileReady) {
          if (ref.read(settingsProfileControllerProvider.exists)) {
            ref.read(settingsProfileControllerProvider.notifier).acceptSaved(saved.profile);
          }
          final shell = ref.read(shellControllerProvider.notifier);
          shell.acceptProfileIdentity(nickname: saved.profile.nickname, avatarUrl: saved.profile.avatarUrl);
          unawaited(shell.refresh(force: true));
          if (languagesChanged && ref.read(dashboardControllerProvider.exists)) {
            unawaited(ref.read(dashboardControllerProvider.notifier).refresh());
          }
        }
        _showToast(EditProfileToast.saved);
        _leaving = true;
        await Future<void>.delayed(_toastDuration);
        if (mounted) await _close();
      case SaveOutcome.failed:
        // Failure stays beside the form until another save or edit.
        break;
      case SaveOutcome.invalid:
        break;
    }
  }

  ImageProvider? _photoImage(EditPhoto photo, MyProfile profile) {
    final bytes = switch (photo) {
      EditPhotoUploading(:final bytes) || EditPhotoReady(:final bytes) => bytes,
      EditPhotoCurrent() || EditPhotoRemoved() || EditPhotoPreset() => null,
    };
    if (bytes == null) {
      _previewBytes = null;
      _preview = null;
      if (photo case EditPhotoPreset(:final preset)) return AssetImage(preset.assetPath);
      return photo is EditPhotoCurrent ? accountAvatarImage(ref, profile.avatarUrl) : null;
    }
    if (!identical(bytes, _previewBytes)) {
      _previewBytes = bytes;
      _preview = MemoryImage(bytes);
    }
    return _preview;
  }

  String? _nicknameError(AppLocalizations l, NicknameProblem? p) => switch (p) {
    NicknameProblem.invalid => l.editProfileNicknameInvalid,
    NicknameProblem.rejected => l.profileNicknameRejected,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    ref.listen<EditProfileState>(editProfileControllerProvider, (previous, next) {
      // Fill the field on load and after a save; typing keeps the field as the source.
      final reset = next is EditProfileReady && (previous is! EditProfileReady || previous.profile != next.profile);
      if (reset) _syncNickname(next.nickname);
    });
    final l = AppLocalizations.of(context);
    final s = ref.watch(editProfileControllerProvider);
    final online = isOnline(ref);
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);

    final view = switch (s) {
      EditProfileLoading() => EditProfileView(
        body: EditProfileBody.loading,
        online: online,
        onBack: () => unawaited(_back()),
        onRetry: () => unawaited(_ctrl.load()),
      ),
      EditProfileFailed(:final failure) => EditProfileView(
        body: EditProfileBody.failed,
        failure: failure,
        online: online,
        onBack: () => unawaited(_back()),
        onRetry: () => unawaited(_ctrl.load()),
      ),
      final EditProfileReady r => EditProfileView(
        body: EditProfileBody.form,
        online: online,
        toast: _toast,
        photoFailure: r.photoFailure,
        photoMessage: switch (r.photoIssue) {
          EditPhotoIssue.rejected => l.editProfilePhotoRejected,
          EditPhotoIssue.tooLarge => l.editProfilePhotoTooLarge,
          EditPhotoIssue.permission => l.editProfilePhotoPermission,
          EditPhotoIssue.unreadable => l.editProfilePhotoReadFailed,
          EditPhotoIssue.processing => l.editProfilePhotoProcessing,
          null => null,
        },
        saveFailure: r.saveFailure,
        onRetryPhoto: r.failedPhotoBytes == null ? null : () => unawaited(_ctrl.retryPhoto()),
        scrollController: _scroll,
        form: EditProfileForm(
          nicknameController: _nickname,
          nicknameFocus: _nicknameFocus,
          nicknameCount: editNicknameLength(r.nickname),
          nicknameMax: r.options.nicknameMaxLength,
          nicknameError: _nicknameError(l, r.nicknameProblem),
          stateName: r.options.stateByCode(r.stateCode)?.name,
          dateOfBirth: r.profile.dateOfBirth,
          age: r.profile.dateOfBirth == null ? null : ageOn(r.profile.dateOfBirth!, today),
          gender: switch (r.profile.gender) {
            Gender.male => l.genderMale,
            Gender.female => l.genderFemale,
            null => null,
          },
          languages: r.options.editableLanguages,
          selectedLanguages: r.languageCodes,
          languagesMax: r.options.languagesMax,
          avatarImage: _photoImage(r.photo, r.profile),
          personalAvatar: r.personalPhoto == null
              ? null
              : ProfileAvatarUi(
                  photo: _photoImage(r.personalPhoto!, r.profile),
                  initial: r.nickname.trim().isEmpty ? null : r.nickname.trim().characters.first.toUpperCase(),
                  accepted:
                      r.personalPhoto is EditPhotoReady ||
                      (r.personalPhoto is EditPhotoCurrent && r.profile.avatarUrl != null),
                ),
          avatarGender: r.profile.gender?.wire,
          selectedAvatarPresetId: switch (r.photo) {
            EditPhotoPreset(:final preset) => preset.id,
            EditPhotoCurrent() => r.profile.avatarPresetId,
            _ => null,
          },
          avatarInitial: r.nickname.trim().isEmpty ? null : r.nickname.trim().characters.first.toUpperCase(),
          uploading: r.uploading,
          canSave: r.canSave,
          saving: r.saving || _leaving,
          canPersist: r.canPersist,
          dirty: r.dirty,
        ),
        onBack: () => unawaited(_back()),
        onRetry: () => unawaited(_ctrl.load()),
        onPhoto: r.options.avatar == null ? null : () => unawaited(_photo(r.options.avatar!)),
        onAvatarPreset: r.options.avatar == null ? null : _ctrl.selectPreset,
        onPersonalAvatar: _ctrl.restorePersonalPhoto,
        onNicknameChanged: _ctrl.setNickname,
        onState: () => unawaited(_pickState(r)),
        onLocked: (dob) => _showToast(dob ? EditProfileToast.dobLocked : EditProfileToast.genderLocked),
        onLanguage: _ctrl.toggleLanguage,
        onSave: () => unawaited(_save()),
      ),
    };

    final dirty = s is EditProfileReady && s.dirty && !_leaving;
    return PopScope(
      canPop: _closing || (!dirty && !_leaving && !(s is EditProfileReady && s.saving)),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        // The body shrinks above the keyboard, so Save and the field being typed stay in view.
        child: Scaffold(body: view),
      ),
    );
  }
}
