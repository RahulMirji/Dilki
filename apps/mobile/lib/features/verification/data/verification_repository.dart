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

/// One gesture of the 08 challenge. The server picks the order per attempt.
enum GesturePrompt {
  lookStraight('LOOK_STRAIGHT'),
  turnRight('TURN_RIGHT'),
  turnLeft('TURN_LEFT'),
  smile('SMILE');

  const GesturePrompt(this.wire);
  final String wire;

  static GesturePrompt fromWire(String value) {
    for (final p in values) {
      if (p.wire == value) return p;
    }
    throw ContractFailure('unknown gesture prompt "$value"');
  }
}

/// `GET /verification/video/challenge`: the prompts of this attempt, the clip length and the
/// tries left today (0: Daily-Limit).
class VideoChallenge {
  const VideoChallenge({
    required this.challengeId,
    required this.prompts,
    required this.duration,
    required this.attemptsLeft,
  });

  factory VideoChallenge.fromJson(Object? body) {
    final j = Json.of(body);
    final prompts = j.strings('prompts').map(GesturePrompt.fromWire).toList();
    if (prompts.isEmpty) throw const ContractFailure('"prompts" is empty');
    final seconds = j.integer('duration_seconds');
    if (seconds <= 0) throw const ContractFailure('"duration_seconds" must be positive');
    return VideoChallenge(
      challengeId: j.str('challenge_id'),
      prompts: List.unmodifiable(prompts),
      duration: Duration(seconds: seconds),
      attemptsLeft: j.integer('attempts_left'),
    );
  }

  final String challengeId;
  final List<GesturePrompt> prompts;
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
  Future<VideoChallenge> challenge();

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
  Future<VideoChallenge> challenge() => _call(() async {
    final res = await _dio.get<Object?>('/verification/video/challenge');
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
