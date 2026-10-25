import 'dart:typed_data';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:frndu_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';

/// The profile photo of the form.
sealed class AvatarState {
  const AvatarState();
}

/// No photo: the initial (or the default icon) shows.
class NoAvatar extends AvatarState {
  const NoAvatar();
}

/// The cropped JPEG is on its way (Avatar-Uploading). [preview] is shown under the ring.
class AvatarUploading extends AvatarState {
  const AvatarUploading(this.preview);

  final Uint8List preview;
}

/// The server accepted the photo. Only the owner sees it before moderation, so the local
/// [preview] is what 06 shows.
class AvatarReady extends AvatarState {
  const AvatarReady(this.preview, this.uploadId);

  final Uint8List preview;
  final String uploadId;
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

class BasicProfileController extends Notifier<BasicProfileState> {
  @override
  BasicProfileState build() => const BasicProfileState();

  ProfileApi get _api => ref.read(profileApiProvider);

  /// Increments when a photo is replaced or removed, so an older upload's result is dropped.
  int _avatarRun = 0;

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

  /// Uploads the cropped photo and follows it to the server's verdict.
  Future<void> uploadAvatar(Uint8List jpeg) async {
    final run = ++_avatarRun;
    final previous = state.avatar;
    state = state.copyWith(avatar: AvatarUploading(jpeg), failed: false);
    try {
      final result = await ref
          .read(uploaderProvider)
          .upload(purpose: UploadPurpose.avatar, bytes: jpeg, contentType: UploadMediaType.jpeg);
      if (run != _avatarRun) return;
      state = state.copyWith(
        avatar: result.state == UploadState.ready ? AvatarReady(jpeg, result.uploadId) : const AvatarRejected(),
      );
    } on AppFailure {
      if (run != _avatarRun) return;
      state = state.copyWith(avatar: previous is AvatarUploading ? const NoAvatar() : previous, failed: true);
    }
  }

  void removeAvatar() {
    _avatarRun++;
    state = state.copyWith(avatar: const NoAvatar());
  }

  bool canSave({required ProfileOptions? options, required bool online}) {
    if (options == null || !online || state.saving) return false;
    final nickname = state.nickname.trim();
    final count = state.languages.length;
    return nickname.isNotEmpty &&
        nicknameLength(nickname) <= options.nicknameMaxLength &&
        state.nicknameProblem == null &&
        state.dateOfBirth != null &&
        state.stateCode != null &&
        count >= options.languagesMin &&
        count <= options.languagesMax &&
        state.avatar is! AvatarUploading;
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
      languageCodes: state.languages,
      avatarUploadId: avatar is AvatarReady ? avatar.uploadId : null,
      referralCode: _referralToSend(options),
    );
    state = state.copyWith(saving: true, failed: false);
    try {
      final session = await _api.save(profile);
      state = state.copyWith(saving: false);
      return session;
    } on ApiFailure catch (f) {
      final problem = _nicknameProblemOf(f.code);
      if (problem != null) {
        state = state.copyWith(saving: false, nicknameProblem: () => problem);
      } else if (f.code == 'PROFILE_REFERRAL_INVALID') {
        state = state.copyWith(saving: false, referralInvalid: true);
      } else {
        state = state.copyWith(saving: false, failed: true);
      }
    } on AppFailure {
      state = state.copyWith(saving: false, failed: true);
    }
    return null;
  }
}

final basicProfileControllerProvider = NotifierProvider.autoDispose<BasicProfileController, BasicProfileState>(
  BasicProfileController.new,
);
