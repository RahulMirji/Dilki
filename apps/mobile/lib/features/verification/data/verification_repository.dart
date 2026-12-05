import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dilki_api/dilki_auth_client.dart';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_reply.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  VerificationRemote(Dio dio, Dio storage, {this.sessions, Future<void> Function(Duration)? wait})
    : _client = DilkiAuthClient(dio),
      _uploads = UploadsApi(dio, storage),
      _wait = wait ?? Future<void>.delayed;
  final DilkiAuthClient _client;
  final UploadsApi _uploads;
  final SessionReply? sessions;
  final Future<void> Function(Duration) _wait;
  UploadTicket? _ticket;
  String? _clipKey;
  bool _sent = false;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<ApplicationStatus> applicationStatus() => _call(() async {
    final scope = sessions?.capture();
    final body = await _client.hostVerificationStatus();
    sessions?.apply(body, scope);
    return ApplicationStatus.fromWire(Json.of(body).str('status'));
  });

  @override
  Future<ScriptLanguages> scriptLanguages() => _call(() async {
    return ScriptLanguages.fromJson(await _client.verificationScriptLanguages());
  });

  @override
  Future<VideoChallenge> challenge(String language) => _call(() async {
    return VideoChallenge.fromJson(await _client.verificationChallenge(query: {'language': language}));
  });

  @override
  Future<void> submitVideo({
    required String challengeId,
    required Uint8List bytes,
    required String contentType,
    required void Function(double) onProgress,
  }) => _call(() async {
    final scope = sessions?.capture();
    final checksum = crypto.sha256.convert(bytes).toString();
    final key = '$challengeId:$checksum';
    if (_clipKey != key || _ticket == null) {
      _ticket = await _uploads.sign(
        purpose: UploadPurpose.hostVerificationVideo,
        contentType: contentType,
        size: bytes.length,
        checksum: checksum,
      );
      _clipKey = key;
      _sent = false;
    }
    final ticket = _ticket!;
    if (!_sent) {
      try {
        await _uploads.send(ticket, bytes, onProgress: onProgress);
      } on ApiFailure catch (failure) {
        if (failure.code == 'UPLOAD_URL_EXPIRED' || failure.status == 403 || failure.status == 410) {
          _ticket = null;
          rethrow;
        }
        // The first PUT may have succeeded before its response was lost.
        if (failure.code != 'UPLOAD_ALREADY_EXISTS' && failure.status != 412) rethrow;
      }
      _sent = true;
    }
    // A retry can reuse uploaded bytes; keep the UI in finalizing rather than at 0%.
    onProgress(1);
    try {
      var status = await _uploads.complete(ticket.uploadId);
      for (final delay in Uploader.pollDelays) {
        if (status.state != UploadState.processing) break;
        await _wait(delay);
        status = await _uploads.status(ticket.uploadId);
      }
      if (status.state == UploadState.processing) throw const UploadStillProcessing();
      if (status.state != UploadState.ready) {
        _ticket = null;
        final reason = status.rejectReason;
        if (reason == null) throw const ContractFailure('rejected verification upload has no reason_code');
        throw ApiFailure(status: 422, code: reason);
      }
      final body = await _client.hostSubmitVerification({
        'challenge_id': challengeId,
        'asset_id': ticket.uploadId,
        'method': 'VIDEO',
      });
      sessions?.apply(body, scope);
    } on ApiFailure catch (failure) {
      if (failure.code == 'UPLOAD_URL_EXPIRED') _ticket = null;
      rethrow;
    }
  });

  @override
  Future<HostLanguages> languages() => _call(() async {
    return HostLanguages.fromJson(await _client.hostGetLanguages());
  });

  @override
  Future<void> saveLanguages(List<String> codes) => _call(() async {
    final scope = sessions?.capture();
    final body = await _client.hostSetLanguages({'languages': codes});
    sessions?.apply(body, scope);
  });
}

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => VerificationRemote(
    ref.watch(dioProvider),
    ref.watch(storageDioProvider),
    sessions: ref.watch(sessionReplyProvider),
  ),
);
