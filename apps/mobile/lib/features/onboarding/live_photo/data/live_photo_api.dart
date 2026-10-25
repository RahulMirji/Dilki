import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';

/// The 06A endpoints (a proposal: neither the PRD nor `architecture.md` §7.3 has the live
/// photo, UI plan Appendix B item 3; draft contract in `tool/mock_api/modules/live_photo.md`).
/// Every method throws an [AppFailure].
class LivePhotoApi {
  LivePhotoApi(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// Sets the uploaded photo as the account's live photo; returns the next session.
  Future<SessionInfo> submit(String uploadId) => _call(() async {
    final res = await _dio.post<Object?>('/users/live-photo', data: {'upload_id': uploadId});
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });

  /// Skips the live photo for now; returns the next session.
  Future<SessionInfo> skip() => _call(() async {
    final res = await _dio.post<Object?>('/users/live-photo/skip');
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });
}

final livePhotoApiProvider = Provider<LivePhotoApi>((ref) => LivePhotoApi(ref.watch(dioProvider)));

/// Uploads the live photo with byte progress (the Uploading frame shows it): the shared
/// [UploadsApi] signs, completes and reports the verdict; the bytes go to the signed URL
/// through the storage client so the bar follows them. Polls while the server is still
/// processing, on the shared [Uploader.pollDelays] schedule.
class LivePhotoUploader {
  LivePhotoUploader(this._uploads, this._storage, {Future<void> Function(Duration)? wait})
    : _wait = wait ?? Future<void>.delayed;

  final UploadsApi _uploads;
  final Dio _storage;
  final Future<void> Function(Duration) _wait;

  /// Returns the final status (ready or rejected). [onProgress] gets the share of the bytes
  /// sent, 0 to 1.
  Future<UploadStatus> upload(Uint8List jpeg, {required void Function(double) onProgress}) async {
    final ticket = await _uploads.sign(
      purpose: UploadPurpose.livePhoto,
      contentType: UploadMediaType.jpeg,
      size: jpeg.length,
    );
    try {
      await _storage.request<void>(
        ticket.url,
        data: Stream<List<int>>.value(jpeg),
        options: Options(
          method: ticket.method,
          headers: {...ticket.headers, Headers.contentLengthHeader: jpeg.length},
          responseType: ResponseType.plain,
        ),
        onSendProgress: (sent, total) {
          if (total > 0) onProgress(sent / total);
        },
      );
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
    var status = await _uploads.complete(ticket.uploadId);
    for (final delay in Uploader.pollDelays) {
      if (status.state != UploadState.processing) return status;
      await _wait(delay);
      status = await _uploads.status(ticket.uploadId);
    }
    if (status.state != UploadState.processing) return status;
    throw const UnexpectedFailure('live photo upload still processing after the last poll');
  }
}

final livePhotoUploaderProvider = Provider<LivePhotoUploader>(
  (ref) => LivePhotoUploader(ref.watch(uploadsApiProvider), ref.watch(storageDioProvider)),
);
