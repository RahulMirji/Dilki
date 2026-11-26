import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart' show ageOn;
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_controller.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:dilki_mobile/shared/widgets/pickers/photo_source_sheet.dart';
import 'package:dilki_mobile/shared/widgets/pickers/state_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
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

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('40');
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
      _close();
    }
  }

  Future<void> _photo(AvatarRules rules) async {
    if (_photoBusy) return;
    _unfocus();
    final l = AppLocalizations.of(context);
    final choice = await showDilkiSheet<PhotoSourceChoice>(
      context,
      builder: (sheetContext) => EditPhotoSheet(onSelect: (c) => Navigator.of(sheetContext).pop(c)),
    );
    if (choice == null || !mounted) return;
    if (choice == PhotoSourceChoice.remove) {
      _ctrl.removePhoto();
      return;
    }
    _photoBusy = true;
    try {
      var source = choice == PhotoSourceChoice.camera ? PhotoSource.camera : PhotoSource.gallery;
      while (mounted) {
        // Twice the output size, so zooming in on the crop keeps full resolution.
        final bytes = await ref.read(photoPickerProvider).pick(source, maxDimension: rules.maxDimension * 2);
        if (bytes == null || !mounted) return;
        final image = await decodePhoto(bytes);
        if (!mounted) {
          image.dispose();
          return;
        }
        final outcome = await pushCropScreen(
          context,
          image: image,
          maxDimension: rules.maxDimension,
          maxBytes: rules.maxBytes,
          labels: CropLabels(
            close: l.profileClose,
            hint: l.profileCropHint,
            usePhoto: l.profileUsePhoto,
            chooseAnother: l.profileChooseAnother,
            area: l.profileCropArea,
          ),
        );
        switch (outcome) {
          case CropUsed(:final jpeg):
            final ok = await _ctrl.uploadPhoto(jpeg);
            if (!ok && mounted) _showToast(EditProfileToast.photoFailed);
            return;
          case CropChooseAnother():
            source = PhotoSource.gallery;
          case CropFailed() || null:
            return;
        }
      }
    } on Object {
      // A photo the platform could not give or decode: the form keeps the photo it had.
      if (mounted) _showToast(EditProfileToast.photoFailed);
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
    if (picked != null && mounted) _ctrl.setStateCode(picked.id);
  }

  Future<void> _save() async {
    _unfocus();
    final outcome = await _ctrl.save();
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case SaveOutcome.saved:
        _showToast(EditProfileToast.saved);
        _leaving = true;
        await Future<void>.delayed(_toastDuration);
        if (mounted) _close();
      case SaveOutcome.failed:
        _showToast(EditProfileToast.saveFailed);
      case SaveOutcome.invalid:
        break;
    }
  }

  ImageProvider? _avatarImage(EditProfileReady r) {
    final bytes = switch (r.photo) {
      EditPhotoUploading(:final bytes) || EditPhotoReady(:final bytes) => bytes,
      EditPhotoCurrent() || EditPhotoRemoved() => null,
    };
    if (bytes == null) {
      _previewBytes = null;
      _preview = null;
      final url = r.profile.avatarUrl;
      return r.photo is EditPhotoCurrent ? accountAvatarImage(ref, url) : null;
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
      EditProfileFailed() => EditProfileView(
        body: EditProfileBody.failed,
        online: online,
        onBack: () => unawaited(_back()),
        onRetry: () => unawaited(_ctrl.load()),
      ),
      final EditProfileReady r => EditProfileView(
        body: EditProfileBody.form,
        online: online,
        toast: _toast,
        scrollController: _scroll,
        form: EditProfileForm(
          nicknameController: _nickname,
          nicknameFocus: _nicknameFocus,
          nicknameCount: editNicknameLength(r.nickname),
          nicknameMax: r.options.nicknameMaxLength,
          nicknameError: _nicknameError(l, r.nicknameProblem),
          stateName: r.options.stateByCode(r.stateCode)?.name,
          dateOfBirth: r.profile.dateOfBirth,
          age: ageOn(r.profile.dateOfBirth, today),
          gender: switch (r.profile.gender) {
            Gender.male => l.genderMale,
            Gender.female => l.genderFemale,
            null => null,
          },
          languages: r.options.languages,
          selectedLanguages: r.languageCodes,
          languagesMax: r.options.languagesMax,
          avatarImage: _avatarImage(r),
          avatarInitial: r.nickname.trim().isEmpty ? null : r.nickname.trim().characters.first.toUpperCase(),
          uploading: r.uploading,
          canSave: r.canSave,
          saving: r.saving,
        ),
        onBack: () => unawaited(_back()),
        onRetry: () => unawaited(_ctrl.load()),
        onPhoto: r.options.avatar == null ? null : () => unawaited(_photo(r.options.avatar!)),
        onNicknameChanged: _ctrl.setNickname,
        onState: () => unawaited(_pickState(r)),
        onLocked: (dob) => _showToast(dob ? EditProfileToast.dobLocked : EditProfileToast.genderLocked),
        onLanguage: _ctrl.toggleLanguage,
        onSave: () => unawaited(_save()),
      ),
    };

    final dirty = s is EditProfileReady && s.dirty && !_leaving;
    return PopScope(
      canPop: !dirty,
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
