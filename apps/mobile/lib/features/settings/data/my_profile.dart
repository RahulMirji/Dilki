import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart' show Gender;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 40 Profile & Settings and 40.1 Edit Profile: `GET /users/me` and `PATCH /users/me`
// (`architecture.md` §7.3; draft contract in tool/mock_api/modules/settings.md).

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
  });

  /// `avatar_url`, `gender` and `state` are required keys that may be null.
  factory MyProfile.fromJson(Object? body) {
    final j = Json.of(body);
    for (final key in const ['avatar_url', 'gender', 'state']) {
      if (!j.raw.containsKey(key)) throw ContractFailure('"$key" is missing');
    }
    final nickname = j.str('nickname');
    if (nickname.trim().isEmpty) throw const ContractFailure('"nickname" is empty');
    final gender = j.strOrNull('gender');
    return MyProfile(
      nickname: nickname,
      publicId: j.str('public_id'),
      avatarUrl: j.strOrNull('avatar_url'),
      dateOfBirth: _date(j.str('date_of_birth')),
      gender: gender == null ? null : Gender.fromWire(gender),
      stateCode: j.strOrNull('state'),
      languageCodes: j.strings('languages'),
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

  final String nickname;
  final String publicId;

  /// Null when the account has no photo (the initial shows instead).
  final String? avatarUrl;

  /// A calendar date (local midnight).
  final DateTime dateOfBirth;

  /// Null before 04 saved one; the locked Gender row is hidden then.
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
    // An explicit null removes the photo.
    if (avatar is AvatarRemove) 'avatar_upload_id': null,
  };
}

abstract interface class MyProfileRepository {
  /// The server refused the nickname's characters or length (400).
  static const nicknameInvalid = 'PROFILE_NICKNAME_INVALID';

  /// The server's filter refused the nickname (400).
  static const nicknameRejected = 'PROFILE_NICKNAME_REJECTED';

  /// Throws only [AppFailure]s.
  Future<MyProfile> load();

  /// Sends [change] and answers with the profile as saved. Throws only [AppFailure]s.
  Future<MyProfile> update(ProfileChange change);
}

class MyProfileRemote implements MyProfileRepository {
  MyProfileRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<MyProfile> load() => _call(() async {
    final res = await _dio.get<Object?>('/users/me');
    return MyProfile.fromJson(res.data);
  });

  @override
  Future<MyProfile> update(ProfileChange change) => _call(() async {
    final res = await _dio.patch<Object?>('/users/me', data: change.toJson());
    return MyProfile.fromJson(res.data);
  });
}

final myProfileRepositoryProvider = Provider<MyProfileRepository>((ref) => MyProfileRemote(ref.watch(dioProvider)));
