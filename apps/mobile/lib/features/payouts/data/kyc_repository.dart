import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

T _parse<T extends Enum>(List<T> values, String Function(T) wire, String value, String what) =>
    values.firstWhere((v) => wire(v) == value, orElse: () => throw ContractFailure('unknown $what "$value"'));

enum KycStatus {
  notStarted('NOT_STARTED'),
  draft('DRAFT'),
  inReview('IN_REVIEW'),
  verified('VERIFIED'),
  rejected('REJECTED'),

  /// A person reviews the details after 3 failed automatic checks.
  manualReview('MANUAL_REVIEW');

  const KycStatus(this.wire);

  final String wire;

  static KycStatus parse(String v) => _parse(values, (s) => s.wire, v, 'KYC status');
}

enum KycNextAction {
  payoutMethod('PAYOUT_METHOD'),
  document('DOCUMENT'),
  submit('SUBMIT'),
  wait('WAIT'),
  withdraw('WITHDRAW');

  const KycNextAction(this.wire);
  final String wire;

  static KycNextAction parse(String value) => _parse(values, (action) => action.wire, value, 'KYC next action');
}

enum KycReason {
  manualReviewRejected('MANUAL_REVIEW_REJECTED'),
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
    this.nextAction = KycNextAction.payoutMethod,
    this.revision = 0,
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
    final revision = j.raw.containsKey('revision') ? j.integer('revision') : 0;
    if (revision < 0 || (status == KycStatus.draft && revision < 1)) {
      throw const ContractFailure('"revision" is invalid for this KYC status');
    }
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
      nextAction: KycNextAction.parse(j.str('next_action')),
      revision: revision,
    );
  }

  final KycStatus status;
  final KycNextAction nextAction;
  final int revision;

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
  resubmit('RESUBMIT'),
  submit('SUBMIT');

  const KycAction(this.wire);

  final String wire;
}

/// `409` codes of `POST /v1/host/kyc`: the status changed since 51 read it.
const kycStaleCodes = {
  'KYC_ALREADY_STARTED',
  'KYC_NOT_REJECTED',
  'KYC_REVISION_CONFLICT',
  'KYC_DETAILS_REQUIRED',
  'KYC_DOCUMENT_REQUIRED',
};

abstract interface class KycRepository {
  Future<KycInfo> status();

  /// Starts or continues KYC. The only next step the contract names is the payout method (33).
  Future<void> act(KycAction action);
}

class KycRemote implements KycRepository {
  KycRemote(this._dio, {String? accountId, bool Function()? isCurrentAccount})
    : _scope = _KycAccountScope(accountId, isCurrentAccount);

  final Dio _dio;
  final _KycAccountScope _scope;
  KycInfo? _lastInfo;

  @override
  Future<KycInfo> status() => _scope.call(() async {
    final res = await _dio.get<Object?>('/host/kyc', options: _scope.options);
    _scope.assertActive();
    final info = KycInfo.fromJson(Json.of(res.data));
    _lastInfo = info;
    return info;
  });

  @override
  Future<void> act(KycAction action) => _scope.call(() async {
    final info = action == KycAction.submit ? (_lastInfo ?? await status()) : null;
    _scope.assertActive();
    if (info != null && (info.status != KycStatus.draft || info.revision < 1)) {
      throw const ApiFailure(status: 409, code: 'KYC_REVISION_CONFLICT');
    }
    final res = await _dio.post<Object?>(
      '/host/kyc',
      data: {'action': action.wire, if (info != null) 'revision': info.revision},
      options: _scope.options,
    );
    final next = Json.of(res.data).str('next');
    if (next != 'PAYOUT_METHOD') throw ContractFailure('unknown KYC next step "$next"');
    _scope.assertActive();
    _lastInfo = null;
  });

  void dispose() {
    _scope.dispose();
    _lastInfo = null;
  }
}

final kycRepositoryProvider = Provider<KycRepository>((ref) {
  final account = ref.watch(chatAccountProvider);
  final remote = KycRemote(
    ref.watch(dioProvider),
    accountId: account,
    isCurrentAccount: () => ref.mounted && ref.read(chatAccountProvider) == account,
  );
  ref.onDispose(remote.dispose);
  return remote;
});

/// Every stage belongs to the authenticated account that opened this flow.
class _KycAccountScope {
  _KycAccountScope(this.accountId, this.isCurrentAccount);

  final String? accountId;
  final bool Function()? isCurrentAccount;
  bool _closed = false;

  Options get options => Options(extra: {'expectedAccountId': accountId});

  void assertActive() {
    if (_closed || accountId == null || accountId!.isEmpty || !(isCurrentAccount?.call() ?? true)) {
      throw const CancelledFailure();
    }
  }

  Future<T> call<T>(Future<T> Function() run) async {
    try {
      assertActive();
      final result = await run();
      assertActive();
      return result;
    } on Object catch (error) {
      assertActive();
      throw AppFailure.from(error);
    }
  }

  void dispose() => _closed = true;
}

/// Generated upload calls have no account option; financial uploads add it at this boundary.
class _KycUploadsApi extends UploadsApi {
  _KycUploadsApi(this._api, Dio storage, this._scope) : super(_api, storage);

  final Dio _api;
  final _KycAccountScope _scope;

  @override
  Future<UploadTicket> sign({
    required UploadPurpose purpose,
    required String contentType,
    required int size,
    String? checksum,
  }) => _scope.call(() async {
    if (purpose != UploadPurpose.kycDocument) throw const ContractFailure('Not a financial document upload');
    final res = await _api.post<Object?>(
      '/uploads/sign',
      data: {'purpose': purpose.wire, 'content_type': contentType, 'size_bytes': size, 'sha256': checksum},
      options: _scope.options,
    );
    return UploadTicket.fromJson(res.data);
  });

  @override
  Future<void> send(UploadTicket ticket, Uint8List bytes, {void Function(double)? onProgress}) =>
      _scope.call(() => super.send(ticket, bytes, onProgress: onProgress));

  @override
  Future<UploadStatus> complete(String uploadId) => _scope.call(() async {
    final res = await _api.post<Object?>('/uploads/${Uri.encodeComponent(uploadId)}/complete', options: _scope.options);
    return UploadStatus.fromJson(res.data);
  });

  @override
  Future<UploadStatus> status(String uploadId) => _scope.call(() async {
    final res = await _api.get<Object?>('/uploads/${Uri.encodeComponent(uploadId)}', options: _scope.options);
    return UploadStatus.fromJson(res.data);
  });
}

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
  CameraKycDocuments({
    required this.picker,
    required this.uploader,
    required this.dio,
    String? accountId,
    bool Function()? isCurrentAccount,
  }) : _scope = _KycAccountScope(accountId, isCurrentAccount);

  CameraKycDocuments._(this._scope, {required this.picker, required this.uploader, required this.dio});

  final PhotoPicker picker;
  final Uploader uploader;
  final Dio dio;
  final _KycAccountScope _scope;

  /// Long side of the photo: enough to read a PAN card, small enough to upload on mobile data.
  static const maxDimension = 2000;

  @override
  Future<KycDocumentOutcome> captureAndUpload() async {
    _scope.assertActive();
    final snapshot = await _scope.call(() async {
      final res = await dio.get<Object?>('/host/kyc', options: _scope.options);
      return KycInfo.fromJson(Json.of(res.data));
    });
    if (snapshot.status != KycStatus.draft || snapshot.revision < 1) {
      throw const ApiFailure(status: 409, code: 'KYC_REVISION_CONFLICT');
    }
    final Uint8List? bytes;
    try {
      bytes = await picker.pick(PhotoSource.camera, maxDimension: maxDimension, rearCamera: true);
    } on Object catch (e) {
      _scope.assertActive();
      throw KycCameraUnavailable(e);
    }
    _scope.assertActive();
    if (bytes == null) return KycDocumentOutcome.cancelled;
    try {
      final upload = await uploader.upload(
        purpose: UploadPurpose.kycDocument,
        bytes: bytes,
        contentType: UploadMediaType.jpeg,
      );
      _scope.assertActive();
      if (upload.state != UploadState.ready) return KycDocumentOutcome.retake;
      await _scope.call(
        () => dio.post<Object?>(
          '/host/kyc/documents',
          data: {'upload_id': upload.uploadId, 'revision': snapshot.revision},
          options: _scope.options,
        ),
      );
      await _scope.call(() async {
        final res = await dio.post<Object?>(
          '/host/kyc',
          data: {'action': KycAction.submit.wire, 'revision': snapshot.revision},
          options: _scope.options,
        );
        final next = Json.of(res.data).str('next');
        if (next != 'PAYOUT_METHOD') throw ContractFailure('unknown KYC next step "$next"');
      });
      return KycDocumentOutcome.sent;
    } on UploadStillProcessing {
      _scope.assertActive();
      return KycDocumentOutcome.retake;
    } on AppFailure {
      _scope.assertActive();
      rethrow;
    } on Object catch (e) {
      _scope.assertActive();
      throw AppFailure.from(e);
    }
  }

  void dispose() => _scope.dispose();
}

final kycDocumentsProvider = Provider<KycDocuments>((ref) {
  final account = ref.watch(chatAccountProvider);
  final scope = _KycAccountScope(account, () => ref.mounted && ref.read(chatAccountProvider) == account);
  final dio = ref.watch(dioProvider);
  final documents = CameraKycDocuments._(
    scope,
    picker: ref.watch(photoPickerProvider),
    uploader: Uploader(_KycUploadsApi(dio, ref.watch(storageDioProvider), scope)),
    dio: dio,
  );
  ref.onDispose(documents.dispose);
  return documents;
});
