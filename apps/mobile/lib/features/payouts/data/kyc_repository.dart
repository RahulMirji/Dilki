import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:frndu_mobile/features/payouts/data/payout_models.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';

T _parse<T extends Enum>(List<T> values, String Function(T) wire, String value, String what) =>
    values.firstWhere((v) => wire(v) == value, orElse: () => throw ContractFailure('unknown $what "$value"'));

enum KycStatus {
  notStarted('NOT_STARTED'),
  inReview('IN_REVIEW'),
  verified('VERIFIED'),
  rejected('REJECTED'),

  /// A person reviews the details after 3 failed automatic checks.
  manualReview('MANUAL_REVIEW');

  const KycStatus(this.wire);

  final String wire;

  static KycStatus parse(String v) => _parse(values, (s) => s.wire, v, 'KYC status');
}

enum KycReason {
  nameMismatch('NAME_MISMATCH'),
  invalidPan('INVALID_PAN'),
  pennyDropFailed('PENNY_DROP_FAILED'),
  documentUnclear('DOCUMENT_UNCLEAR'),
  under18('UNDER_18');

  const KycReason(this.wire);

  final String wire;

  static KycReason parse(String v) => _parse(values, (s) => s.wire, v, 'KYC reason');
}

enum KycStepState {
  todo('TODO'),
  current('CURRENT'),
  done('DONE'),
  failed('FAILED');

  const KycStepState(this.wire);

  final String wire;

  static KycStepState parse(String v) => _parse(values, (s) => s.wire, v, 'KYC step state');
}

enum KycEventKind {
  submitted('SUBMITTED'),
  panVerified('PAN_VERIFIED'),
  bankCheck('BANK_CHECK'),
  approved('APPROVED'),
  inReview('IN_REVIEW');

  const KycEventKind(this.wire);

  final String wire;

  static KycEventKind parse(String v) => _parse(values, (s) => s.wire, v, 'KYC event');
}

enum KycEventState {
  done('DONE'),
  current('CURRENT'),
  failed('FAILED');

  const KycEventState(this.wire);

  final String wire;

  static KycEventState parse(String v) => _parse(values, (s) => s.wire, v, 'KYC event state');
}

class KycEvent {
  const KycEvent({required this.kind, required this.state, required this.at});

  factory KycEvent.fromJson(Json j) {
    if (!j.raw.containsKey('at')) throw const ContractFailure('"at" is missing');
    return KycEvent(
      kind: KycEventKind.parse(j.str('kind')),
      state: KycEventState.parse(j.str('state')),
      at: j.dateTimeOrNull('at'),
    );
  }

  final KycEventKind kind;
  final KycEventState state;

  /// Null for a step that is happening now.
  final DateTime? at;
}

/// `GET /v1/host/kyc`: what 51 KYC Status shows. Details are masked by the server.
class KycInfo {
  const KycInfo({
    required this.status,
    required this.reason,
    required this.identity,
    required this.payout,
    required this.review,
    required this.panMasked,
    required this.name,
    required this.payoutMethod,
    required this.timeline,
  });

  factory KycInfo.fromJson(Json j) {
    final status = KycStatus.parse(j.str('status'));
    final reasonWire = j.strOrNull('reason');
    if (status == KycStatus.rejected && reasonWire == null) {
      throw const ContractFailure('"reason" is required when the status is REJECTED');
    }
    final steps = j.obj('steps');
    final details = j.obj('details');
    final method = details.objOrNull('payout_method');
    final timeline = j.raw['timeline'];
    if (timeline is! List) throw const ContractFailure('"timeline" must be a list');
    return KycInfo(
      status: status,
      reason: reasonWire == null ? null : KycReason.parse(reasonWire),
      identity: KycStepState.parse(steps.str('identity')),
      payout: KycStepState.parse(steps.str('payout')),
      review: KycStepState.parse(steps.str('review')),
      panMasked: details.strOrNull('pan_masked'),
      name: details.strOrNull('name'),
      payoutMethod: method == null ? null : PayoutMethodSummary.fromJson(method),
      timeline: [for (final e in timeline) KycEvent.fromJson(Json.of(e, '"timeline[]"'))],
    );
  }

  final KycStatus status;

  /// Set when [status] is [KycStatus.rejected].
  final KycReason? reason;
  final KycStepState identity;
  final KycStepState payout;
  final KycStepState review;

  /// Each null detail hides its row.
  final String? panMasked;
  final String? name;
  final PayoutMethodSummary? payoutMethod;
  final List<KycEvent> timeline;
}

enum KycAction {
  start('START'),
  resubmit('RESUBMIT');

  const KycAction(this.wire);

  final String wire;
}

/// `409` codes of `POST /v1/host/kyc`: the status changed since 51 read it.
const kycStaleCodes = {'KYC_ALREADY_STARTED', 'KYC_NOT_REJECTED'};

abstract interface class KycRepository {
  Future<KycInfo> status();

  /// Starts or continues KYC. The only next step the contract names is the payout method (33).
  Future<void> act(KycAction action);
}

class KycRemote implements KycRepository {
  KycRemote(this._dio);

  final Dio _dio;

  @override
  Future<KycInfo> status() async {
    try {
      final res = await _dio.get<Object?>('/host/kyc');
      return KycInfo.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<void> act(KycAction action) async {
    try {
      final res = await _dio.post<Object?>('/host/kyc', data: {'action': action.wire});
      final next = Json.of(res.data).str('next');
      if (next != 'PAYOUT_METHOD') throw ContractFailure('unknown KYC next step "$next"');
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final kycRepositoryProvider = Provider<KycRepository>((ref) => KycRemote(ref.watch(dioProvider)));

/// What happened to a document photo.
enum KycDocumentOutcome {
  /// Uploaded and sent with `POST /host/kyc/documents`.
  sent,

  /// The host closed the camera; nothing was sent.
  cancelled,

  /// The scan refused the photo, or was still checking it when polling stopped: the host takes
  /// it again. Nothing was sent.
  retake,
}

/// The camera did not open: no permission, no camera, or no camera plugin on this build.
class KycCameraUnavailable implements Exception {
  const KycCameraUnavailable(this.cause);

  final Object cause;

  @override
  String toString() => 'KycCameraUnavailable($cause)';
}

/// Captures and uploads an identity document (rejections for an unclear document). Tests fake it.
abstract interface class KycDocuments {
  /// Captures a document and uploads it. Throws [KycCameraUnavailable] when the camera does not
  /// open, and an [AppFailure] when the upload or the API call fails.
  Future<KycDocumentOutcome> captureAndUpload();
}

/// Photographs the document with the back camera, uploads it (purpose `KYC_DOCUMENT`) and sends
/// it with `POST /host/kyc/documents`. A photo the scan refused, or one it had not finished
/// checking, is [KycDocumentOutcome.retake]; network and API errors keep their own failure.
class CameraKycDocuments implements KycDocuments {
  CameraKycDocuments({required this.picker, required this.uploader, required this.dio});

  final PhotoPicker picker;
  final Uploader uploader;
  final Dio dio;

  /// Long side of the photo: enough to read a PAN card, small enough to upload on mobile data.
  static const maxDimension = 2000;

  @override
  Future<KycDocumentOutcome> captureAndUpload() async {
    final Uint8List? bytes;
    try {
      bytes = await picker.pick(PhotoSource.camera, maxDimension: maxDimension, rearCamera: true);
    } on Object catch (e) {
      throw KycCameraUnavailable(e);
    }
    if (bytes == null) return KycDocumentOutcome.cancelled;
    try {
      final upload = await uploader.upload(
        purpose: UploadPurpose.kycDocument,
        bytes: bytes,
        contentType: UploadMediaType.jpeg,
      );
      if (upload.state != UploadState.ready) return KycDocumentOutcome.retake;
      await dio.post<Object?>('/host/kyc/documents', data: {'upload_id': upload.uploadId});
      return KycDocumentOutcome.sent;
    } on UploadStillProcessing {
      return KycDocumentOutcome.retake;
    } on AppFailure {
      rethrow;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final kycDocumentsProvider = Provider<KycDocuments>(
  (ref) => CameraKycDocuments(
    picker: ref.watch(photoPickerProvider),
    uploader: ref.watch(uploaderProvider),
    dio: ref.watch(dioProvider),
  ),
);
