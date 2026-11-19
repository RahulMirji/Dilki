import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';

/// Where the host application stands (`GET /verification/application`, 07 Loading).
enum ApplicationStatus {
  none('NONE'),
  pending('PENDING'),
  approved('APPROVED'),
  rejected('REJECTED');

  const ApplicationStatus(this.wire);
  final String wire;

  static ApplicationStatus fromWire(String value) {
    for (final s in values) {
      if (s.wire == value) return s;
    }
    throw ContractFailure('unknown application status "$value"');
  }
}

/// A language the 08 script can be read in (`GET /verification/script-languages`).
class ScriptLanguage {
  const ScriptLanguage({required this.code, required this.name, required this.nativeName});
  final String code;

  /// The English name ("Hindi").
  final String name;

  /// The name in the language itself ("हिन्दी").
  final String nativeName;
}

/// `GET /verification/script-languages`: the options and the one to preselect.
class ScriptLanguages {
  const ScriptLanguages({required this.options, required this.defaultCode});

  factory ScriptLanguages.fromJson(Object? body) {
    final j = Json.of(body);
    final raw = j.raw['options'];
    if (raw is! List || raw.isEmpty) throw const ContractFailure('"options" must be a non-empty list');
    final options = [
      for (final o in raw)
        ScriptLanguage(
          code: Json.of(o, '"options[]"').str('code'),
          name: Json.of(o, '"options[]"').str('name'),
          nativeName: Json.of(o, '"options[]"').str('native_name'),
        ),
    ];
    final fallback = j.str('default');
    return ScriptLanguages(
      options: List.unmodifiable(options),
      defaultCode: options.any((o) => o.code == fallback) ? fallback : options.first.code,
    );
  }

  final List<ScriptLanguage> options;
  final String defaultCode;
}

/// `GET /verification/video/challenge?language=`: the script of this attempt (sentences the
/// server picks anew each time), the clip length and the tries left today (0: Daily-Limit).
class VideoChallenge {
  const VideoChallenge({
    required this.challengeId,
    required this.language,
    required this.sentences,
    required this.duration,
    required this.attemptsLeft,
  });

  factory VideoChallenge.fromJson(Object? body) {
    final j = Json.of(body);
    final sentences = j.strings('sentences').where((x) => x.trim().isNotEmpty).toList();
    if (sentences.isEmpty) throw const ContractFailure('"sentences" is empty');
    final seconds = j.integer('duration_seconds');
    if (seconds <= 0) throw const ContractFailure('"duration_seconds" must be positive');
    return VideoChallenge(
      challengeId: j.str('challenge_id'),
      language: j.str('language'),
      sentences: List.unmodifiable(sentences),
      duration: Duration(seconds: seconds),
      attemptsLeft: j.integer('attempts_left'),
    );
  }

  final String challengeId;
  final String language;
  final List<String> sentences;
  final Duration duration;
  final int attemptsLeft;
}

class HostLanguage {
  const HostLanguage({required this.code, required this.name});
  final String code;
  final String name;
}

/// `GET /verification/languages`: the options, the limit and the languages already chosen
/// (the profile languages on a first visit).
class HostLanguages {
  const HostLanguages({required this.options, required this.max, required this.selected});

  factory HostLanguages.fromJson(Object? body) {
    final j = Json.of(body);
    final raw = j.raw['options'];
    if (raw is! List) throw const ContractFailure('"options" must be a list');
    return HostLanguages(
      options: List.unmodifiable([
        for (final o in raw)
          HostLanguage(code: Json.of(o, '"options[]"').str('code'), name: Json.of(o, '"options[]"').str('name')),
      ]),
      max: j.integer('max_selected'),
      selected: List.unmodifiable(j.strings('selected')),
    );
  }

  final List<HostLanguage> options;
  final int max;
  final List<String> selected;
}

/// The API of 07, 08 and 09A (draft contract: `tool/mock_api/modules/verification.md`).
/// Every method throws an [AppFailure].
abstract interface class VerificationRepository {
  Future<ApplicationStatus> applicationStatus();
  Future<ScriptLanguages> scriptLanguages();

  /// A new script in [language] (a code of [scriptLanguages]).
  Future<VideoChallenge> challenge(String language);

  /// Signs, sends ([onProgress] 0..1 of the bytes) and submits the clip for [challengeId].
  Future<void> submitVideo({
    required String challengeId,
    required Uint8List bytes,
    required String contentType,
    required void Function(double) onProgress,
  });

  Future<HostLanguages> languages();
  Future<void> saveLanguages(List<String> codes);
}

class VerificationRemote implements VerificationRepository {
  VerificationRemote(this._dio, this._storage);
  final Dio _dio;
  final Dio _storage;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<ApplicationStatus> applicationStatus() => _call(() async {
    final res = await _dio.get<Object?>('/verification/application');
    return ApplicationStatus.fromWire(Json.of(res.data).str('status'));
  });

  @override
  Future<ScriptLanguages> scriptLanguages() => _call(() async {
    final res = await _dio.get<Object?>('/verification/script-languages');
    return ScriptLanguages.fromJson(res.data);
  });

  @override
  Future<VideoChallenge> challenge(String language) => _call(() async {
    final res = await _dio.get<Object?>('/verification/video/challenge', queryParameters: {'language': language});
    return VideoChallenge.fromJson(res.data);
  });

  @override
  Future<void> submitVideo({
    required String challengeId,
    required Uint8List bytes,
    required String contentType,
    required void Function(double) onProgress,
  }) => _call(() async {
    final signed = await _dio.post<Object?>(
      '/verification/video/upload-url',
      data: {'content_type': contentType, 'size': bytes.length},
    );
    final ticket = UploadTicket.fromJson(signed.data);
    await _storage.request<void>(
      ticket.url,
      data: Stream<List<int>>.value(bytes),
      options: Options(
        method: ticket.method,
        headers: {...ticket.headers, Headers.contentLengthHeader: bytes.length},
        responseType: ResponseType.plain,
      ),
      onSendProgress: (sent, total) {
        if (total > 0) onProgress(sent / total);
      },
    );
    await _dio.post<Object?>('/verification/video', data: {'challenge_id': challengeId, 'upload_id': ticket.uploadId});
  });

  @override
  Future<HostLanguages> languages() => _call(() async {
    final res = await _dio.get<Object?>('/verification/languages');
    return HostLanguages.fromJson(res.data);
  });

  @override
  Future<void> saveLanguages(List<String> codes) => _call(() async {
    await _dio.put<Object?>('/verification/languages', data: {'codes': codes});
  });
}

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => VerificationRemote(ref.watch(dioProvider), ref.watch(storageDioProvider)),
);
