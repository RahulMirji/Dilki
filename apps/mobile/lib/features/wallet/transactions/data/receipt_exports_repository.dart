import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

enum ReceiptExportState { queued, processing, accepted, failed, cancelled, empty, review }

class ReceiptEmailChallenge {
  const ReceiptEmailChallenge({
    required this.id,
    required this.maskedDestination,
    required this.resendAfter,
    required this.expiresIn,
  });

  factory ReceiptEmailChallenge.fromJson(Json json) => ReceiptEmailChallenge(
    id: json.str('challenge_id'),
    maskedDestination: json.str('masked_destination'),
    resendAfter: Duration(seconds: json.integer('resend_after_seconds')),
    expiresIn: Duration(seconds: json.integer('expires_in_seconds')),
  );

  final String id;
  final String maskedDestination;
  final Duration resendAfter;
  final Duration expiresIn;
}

class ReceiptExport {
  const ReceiptExport({
    required this.id,
    required this.state,
    required this.captured,
    this.maskedDestination,
    this.failureCode,
  });

  factory ReceiptExport.fromJson(Json json) => ReceiptExport(
    id: json.str('export_id'),
    state: switch (json.str('status')) {
      'QUEUED' => ReceiptExportState.queued,
      'PROCESSING' => ReceiptExportState.processing,
      'ACCEPTED' => ReceiptExportState.accepted,
      'FAILED' => ReceiptExportState.failed,
      'CANCELLED' => ReceiptExportState.cancelled,
      'EMPTY' => ReceiptExportState.empty,
      'REVIEW' => ReceiptExportState.review,
      final value => throw ContractFailure('Unknown receipt export status: $value'),
    },
    captured: json.boolean('captured'),
    maskedDestination: json.strOrNull('masked_destination'),
    failureCode: json.strOrNull('failure_code'),
  );

  final String id;
  final ReceiptExportState state;
  final bool captured;
  final String? maskedDestination;
  final String? failureCode;
}

abstract interface class ReceiptExportsRepository {
  String? get lastExportId;
  bool get hasPendingRequest;
  Future<ReceiptEmailChallenge> sendCode(String email);
  Future<ReceiptExport> verifyAndQueue(String challengeId, String code, {DateTime? from, DateTime? to});
  Future<ReceiptExport> queuePending();
  Future<ReceiptExport> status(String exportId);
}

/// Destination grants and retry keys belong to this account's in-memory repository lifecycle.
class ReceiptExportsRemote implements ReceiptExportsRepository {
  ReceiptExportsRemote(this._dio, {required this.accountId, String Function()? idempotencyKey})
    : _key = idempotencyKey ?? (() => const Uuid().v4());

  final Dio _dio;
  final String? accountId;
  final String Function() _key;
  String? _destinationGrant;
  String? _pendingKey;
  Map<String, String> _pendingRange = const {};
  Future<ReceiptExport>? _createFlight;
  bool _closed = false;

  @override
  String? lastExportId;

  @override
  bool get hasPendingRequest => _destinationGrant != null && _pendingKey != null;

  Options get _options => Options(extra: {'expectedAccountId': accountId});

  void _assertAccount() {
    if (_closed || accountId == null || accountId!.isEmpty) throw const CancelledFailure();
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      _assertAccount();
      final result = await run();
      _assertAccount();
      return result;
    } on Object catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<ReceiptEmailChallenge> sendCode(String email) => _call(() async {
    if (hasPendingRequest) throw const ApiFailure(status: 409, code: 'RECEIPT_EXPORT_PENDING');
    final response = await _dio.post<Object?>(
      '/wallet/receipts/email-challenges',
      data: {'email': email.trim()},
      options: _options,
    );
    return ReceiptEmailChallenge.fromJson(Json.of(response.data));
  });

  @override
  Future<ReceiptExport> verifyAndQueue(String challengeId, String code, {DateTime? from, DateTime? to}) =>
      _call(() async {
        if (!hasPendingRequest) {
          if ((from == null) != (to == null) ||
              (from != null && to != null && (!from.isBefore(to) || to.difference(from) > const Duration(days: 366)))) {
            throw const ApiFailure(status: 422, code: 'RECEIPT_RANGE_INVALID');
          }
          final range = {
            if (from != null) 'from': from.toUtc().toIso8601String(),
            if (to != null) 'to': to.toUtc().toIso8601String(),
          };
          final response = await _dio.post<Object?>(
            '/wallet/receipts/email-challenges/${Uri.encodeComponent(challengeId)}/verify',
            data: {'code': code.trim()},
            options: _options,
          );
          _assertAccount();
          final data = Json.of(response.data);
          final grant = data.str('destination_grant');
          if (grant.isEmpty || data.integer('expires_in_seconds') <= 0) {
            throw const ContractFailure('Invalid receipt destination grant');
          }
          _destinationGrant = grant;
          _pendingKey = _key();
          _pendingRange = range;
        }
        return queuePending();
      });

  @override
  Future<ReceiptExport> queuePending() {
    final current = _createFlight;
    if (current != null) return current;
    final request = _queuePending();
    _createFlight = request;
    return request.whenComplete(() => _createFlight = null);
  }

  Future<ReceiptExport> _queuePending() => _call(() async {
    final grant = _destinationGrant, key = _pendingKey;
    if (grant == null || key == null) throw const ContractFailure('Receipt destination has not been verified');
    // A lost response may follow committed grant consumption. Retry the identical body and key.
    late final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        '/wallet/receipts/export',
        data: {'destination_grant': grant, ..._pendingRange},
        options: Options(headers: {'Idempotency-Key': key}, extra: _options.extra),
      );
    } on Object catch (error) {
      final failure = AppFailure.from(error);
      if (failure is ApiFailure &&
          {409, 422}.contains(failure.status) &&
          const {
            'RECEIPT_EMAIL_GRANT_INVALID',
            'RECEIPT_EXPORT_CONFLICT',
            'RECEIPT_RANGE_INVALID',
            'RECEIPT_RANGE_TOO_LARGE',
            'VALIDATION_FAILED',
          }.contains(failure.code)) {
        _destinationGrant = null;
        _pendingKey = null;
        _pendingRange = const {};
      }
      rethrow;
    }
    _assertAccount();
    final result = ReceiptExport.fromJson(Json.of(response.data));
    lastExportId = result.id;
    _destinationGrant = null;
    _pendingKey = null;
    _pendingRange = const {};
    return result;
  });

  @override
  Future<ReceiptExport> status(String exportId) => _call(() async {
    final response = await _dio.get<Object?>(
      '/wallet/receipts/exports/${Uri.encodeComponent(exportId)}',
      options: _options,
    );
    return ReceiptExport.fromJson(Json.of(response.data));
  });

  void dispose() {
    _closed = true;
    _destinationGrant = null;
    _pendingKey = null;
    _pendingRange = const {};
    lastExportId = null;
  }
}

final receiptExportsRepositoryProvider = Provider<ReceiptExportsRepository>((ref) {
  final repository = ReceiptExportsRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider));
  ref.onDispose(repository.dispose);
  return repository;
});
