import 'dart:math' as math;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// One choice of a list the server sends (a language, a state): a stable [code] and the [name]
/// to show (localized by the server).
class ProfileChoice {
  const ProfileChoice({required this.code, required this.name});

  factory ProfileChoice.fromJson(Json j) => ProfileChoice(code: j.str('code'), name: j.str('name'));

  final String code;
  final String name;

  @override
  bool operator ==(Object other) => other is ProfileChoice && other.code == code && other.name == name;

  @override
  int get hashCode => Object.hash(code, name);
}

/// Length limits of the referral code (`referral` of the options).
class ReferralRules {
  const ReferralRules({required this.minLength, required this.maxLength});

  final int minLength;
  final int maxLength;

  bool accepts(String code) => code.length >= minLength && code.length <= maxLength;
}

/// Size limits of the cropped profile photo (`avatar` of the options).
class AvatarRules {
  const AvatarRules({required this.maxDimension, required this.maxBytes, this.maxInputBytes = 5000000, this.gender});

  /// Width and height of the square JPEG, at most.
  final int maxDimension;
  final int maxBytes;
  final int maxInputBytes;
  final String? gender;
}

/// `GET /profile/options`: the limits and lists of the 06 form (contract in
/// `tool/mock_api/modules/profile.md`). Everything but [referral] and [avatar] is required.
class ProfileOptions {
  const ProfileOptions({
    required this.nicknameMaxLength,
    required this.minAge,
    required this.maxAge,
    required this.languagesMin,
    required this.languagesMax,
    required this.languages,
    required this.states,
    this.referral,
    this.avatar,
  });

  factory ProfileOptions.fromJson(Object? body) {
    final j = Json.of(body);
    final dob = j.obj('date_of_birth');
    final languages = j.obj('languages');
    final referral = j.objOrNull('referral');
    final avatar = j.objOrNull('avatar');
    final options = ProfileOptions(
      nicknameMaxLength: j.obj('nickname').integer('max_length'),
      minAge: dob.integer('min_age'),
      maxAge: dob.integer('max_age'),
      languagesMin: languages.integer('min'),
      languagesMax: languages.integer('max'),
      languages: _choices(languages.raw['options'], 'languages.options'),
      states: _choices(j.raw['states'], 'states'),
      referral: referral == null
          ? null
          : ReferralRules(minLength: referral.integer('min_length'), maxLength: referral.integer('max_length')),
      avatar: avatar == null
          ? null
          : AvatarRules(
              maxDimension: avatar.integer('max_dimension'),
              maxBytes: avatar.integer('max_bytes'),
              gender: avatar.strOrNull('gender'),
              maxInputBytes: avatar.raw.containsKey('max_input_bytes') ? avatar.integer('max_input_bytes') : 5000000,
            ),
    );
    if (options.nicknameMaxLength < 1 ||
        options.languagesMin < 1 ||
        options.languagesMax < options.languagesMin ||
        options.maxAge < options.minAge ||
        options.languages.isEmpty ||
        options.states.isEmpty) {
      throw const ContractFailure('profile options are out of range');
    }
    return options;
  }

  static List<ProfileChoice> _choices(Object? list, String where) {
    if (list is! List) throw ContractFailure('"$where" must be a list');
    return [for (final item in list) ProfileChoice.fromJson(Json.of(item, where))];
  }

  final int nicknameMaxLength;
  final int minAge;
  final int maxAge;
  final int languagesMin;
  final int languagesMax;
  final List<ProfileChoice> languages;
  final List<ProfileChoice> states;

  /// Without it the referral row is hidden.
  final ReferralRules? referral;

  /// Without it the profile photo edit control is disabled.
  final AvatarRules? avatar;

  /// Choices offered in Edit Profile; saved legacy codes stay intact until languages are edited.
  List<ProfileChoice> get editableLanguages => languages
      .where((language) => !const {'or', 'ur', 'pa', 'gu', 'ml', 'mr'}.contains(language.code))
      .toList(growable: false);

  /// The launch languages shown on Profile Setup, falling back to server choices so Save stays usable.
  List<ProfileChoice> get setupLanguages {
    const preferredOrder = ['kn', 'hi', 'te', 'ta'];
    final preferred = [for (final code in preferredOrder) ...languages.where((choice) => choice.code == code)];
    if (preferred.length == preferredOrder.length) return preferred;
    final seen = {for (final choice in preferred) choice.code};
    final limit = math.max(preferredOrder.length, languagesMin);
    return [
      ...preferred,
      ...languages
          .where((choice) => !seen.contains(choice.code))
          .take((limit - preferred.length).clamp(0, languages.length)),
    ];
  }

  int get setupLanguagesMax => languagesMax.clamp(0, setupLanguages.length);

  ProfileChoice? stateByCode(String? code) {
    for (final s in states) {
      if (s.code == code) return s;
    }
    return null;
  }
}

/// The body of `POST /users/profile`.
class ProfileSubmission {
  const ProfileSubmission({
    required this.nickname,
    required this.dateOfBirth,
    required this.stateCode,
    this.languageCodes,
    this.avatarUploadId,
    this.avatarPresetId,
    this.referralCode,
  });

  final String nickname;

  /// A calendar date (the time part is ignored).
  final DateTime dateOfBirth;
  final String stateCode;
  final List<String>? languageCodes;
  final String? avatarUploadId;
  final String? avatarPresetId;
  final String? referralCode;

  Map<String, Object> toJson() => {
    'nickname': nickname,
    'date_of_birth': _isoDate(dateOfBirth),
    'state': stateCode,
    'languages': ?languageCodes,
    'avatar_upload_id': ?avatarUploadId,
    'avatar_preset_id': ?avatarPresetId,
    'referral_code': ?referralCode,
  };

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
