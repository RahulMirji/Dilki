import 'dart:async';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/avatar_draft_repository.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The profile photo of the form.
sealed class AvatarState {
  const AvatarState();
}

/// No photo: the initial (or the default icon) shows.
class NoAvatar extends AvatarState {
  const NoAvatar();
}

/// The photo is being prepared or uploaded. A bounded [preview] is shown when available;
/// raw picked bytes are never decoded for preview before the size and pixel checks.
class AvatarUploading extends AvatarState {
  const AvatarUploading(this.preview);

  final Uint8List? preview;
}

/// The server approved the photo. The form keeps its local [preview] until profile completion.
class AvatarReady extends AvatarState {
  const AvatarReady(this.preview, this.uploadId);

  final Uint8List preview;
  final String uploadId;
}

/// A bounded prepared photo waiting for a successful upload. Kept in memory for retry;
/// Complete Setup waits for approval, a preset choice or explicit removal.
class AvatarTaken extends AvatarState {
  const AvatarTaken(this.preview);

  final Uint8List preview;
}

/// A reviewed catalogue avatar is selected by ID, without uploading its bundled preview.
class AvatarPreset extends AvatarState {
  const AvatarPreset(this.preview, this.presetId);
  final Uint8List preview;
  final String presetId;
}

/// Moderation refused the photo (Avatar-Rejected): the default avatar and the message.
class AvatarRejected extends AvatarState {
  const AvatarRejected();
}

/// Why the nickname cannot be used, from the server's filter.
enum NicknameProblem {
  /// `PROFILE_NICKNAME_REJECTED`: contact details or blocked words.
  rejected,

  /// `PROFILE_NICKNAME_INVALID`: length or characters outside the rules.
  invalid,
}

class BasicProfileState {
  const BasicProfileState({
    this.nickname = '',
    this.nicknameProblem,
    this.dateOfBirth,
    this.stateCode,
    this.languages = const [],
    this.referralOpen = false,
    this.referral = '',
    this.referralInvalid = false,
    this.avatar = const NoAvatar(),
    this.saving = false,
    this.failed = false,
    this.failure,
  });

  final String nickname;
  final NicknameProblem? nicknameProblem;

  /// A calendar date.
  final DateTime? dateOfBirth;
  final String? stateCode;

  /// Codes of the chosen languages, in the order they were picked.
  final List<String> languages;
  final bool referralOpen;
  final String referral;

  /// The code failed the length check or the server refused it. It does not block the save;
  /// the save leaves the code out ("You can still continue").
  final bool referralInvalid;
  final AvatarState avatar;
  final bool saving;

  /// The last save or upload failed (the Error banner).
  final bool failed;
  final AppFailure? failure;

  BasicProfileState copyWith({
    String? nickname,
    NicknameProblem? Function()? nicknameProblem,
    DateTime? dateOfBirth,
    String? stateCode,
    List<String>? languages,
    bool? referralOpen,
    String? referral,
    bool? referralInvalid,
    AvatarState? avatar,
    bool? saving,
    bool? failed,
    AppFailure? failure,
  }) => BasicProfileState(
    nickname: nickname ?? this.nickname,
    nicknameProblem: nicknameProblem != null ? nicknameProblem() : this.nicknameProblem,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    stateCode: stateCode ?? this.stateCode,
    languages: languages ?? this.languages,
    referralOpen: referralOpen ?? this.referralOpen,
    referral: referral ?? this.referral,
    referralInvalid: referralInvalid ?? this.referralInvalid,
    avatar: avatar ?? this.avatar,
    saving: saving ?? this.saving,
    failed: failed ?? this.failed,
    failure: failed == false ? null : failure ?? this.failure,
  );
}

/// Whole years from [dateOfBirth] to [today] (the age pill next to the date).
int ageOn(DateTime dateOfBirth, DateTime today) {
  final birthdayPassed =
      today.month > dateOfBirth.month || (today.month == dateOfBirth.month && today.day >= dateOfBirth.day);
  return today.year - dateOfBirth.year - (birthdayPassed ? 0 : 1);
}

/// The nickname's length as the counter and the limit count it: user-perceived characters.
int nicknameLength(String nickname) => nickname.characters.length;

/// Cuts the camera's photo to the square JPEG 06 keeps. Tests replace it (decoding needs the
/// engine).
final avatarEncoderProvider = Provider<Future<Uint8List> Function(Uint8List picked, AvatarRules rules)>(
  (ref) =>
      (picked, rules) => centerSquareJpeg(picked, maxDimension: rules.maxDimension, maxBytes: rules.maxBytes),
);

class BasicProfileController extends Notifier<BasicProfileState> {
  @override
  BasicProfileState build() => const BasicProfileState();

  ProfileApi get _api => ref.read(profileApiProvider);

  /// Increments when a photo is replaced or removed, so an older upload's result is dropped.
  int _avatarRun = 0;
  Future<void> _draftWrites = Future.value();
  Future<String>? _ownerLookup;

  Future<String> _ownerAccountId() => _ownerLookup ??= _api.accountId().catchError((Object error, StackTrace stack) {
    _ownerLookup = null;
    Error.throwWithStackTrace(error, stack);
  });

  Future<void> restoreAvatar() async {
    if (state.avatar is! NoAvatar) return;
    final run = _avatarRun;
    state = state.copyWith(avatar: const AvatarUploading(null));
    try {
      final userId = await _ownerAccountId();
      if (!ref.mounted || run != _avatarRun) return;
      final draft = await ref.read(avatarDraftRepositoryProvider).restore(userId);
      if (!ref.mounted || run != _avatarRun || draft == null) return;
      _avatarRun++;
      state = state.copyWith(
        avatar: draft.presetId != null
            ? AvatarPreset(draft.preview, draft.presetId!)
            : AvatarReady(draft.preview, draft.uploadId!),
      );
    } on Object {
      // Draft/network/storage errors never replace a current selection or block profile entry.
    } finally {
      if (ref.mounted && run == _avatarRun && state.avatar is AvatarUploading) {
        state = state.copyWith(avatar: const NoAvatar());
      }
    }
  }

  Future<void> _persistAvatar({String? uploadId, String? presetId, bool clear = false}) {
    _draftWrites = _draftWrites
        .then((_) async {
          if (!ref.mounted) return;
          final userId = await _ownerAccountId();
          if (!ref.mounted) return;
          final drafts = ref.read(avatarDraftRepositoryProvider);
          if (clear) {
            await drafts.clear(userId);
          } else {
            await drafts.save(userId, uploadId: uploadId, presetId: presetId);
          }
        })
        .catchError((Object _) {
          // Persistence is best effort; authoritative profile saving still validates the selection.
        });
    return _draftWrites;
  }

  static NicknameProblem? _nicknameProblemOf(String code) => switch (code) {
    'PROFILE_NICKNAME_REJECTED' => NicknameProblem.rejected,
    'PROFILE_NICKNAME_INVALID' => NicknameProblem.invalid,
    _ => null,
  };

  void editNickname(String nickname) {
    if (nickname == state.nickname) return;
    state = state.copyWith(nickname: nickname, nicknameProblem: () => null);
  }

  /// The nickname field was left: ask the server's filter. A failed request shows nothing (the
  /// save checks again).
  Future<void> checkNickname() async {
    final nickname = state.nickname.trim();
    if (nickname.isEmpty) return;
    try {
      await _api.checkNickname(nickname);
    } on ApiFailure catch (f) {
      final problem = _nicknameProblemOf(f.code);
      if (problem != null && state.nickname.trim() == nickname) state = state.copyWith(nicknameProblem: () => problem);
    } on AppFailure {
      return;
    }
  }

  void setDateOfBirth(DateTime date) => state = state.copyWith(dateOfBirth: DateTime(date.year, date.month, date.day));

  void setStateCode(String code) => state = state.copyWith(stateCode: code);

  /// Adds or removes a language. Adding stops at [max] (the chips are disabled then).
  void toggleLanguage(String code, {required int max}) {
    final current = state.languages;
    if (current.contains(code)) {
      state = state.copyWith(
        languages: [
          for (final c in current)
            if (c != code) c,
        ],
      );
    } else if (current.length < max) {
      state = state.copyWith(languages: [...current, code]);
    }
  }

  void toggleReferral() => state = state.copyWith(referralOpen: !state.referralOpen);

  void editReferral(String code) {
    if (code == state.referral) return;
    state = state.copyWith(referral: code, referralInvalid: false);
  }

  /// The referral field was left: check the code's length (Launch has no server validation).
  void checkReferral(ReferralRules rules) {
    final code = state.referral.trim();
    if (code.isNotEmpty && !rules.accepts(code)) state = state.copyWith(referralInvalid: true);
  }

  /// Prepares the centered metadata-free square before showing its preview. A photo that
  /// cannot be read preserves the previous selection. [uploadPickedAvatar] sends the result.
  Future<Uint8List?> takeAvatar(Uint8List picked, AvatarRules rules) async {
    final run = ++_avatarRun;
    final previous = state.avatar;
    state = state.copyWith(avatar: const AvatarUploading(null), failed: false);
    try {
      final square = await ref.read(avatarEncoderProvider)(picked, rules);
      if (!ref.mounted || run != _avatarRun) return null;
      state = state.copyWith(avatar: AvatarTaken(square));
      return square;
    } on Object {
      if (!ref.mounted || run != _avatarRun) return null;
      state = state.copyWith(avatar: previous is AvatarUploading ? const NoAvatar() : previous);
    }
    return null;
  }

  /// Enforces the input cap, prepares the photo, uploads it and follows the server verdict.
  /// A newer selection or explicit removal invalidates every older asynchronous result.
  Future<void> uploadPickedAvatar(Uint8List picked, AvatarRules rules) async {
    if (picked.length > rules.maxInputBytes) {
      state = state.copyWith(failed: true);
      return;
    }
    final run = _avatarRun + 1;
    final prepared = await takeAvatar(picked, rules);
    if (!ref.mounted || run != _avatarRun) return;
    if (prepared == null) {
      state = state.copyWith(failed: true);
      return;
    }
    await uploadAvatar(prepared);
  }

  /// Drops a restored or previously saved preset that no longer matches the confirmed gender.
  bool dropMismatchedPreset(Set<String> validPresetIds) {
    if (state.avatar case AvatarPreset(:final presetId) when !validPresetIds.contains(presetId)) {
      _avatarRun++;
      state = state.copyWith(avatar: const NoAvatar());
      unawaited(_persistAvatar(clear: true));
      return true;
    }
    return false;
  }

  /// Pre-selects the first reviewed gender preset on entry when no avatar draft exists yet.
  void seedDefaultPreset(Uint8List preview, String id) {
    if (state.avatar is! NoAvatar) return;
    _avatarRun++;
    state = state.copyWith(avatar: AvatarPreset(preview, id), failed: false);
  }

  Future<void> selectPreset(Uint8List preview, String id) async {
    _avatarRun++;
    state = state.copyWith(avatar: AvatarPreset(preview, id), failed: false);
    await _persistAvatar(presetId: id);
  }

  Future<void> uploadAvatar(Uint8List jpeg) async {
    final run = ++_avatarRun;
    final previous = state.avatar;
    state = state.copyWith(avatar: AvatarUploading(jpeg), failed: false);
    try {
      final result = await ref
          .read(uploaderProvider)
          .upload(purpose: UploadPurpose.avatar, bytes: jpeg, contentType: UploadMediaType.jpeg);
      if (!ref.mounted || run != _avatarRun) return;
      state = state.copyWith(
        avatar: result.state == UploadState.ready ? AvatarReady(jpeg, result.uploadId) : const AvatarRejected(),
      );
      if (result.state == UploadState.ready) await _persistAvatar(uploadId: result.uploadId);
    } on AppFailure catch (failure) {
      if (!ref.mounted || run != _avatarRun) return;
      state = state.copyWith(
        avatar: previous is AvatarReady || previous is AvatarPreset ? previous : AvatarTaken(jpeg),
        failed: failure is! CancelledFailure,
        failure: failure,
      );
    }
  }

  void photoFailed() => state = state.copyWith(failed: true);

  void removeAvatar() {
    _avatarRun++;
    state = state.copyWith(avatar: const NoAvatar());
    unawaited(_persistAvatar(clear: true));
  }

  bool canSave({required ProfileOptions? options, required bool online}) {
    if (options == null || !online || state.saving) return false;
    final nickname = state.nickname.trim();
    return nickname.isNotEmpty &&
        nicknameLength(nickname) <= options.nicknameMaxLength &&
        state.nicknameProblem == null &&
        state.dateOfBirth != null &&
        state.stateCode != null &&
        state.languages.length >= options.languagesMin &&
        state.languages.length <= options.languagesMax &&
        state.avatar is! AvatarUploading &&
        state.avatar is! AvatarTaken;
  }

  /// The referral code to send: only while the row is open and the code has the allowed length,
  /// never one that was marked invalid.
  String? _referralToSend(ProfileOptions options) {
    final rules = options.referral;
    final code = state.referral.trim();
    if (rules == null || !state.referralOpen || code.isEmpty || state.referralInvalid || !rules.accepts(code)) {
      return null;
    }
    return code;
  }

  /// Saves the profile. Returns the next session on success, null otherwise (the state then
  /// shows the field error or the Error banner).
  Future<SessionInfo?> save({required ProfileOptions options, required bool online}) async {
    if (!canSave(options: options, online: online)) return null;
    final avatar = state.avatar;
    final profile = ProfileSubmission(
      nickname: state.nickname.trim(),
      dateOfBirth: state.dateOfBirth!,
      stateCode: state.stateCode!,
      languageCodes: state.languages.isEmpty ? null : state.languages,
      avatarUploadId: avatar is AvatarReady ? avatar.uploadId : null,
      avatarPresetId: avatar is AvatarPreset ? avatar.presetId : null,
      referralCode: _referralToSend(options),
    );
    state = state.copyWith(saving: true, failed: false);
    try {
      final session = await _api.save(profile);
      if (ref.mounted) await _persistAvatar(clear: true);
      if (ref.mounted) state = state.copyWith(saving: false);
      return session;
    } on ApiFailure catch (f) {
      if (!ref.mounted) return null;
      if (f.code == 'LEGAL_ACCEPTANCE_REQUIRED') {
        try {
          final session = await ref.read(authRepositoryProvider).getSession();
          if (ref.mounted) state = state.copyWith(saving: false);
          return session;
        } on AppFailure {
          if (ref.mounted) state = state.copyWith(saving: false, failed: true);
          return null;
        }
      }
      final problem = _nicknameProblemOf(f.code);
      if (problem != null) {
        state = state.copyWith(saving: false, nicknameProblem: () => problem);
      } else if (f.code == 'PROFILE_REFERRAL_INVALID') {
        state = state.copyWith(saving: false, referralInvalid: true);
      } else {
        state = state.copyWith(saving: false, failed: true, failure: f);
      }
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(saving: false, failed: failure is! CancelledFailure, failure: failure);
    }
    return null;
  }
}

final basicProfileControllerProvider = NotifierProvider.autoDispose<BasicProfileController, BasicProfileState>(
  BasicProfileController.new,
);
