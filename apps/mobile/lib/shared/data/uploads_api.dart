import 'dart:async';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dilki_api/dilki_auth_client.dart';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What an upload is for (`purpose` of `POST /uploads/sign`).
enum UploadPurpose {
  hostVerificationVideo('HOST_VERIFICATION_VIDEO'),

  /// 06 Basic Profile (and later 40.1, 26): the profile photo.
  avatar('AVATAR'),

  /// 39 Report Sheet: the optional screenshot attached as evidence (`report_evidence` of
  /// `architecture.md` §11.2: 5 MB at most).
  reportEvidence('REPORT_EVIDENCE'),

  /// 51 KYC Status: the identity document photographed again after an unclear one.
  kycDocument('KYC_DOCUMENT');

  const UploadPurpose(this.wire);

  final String wire;
}

/// Media types the upload endpoints take (`content_type`).
abstract final class UploadMediaType {
  static const jpeg = 'image/jpeg';
}

/// The server's verdict on an upload (`status`).
enum UploadState { processing, ready, rejected }

/// `POST /uploads/sign`: where and how to send the bytes.
class UploadTicket {
  const UploadTicket({
    required this.uploadId,
    required this.url,
    required this.method,
    required this.headers,
    required this.expiresIn,
  });

  factory UploadTicket.fromJson(Object? body) {
    final j = Json.of(body);
    final headers = j.obj('headers');
    return UploadTicket(
      uploadId: j.str('upload_id'),
      url: j.str('url'),
      method: j.str('method'),
      headers: {
        for (final MapEntry(:key, :value) in headers.raw.entries)
          key: value is String ? value : throw ContractFailure('"headers.$key" must be a string'),
      },
      expiresIn: Duration(seconds: j.integer('expires_in')),
    );
  }

  final String uploadId;

  /// The signed storage URL. It takes no API token.
  final String url;
  final String method;

  /// Sent with the bytes exactly as given (the signature covers them).
  final Map<String, String> headers;
  final Duration expiresIn;
}

/// `POST /uploads/{id}/complete` and `GET /uploads/{id}`.
class UploadStatus {
  const UploadStatus({required this.uploadId, required this.state, this.url, this.rejectReason});

  factory UploadStatus.fromJson(Object? body) {
    final j = Json.of(body);
    return UploadStatus(
      uploadId: j.str('upload_id'),
      state: switch (j.str('status')) {
        'PROCESSING' || 'PENDING_UPLOAD' || 'UPLOADED' || 'SCANNING' => UploadState.processing,
        'READY' || 'APPROVED' => UploadState.ready,
        'REJECTED' || 'NEEDS_REVIEW' || 'DELETED' => UploadState.rejected,
        final s => throw ContractFailure('unknown upload status "$s"'),
      },
      url: j.strOrNull('url'),
      rejectReason: j.strOrNull('reason_code') ?? j.strOrNull('reject_reason'),
    );
  }

  final String uploadId;
  final UploadState state;

  /// Where the processed file is, once [state] is [UploadState.ready].
  final String? url;

  /// Why moderation refused it (machine code), once [state] is [UploadState.rejected].
  final String? rejectReason;
}

/// The upload endpoints (`architecture.md` §9.2, mock contract in
/// `tool/mock_api/modules/uploads.md`). Every method throws an [AppFailure].
class UploadsApi {
  UploadsApi(Dio api, this._storage) : _client = DilkiAuthClient(api);

  final DilkiAuthClient _client;

  /// A plain client for the signed URL: no base URL, no API token, no API headers.
  final Dio _storage;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  Future<UploadTicket> sign({
    required UploadPurpose purpose,
    required String contentType,
    required int size,
    String? checksum,
  }) => _call(() async {
    final body = await _client.uploadsSignAvatar({
      'purpose': purpose.wire,
      'content_type': contentType,
      'size_bytes': size,
      'sha256': checksum,
    });
    return UploadTicket.fromJson(body);
  });

  /// Reads a private avatar through authenticated transport; never forwards a token to storage.
  Future<ResponseBody> avatarImage(String id) => _call(() async {
    final body = await _client.uploadsGetAvatarImage(id);
    if (body == null) throw const ContractFailure('avatar response is empty');
    return body;
  });

  Future<Uint8List> avatarBytes(String id) => _call(() async {
    final body = await avatarImage(id);
    if (body.headers[Headers.contentTypeHeader]?.first.split(';').first.trim() != 'image/webp') {
      await body.stream.listen(null).cancel();
      throw const ContractFailure('avatar response is not WebP');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      if (bytes.length + chunk.length > 100000) throw const ContractFailure('avatar exceeds output limit');
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  });

  /// Size of the pieces the body is streamed in, so [send]'s progress moves as it goes (one
  /// piece reported 0 then 100 %).
  static const chunkBytes = 64 * 1024;

  /// Sends [bytes] to the signed URL of [ticket]. [onProgress] gets the sent share, 0 to 1.
  Future<void> send(UploadTicket ticket, Uint8List bytes, {ValueChanged<double>? onProgress}) => _call(() async {
    await _storage.request<void>(
      ticket.url,
      data: Stream<List<int>>.fromIterable([
        for (var at = 0; at < bytes.length; at += chunkBytes)
          Uint8List.sublistView(bytes, at, at + chunkBytes > bytes.length ? bytes.length : at + chunkBytes),
      ]),
      options: Options(
        method: ticket.method,
        headers: {...ticket.headers, Headers.contentLengthHeader: bytes.length},
        responseType: ResponseType.plain,
      ),
      onSendProgress: onProgress == null ? null : (sent, total) => onProgress(total > 0 ? sent / total : 0),
    );
  });

  Future<UploadStatus> complete(String uploadId) => _call(() async {
    return UploadStatus.fromJson(await _client.uploadsComplete(uploadId));
  });

  Future<UploadStatus> status(String uploadId) => _call(() async {
    return UploadStatus.fromJson(await _client.uploadsGet(uploadId));
  });
}

/// The server was still checking the upload when [Uploader] stopped polling. An
/// [UnexpectedFailure], so callers that only show a generic error need nothing new.
class UploadStillProcessing extends UnexpectedFailure {
  const UploadStillProcessing() : super('upload still processing after the last poll');
}

/// Runs a whole upload: sign, send the bytes, complete, then poll while the server is still
/// processing. Returns the final [UploadStatus] (ready or rejected); throws an [AppFailure] for
/// anything else, including a server that never finishes ([UploadStillProcessing]).
class Uploader {
  Uploader(this._api, {Future<void> Function(Duration)? wait}) : _wait = wait ?? Future<void>.delayed;

  final UploadsApi _api;
  final Future<void> Function(Duration) _wait;

  /// Waits between status polls. The status object has no hint yet, so the client backs off on
  /// its own (question in `uploads.md`); about a minute in total.
  static final List<Duration> pollDelays = [
    const Duration(seconds: 1),
    const Duration(seconds: 1),
    const Duration(seconds: 2),
    const Duration(seconds: 2),
    for (var i = 0; i < 18; i++) const Duration(seconds: 3),
  ];

  Future<UploadStatus> upload({
    required UploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    ValueChanged<double>? onProgress,
  }) async {
    final ticket = await _api.sign(
      purpose: purpose,
      contentType: contentType,
      size: bytes.length,
      checksum: crypto.sha256.convert(bytes).toString(),
    );
    await _api.send(ticket, bytes, onProgress: onProgress);
    var status = await _api.complete(ticket.uploadId);
    for (final delay in pollDelays) {
      if (status.state != UploadState.processing) return status;
      await _wait(delay);
      status = await _api.status(ticket.uploadId);
    }
    if (status.state != UploadState.processing) return status;
    throw const UploadStillProcessing();
  }
}

/// The HTTP client for signed storage URLs (never the API client: the API token must not reach
/// the storage host).
final storageDioProvider = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 30),
    ),
  ),
);

final uploadsApiProvider = Provider<UploadsApi>(
  (ref) => UploadsApi(ref.watch(dioProvider), ref.watch(storageDioProvider)),
);

final uploaderProvider = Provider<Uploader>((ref) => Uploader(ref.watch(uploadsApiProvider)));
