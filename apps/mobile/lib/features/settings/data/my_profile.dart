import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart' show Gender;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 40 Profile & Settings and 40.1 Edit Profile: `GET /users/me` and `PATCH /users/me`
// (`architecture.md` §7.3; generated transport from packages/contracts/openapi.yaml).

/// The signed-in account as `GET /users/me` returns it (and `PATCH /users/me` answers with).
class MyProfile {
  const MyProfile({
    required this.nickname,
    required this.publicId,
    required this.avatarUrl,
    required this.dateOfBirth,
    required this.gender,
    required this.stateCode,
    required this.languageCodes,
    this.phoneMasked,
    this.avatarPresetId,
  });

  /// Nullable account values must still be present in the API response.
  factory MyProfile.fromJson(Object? body) {
    final j = Json.of(body);
    for (final key in ['nickname', 'avatar_url', 'date_of_birth', 'gender', 'state', 'languages', 'phone_masked']) {
      if (!j.raw.containsKey(key)) throw ContractFailure('"$key" is missing');
    }
    final nickname = j.strOrNull('nickname');
    if (nickname != null && nickname.trim().isEmpty) throw const ContractFailure('"nickname" is empty');
    final gender = j.strOrNull('gender');
    final dob = j.strOrNull('date_of_birth');
    return MyProfile(
      nickname: nickname,
      publicId: j.strOrNull('public_id'),
      avatarUrl: j.strOrNull('avatar_url'),
      avatarPresetId: j.strOrNull('avatar_preset_id'),
      dateOfBirth: dob == null ? null : _date(dob),
      gender: gender == null ? null : Gender.fromWire(gender),
      stateCode: j.strOrNull('state'),
      languageCodes: j.strings('languages'),
      phoneMasked: j.str('phone_masked'),
    );
  }

  static DateTime _date(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) throw ContractFailure('"date_of_birth" must be YYYY-MM-DD, got "$value"');
    final date = DateTime(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!));
    if (date.month != int.parse(match[2]!) || date.day != int.parse(match[3]!)) {
      throw ContractFailure('"date_of_birth" is not a calendar date: "$value"');
    }
    return date;
  }

  final String? nickname;
  final String? publicId;
  final String? phoneMasked;

  /// Null when the account has no photo (the initial shows instead).
  final String? avatarUrl;
  final String? avatarPresetId;

  /// A calendar date (local midnight).
  final DateTime? dateOfBirth;

  /// Null before 04 saved one; the overview keeps the locked row with a dash.
  final Gender? gender;

  /// An Indian state or union territory code of `GET /profile/options`; null when none is set.
  final String? stateCode;
  final List<String> languageCodes;
}

/// The new avatar of a [ProfileChange]: a finished upload, or no photo at all.
sealed class AvatarChange {
  const AvatarChange();
}

class AvatarReplace extends AvatarChange {
  const AvatarReplace(this.uploadId);

  final String uploadId;
}

class AvatarRemove extends AvatarChange {
  const AvatarRemove();
}

class AvatarPresetReplace extends AvatarChange {
  const AvatarPresetReplace(this.presetId);

  final String presetId;
}

/// A partial change for `PATCH /users/me`: only the fields that are set are sent.
class ProfileChange {
  const ProfileChange({this.nickname, this.stateCode, this.languageCodes, this.avatar});

  final String? nickname;
  final String? stateCode;
  final List<String>? languageCodes;
  final AvatarChange? avatar;

  bool get isEmpty => nickname == null && stateCode == null && languageCodes == null && avatar == null;

  Map<String, Object?> toJson() => {
    'nickname': ?nickname,
    'state': ?stateCode,
    'languages': ?languageCodes,
    if (avatar case AvatarReplace(:final uploadId)) 'avatar_upload_id': uploadId,
    if (avatar case AvatarPresetReplace(:final presetId)) 'avatar_preset_id': presetId,
    // An explicit null removes the photo.
    if (avatar is AvatarRemove) 'avatar_upload_id': null,
  };
}

abstract interface class MyProfileRepository {
  /// Whether this backing service supports persistent profile edits.
  bool get canUpdate;

  /// The server refused the nickname's characters or length (422).
  static const nicknameInvalid = 'PROFILE_NICKNAME_INVALID';

  /// The server's filter refused the nickname (422).
  static const nicknameRejected = 'PROFILE_NICKNAME_REJECTED';

  /// Throws only [AppFailure]s.
  Future<MyProfile> load();

  /// Sends [change] and answers with the profile as saved. Throws only [AppFailure]s.
  Future<MyProfile> update(ProfileChange change);
}

class MyProfileRemote implements MyProfileRepository {
  MyProfileRemote(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  @override
  bool get canUpdate => true;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<MyProfile> load() => _call(() async {
    return MyProfile.fromJson(await _client.usersGetMe());
  });

  @override
  Future<MyProfile> update(ProfileChange change) => _call(() async {
    return MyProfile.fromJson(await _client.usersUpdateMe(change.toJson()));
  });
}

final myProfileRepositoryProvider = Provider<MyProfileRepository>((ref) => MyProfileRemote(ref.watch(dioProvider)));
