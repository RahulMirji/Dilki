import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

// 26 Host Profile & Rates. Endpoints: `GET /v1/host/profile` and `PATCH /v1/host/profile`
// (contract in tool/mock_api/modules/host_ops.md).

/// Review state of the cover photo and the intro audio.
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

/// `intro_audio` of `GET /v1/host/profile`.
class ProfileIntroAudio {
  const ProfileIntroAudio({required this.url, required this.durationSeconds, required this.status});

  factory ProfileIntroAudio.fromJson(Json j) {
    final duration = j.strOrNull('url') == null ? null : _durationOrNull(j);
    return ProfileIntroAudio(
      url: j.strOrNull('url'),
      durationSeconds: duration,
      status: ProfileMediaStatus.fromWire(j.str('status')),
    );
  }

  static int? _durationOrNull(Json j) {
    if (j.raw['duration_seconds'] == null) return null;
    final seconds = j.integer('duration_seconds');
    if (seconds < 0) throw const ContractFailure('"duration_seconds" must not be negative');
    return seconds;
  }

  final String? url;
  final int? durationSeconds;
  final ProfileMediaStatus status;
}

/// One call type's rate in diamonds per minute, with the range the server allows.
class ProfileRate {
  const ProfileRate({required this.perMinute, required this.min, required this.max});

  factory ProfileRate.fromJson(Json j) {
    final rate = ProfileRate(perMinute: j.integer('per_minute'), min: j.integer('min'), max: j.integer('max'));
    if (rate.min > rate.max || rate.perMinute < rate.min || rate.perMinute > rate.max) {
      throw const ContractFailure('a rate must lie between "min" and "max"');
    }
    return rate;
  }

  final int perMinute;
  final int min;
  final int max;
}

/// `rates` of `GET /v1/host/profile`.
class ProfileRates {
  const ProfileRates({required this.voice, required this.video, required this.lockedUntil});

  factory ProfileRates.fromJson(Json j) => ProfileRates(
    voice: ProfileRate.fromJson(j.obj('voice')),
    video: ProfileRate.fromJson(j.obj('video')),
    lockedUntil: j.dateTimeOrNull('locked_until'),
  );

  final ProfileRate voice;
  final ProfileRate video;

  /// Set after a rate change: no further change until this time. Null when not locked.
  final DateTime? lockedUntil;
}

/// The whole of `GET /v1/host/profile`, and the answer of `PATCH /v1/host/profile`.
class HostProfile {
  const HostProfile({
    required this.cover,
    required this.introAudio,
    required this.greeting,
    required this.languages,
    required this.rates,
  });

  factory HostProfile.fromJson(Json j) {
    final greeting = j.strOrNull('greeting');
    if (greeting != null && greeting.characters.length > HostProfileRepository.greetingMax) {
      throw ContractFailure('"greeting" must be at most ${HostProfileRepository.greetingMax} characters');
    }
    return HostProfile(
      cover: ProfileCover.fromJson(j.obj('cover')),
      introAudio: ProfileIntroAudio.fromJson(j.obj('intro_audio')),
      greeting: greeting,
      languages: j.strings('languages'),
      rates: ProfileRates.fromJson(j.obj('rates')),
    );
  }

  final ProfileCover cover;
  final ProfileIntroAudio introAudio;

  /// Null or empty when the host has not written one.
  final String? greeting;

  /// Names in the user's language, for example "Hindi".
  final List<String> languages;
  final ProfileRates rates;

  HostProfile withGreeting(String? value) =>
      HostProfile(cover: cover, introAudio: introAudio, greeting: value, languages: languages, rates: rates);

  HostProfile withRates(ProfileRates value) =>
      HostProfile(cover: cover, introAudio: introAudio, greeting: greeting, languages: languages, rates: value);
}

/// A partial change for `PATCH /v1/host/profile`. Only the fields that are set are sent.
class HostProfileChange {
  const HostProfileChange({this.greeting, this.voiceRate, this.videoRate});

  final String? greeting;
  final int? voiceRate;
  final int? videoRate;

  Map<String, Object?> toJson() {
    final body = <String, Object?>{};
    if (greeting != null) body['greeting'] = greeting;
    if (voiceRate != null || videoRate != null) {
      body['rates'] = {if (voiceRate != null) 'voice': voiceRate, if (videoRate != null) 'video': videoRate};
    }
    return body;
  }
}

abstract interface class HostProfileRepository {
  static const greetingMax = 120;

  /// Throws only [AppFailure]s.
  Future<HostProfile> load();

  /// Throws [ApiFailure] with code `RATE_LOCKED` when a rate change is not allowed yet.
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
