import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 26 Host Profile. Endpoints: `GET /v1/host/profile` and `PATCH /v1/host/profile`
// (contract in tool/mock_api/modules/host_ops.md).

/// Review state of the cover photo.
enum ProfileMediaStatus {
  none('NONE'),
  approved('APPROVED'),
  underReview('UNDER_REVIEW'),
  rejected('REJECTED');

  const ProfileMediaStatus(this.wire);
  final String wire;

  static ProfileMediaStatus fromWire(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('unknown media status "$v"'));
}

/// `cover` of `GET /v1/host/profile`.
class ProfileCover {
  const ProfileCover({required this.url, required this.status});

  factory ProfileCover.fromJson(Json j) =>
      ProfileCover(url: j.strOrNull('url'), status: ProfileMediaStatus.fromWire(j.str('status')));

  /// Null when no photo was uploaded yet.
  final String? url;
  final ProfileMediaStatus status;
}

class HostProfile {
  const HostProfile({required this.cover, required this.greeting, required this.languages});

  factory HostProfile.fromJson(Json j) {
    final greeting = j.strOrNull('greeting');
    if (greeting != null && greeting.characters.length > HostProfileRepository.greetingMax) {
      throw ContractFailure('"greeting" must be at most ${HostProfileRepository.greetingMax} characters');
    }
    return HostProfile(
      cover: ProfileCover.fromJson(j.obj('cover')),
      greeting: greeting,
      languages: j.strings('languages'),
    );
  }

  final ProfileCover cover;

  /// Null or empty when the host has not written one.
  final String? greeting;

  /// Names in the user's language, for example "Hindi".
  final List<String> languages;

  HostProfile withGreeting(String? value) => HostProfile(cover: cover, greeting: value, languages: languages);
}

/// The change for `PATCH /v1/host/profile`.
class HostProfileChange {
  const HostProfileChange({required this.greeting});

  final String greeting;

  Map<String, Object?> toJson() => {'greeting': greeting};
}

abstract interface class HostProfileRepository {
  static const greetingMax = 120;

  /// Throws only [AppFailure]s.
  Future<HostProfile> load();

  /// Throws only [AppFailure]s.
  Future<HostProfile> update(HostProfileChange change);
}

class HostProfileRemote implements HostProfileRepository {
  HostProfileRemote(this._dio);

  final Dio _dio;

  @override
  Future<HostProfile> load() async {
    try {
      final res = await _dio.get<Object?>('/host/profile');
      return HostProfile.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostProfile> update(HostProfileChange change) async {
    try {
      final res = await _dio.patch<Object?>('/host/profile', data: change.toJson());
      return HostProfile.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final hostProfileRepositoryProvider = Provider<HostProfileRepository>((ref) {
  return HostProfileRemote(ref.watch(dioProvider));
});
