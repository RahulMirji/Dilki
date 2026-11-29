import 'dart:async';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The nickname's length as the counter and the limit count it: user-perceived characters.
int editNicknameLength(String nickname) => nickname.characters.length;

/// An absent saved name starts an empty editable draft, never a display placeholder.
String _nicknameOf(MyProfile profile) => switch (profile.nickname) {
  null => '',
  final name => name,
};

/// The nickname rules the server enforces on `PATCH /users/me` (letters, numbers, spaces,
/// underscore; at least 3).
const editNicknameMinLength = 3;
final _nicknameChars = RegExp(r'^[\p{L}\p{M}\p{N}_ ]+$', unicode: true);

/// Why the nickname cannot be saved.
enum NicknameProblem { invalid, rejected }

/// The photo as the form will save it.
sealed class EditPhoto {
  const EditPhoto();
}

/// The photo the account has (`avatar_url`, null for none).
class EditPhotoCurrent extends EditPhoto {
  const EditPhotoCurrent();
}

class EditPhotoUploading extends EditPhoto {
  const EditPhotoUploading(this.bytes);

  final Uint8List bytes;
}

class EditPhotoReady extends EditPhoto {
  const EditPhotoReady({required this.bytes, required this.uploadId});

  final Uint8List bytes;
  final String uploadId;
}

class EditPhotoRemoved extends EditPhoto {
  const EditPhotoRemoved();
}

class EditPhotoPreset extends EditPhoto {
  const EditPhotoPreset(this.preset);

  final PresetAvatarTheme preset;
}

/// What a save ended with, for the screen to show.
enum SaveOutcome { saved, failed, invalid }

sealed class EditProfileState {
  const EditProfileState();
}

class EditProfileLoading extends EditProfileState {
  const EditProfileLoading();
}

class EditProfileFailed extends EditProfileState {
  const EditProfileFailed(this.failure);

  final AppFailure failure;
}

class EditProfileReady extends EditProfileState {
  const EditProfileReady({
    required this.profile,
    required this.options,
    required this.nickname,
    required this.stateCode,
    required this.languageCodes,
    required this.photo,
    this.nicknameProblem,
    this.saving = false,
    this.canPersist = true,
    this.personalPhoto,
  });

  /// As loaded (or as last saved).
  final MyProfile profile;
  final ProfileOptions options;

  /// The draft.
  final String nickname;
  final String? stateCode;
  final List<String> languageCodes;
  final EditPhoto photo;

  /// Retains the personal/empty choice while the carousel previews a character.
  final EditPhoto? personalPhoto;

  final NicknameProblem? nicknameProblem;
  final bool saving;
  final bool canPersist;

  bool get _languagesChanged {
    final a = languageCodes.toSet();
    final b = profile.languageCodes.toSet();
    return a.length != b.length || !a.containsAll(b);
  }

  /// The nickname as it is saved: without the spaces around it.
  String get _nickname => nickname.trim();

  /// The draft differs from what is saved.
  bool get dirty =>
      _nickname != _nicknameOf(profile) ||
      stateCode != profile.stateCode ||
      _languagesChanged ||
      photo is EditPhotoReady ||
      photo is EditPhotoUploading ||
      (photo is EditPhotoPreset && (photo as EditPhotoPreset).preset.id != profile.avatarPresetId) ||
      (photo is EditPhotoRemoved && profile.avatarUrl != null);

  bool get uploading => photo is EditPhotoUploading;

  /// Save is offered: something changed, nothing is uploading, the draft is valid.
  bool get canSave =>
      canPersist &&
      dirty &&
      !uploading &&
      !saving &&
      nicknameProblem == null &&
      languageCodes.length >= options.languagesMin &&
      languageCodes.length <= options.languagesMax;

  ProfileChange get change => ProfileChange(
    nickname: _nickname == _nicknameOf(profile) ? null : _nickname,
    stateCode: stateCode == profile.stateCode ? null : stateCode,
    languageCodes: _languagesChanged ? languageCodes : null,
    avatar: switch (photo) {
      EditPhotoReady(:final uploadId) => AvatarReplace(uploadId),
      EditPhotoRemoved() when profile.avatarUrl != null => const AvatarRemove(),
      EditPhotoPreset(:final preset) when preset.id != profile.avatarPresetId => AvatarPresetReplace(preset.id),
      _ => null,
    },
  );

  EditProfileReady copyWith({
    MyProfile? profile,
    String? nickname,
    String? stateCode,
    List<String>? languageCodes,
    EditPhoto? photo,
    NicknameProblem? Function()? nicknameProblem,
    bool? saving,
    EditPhoto? Function()? personalPhoto,
  }) => EditProfileReady(
    profile: profile ?? this.profile,
    options: options,
    nickname: nickname ?? this.nickname,
    stateCode: stateCode ?? this.stateCode,
    languageCodes: languageCodes ?? this.languageCodes,
    photo: photo ?? this.photo,
    nicknameProblem: nicknameProblem == null ? this.nicknameProblem : nicknameProblem(),
    saving: saving ?? this.saving,
    canPersist: canPersist,
    personalPhoto: personalPhoto == null ? this.personalPhoto : personalPhoto(),
  );
}

/// 40.1 Edit Profile: loads `GET /users/me` with the 06 options, keeps the draft, saves the
/// changed fields with `PATCH /users/me`.
class EditProfileController extends Notifier<EditProfileState> {
  int _upload = 0;

  @override
  EditProfileState build() {
    unawaited(Future.microtask(load));
    return const EditProfileLoading();
  }

  EditProfileReady? get _ready => switch (state) {
    final EditProfileReady r => r,
    _ => null,
  };

  Future<void> load() async {
    state = const EditProfileLoading();
    try {
      final profileLoad = ref.read(myProfileRepositoryProvider).load();
      final optionsLoad = ref.read(profileApiProvider).options();
      // Both run at once; a failure of either fails the page.
      unawaited(optionsLoad.then<void>((_) {}, onError: (Object _) {}));
      final profile = await profileLoad;
      final options = await optionsLoad;
      if (!ref.mounted) return;
      state = EditProfileReady(
        profile: profile,
        options: options,
        nickname: _nicknameOf(profile),
        stateCode: profile.stateCode,
        languageCodes: profile.languageCodes,
        photo: const EditPhotoCurrent(),
        personalPhoto: profile.avatarPresetId == null ? const EditPhotoCurrent() : null,
        canPersist: ref.read(myProfileRepositoryProvider).canUpdate,
      );
    } on AppFailure catch (f) {
      if (!ref.mounted) return;
      state = EditProfileFailed(f);
    }
  }

  /// Checks the characters and length as typed; the server's filter answers on save.
  void setNickname(String value) {
    final r = _ready;
    if (r == null || r.saving) return;
    final length = editNicknameLength(value.trim());
    final valid =
        length >= editNicknameMinLength && length <= r.options.nicknameMaxLength && _nicknameChars.hasMatch(value);
    state = r.copyWith(nickname: value, nicknameProblem: () => valid ? null : NicknameProblem.invalid);
  }

  void setStateCode(String code) {
    final r = _ready;
    if (r == null || r.saving || r.options.stateByCode(code) == null) return;
    state = r.copyWith(stateCode: code);
  }

  /// Adds or removes a language within the server's limits.
  void toggleLanguage(String code) {
    final r = _ready;
    if (r == null || r.saving) return;
    final choices = r.options.editableLanguages.map((language) => language.code).toSet();
    if (!choices.contains(code)) return;
    final list = [...r.languageCodes];
    if (list.contains(code)) {
      list.remove(code);
    } else if (list.length < r.options.languagesMax) {
      list.add(code);
    } else {
      return;
    }
    state = r.copyWith(languageCodes: list);
  }

  void removePhoto() {
    final r = _ready;
    if (r == null || r.saving) return;
    _upload++;
    if (r.photo is EditPhotoReady && r.profile.avatarPresetId != null) {
      state = r.copyWith(photo: const EditPhotoCurrent(), personalPhoto: () => null);
    } else {
      state = r.copyWith(photo: const EditPhotoRemoved(), personalPhoto: () => const EditPhotoRemoved());
    }
  }

  void restorePersonalPhoto() {
    final r = _ready;
    if (r == null || r.saving || r.personalPhoto == null) return;
    _upload++;
    state = r.copyWith(photo: r.personalPhoto);
  }

  void selectPreset(PresetAvatarTheme preset) {
    final r = _ready;
    if (r == null || r.saving || !AvatarPalette.presets.contains(preset) || preset.gender != r.profile.gender?.wire) {
      return;
    }
    _upload++;
    state = r.copyWith(photo: EditPhotoPreset(preset));
  }

  /// Uploads a cropped photo; a failure goes back to the photo before. Returns false then.
  Future<bool> uploadPhoto(Uint8List jpeg) async {
    final r = _ready;
    if (r == null || r.saving) return false;
    final before = r.photo;
    final run = ++_upload;
    state = r.copyWith(photo: EditPhotoUploading(jpeg));
    try {
      final result = await ref
          .read(uploaderProvider)
          .upload(purpose: UploadPurpose.avatar, bytes: jpeg, contentType: UploadMediaType.jpeg);
      final now = _ready;
      if (!ref.mounted || run != _upload || now == null) return false;
      if (result.state != UploadState.ready) {
        state = now.copyWith(photo: before);
        return false;
      }
      state = now.copyWith(
        photo: EditPhotoReady(bytes: jpeg, uploadId: result.uploadId),
        personalPhoto: () => EditPhotoReady(bytes: jpeg, uploadId: result.uploadId),
      );
      return true;
    } on AppFailure {
      final now = _ready;
      if (ref.mounted && run == _upload && now != null) state = now.copyWith(photo: before);
      return false;
    }
  }

  /// Sends the changed fields. A refused nickname stays on the form as its message.
  Future<SaveOutcome?> save() async {
    final r = _ready;
    if (r == null || !r.canSave) return null;
    state = r.copyWith(saving: true);
    try {
      final saved = await ref.read(myProfileRepositoryProvider).update(r.change);
      if (!ref.mounted) return SaveOutcome.saved;
      state = EditProfileReady(
        profile: saved,
        options: r.options,
        nickname: _nicknameOf(saved),
        stateCode: saved.stateCode,
        languageCodes: saved.languageCodes,
        photo: const EditPhotoCurrent(),
        personalPhoto: saved.avatarPresetId == null ? const EditPhotoCurrent() : null,
        canPersist: r.canPersist,
      );
      return SaveOutcome.saved;
    } on AppFailure catch (f) {
      if (!ref.mounted) return SaveOutcome.failed;
      final now = _ready ?? r;
      final problem = switch (f) {
        ApiFailure(code: MyProfileRepository.nicknameRejected) => NicknameProblem.rejected,
        ApiFailure(code: MyProfileRepository.nicknameInvalid) => NicknameProblem.invalid,
        _ => null,
      };
      state = now.copyWith(saving: false, nicknameProblem: problem == null ? null : () => problem);
      return problem == null ? SaveOutcome.failed : SaveOutcome.invalid;
    }
  }
}

final editProfileControllerProvider = NotifierProvider.autoDispose<EditProfileController, EditProfileState>(
  EditProfileController.new,
);
