import 'dart:io';

import 'package:dio/dio.dart';

/// Everything that can go wrong talking to the API, in the terms the screens need.
sealed class AppFailure implements Exception {
  const AppFailure();

  /// Maps any error thrown by the API layer to an [AppFailure].
  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    if (error is DioException) return _fromDio(error);
    if (error is SocketException || error is HttpException) return const NetworkFailure();
    return UnexpectedFailure(error.toString());
  }

  static AppFailure _fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkFailure(timedOut: true);
      case DioExceptionType.transformTimeout:
        return const UnexpectedFailure('response transform timed out');
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badResponse:
        return ApiFailure.fromResponse(e.response);
      case DioExceptionType.cancel:
        return const CancelledFailure();
      case DioExceptionType.badCertificate:
        // Not a connectivity problem: a TLS failure can be an attack (review L-09).
        return const SecurityFailure();
      case DioExceptionType.unknown:
        final inner = e.error;
        if (inner is AppFailure) return inner;
        if (inner is SocketException || inner is HttpException) return const NetworkFailure();
        return UnexpectedFailure(e.message ?? inner.toString());
    }
  }
}

/// The server answered with an error envelope: `{"error": {"code", "message", "retry_after"}}`.
class ApiFailure extends AppFailure {
  const ApiFailure({
    required this.status,
    required this.code,
    this.message,
    this.retryAfter,
    this.attemptsLeft,
    this.details = const {},
  });

  factory ApiFailure.fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    final data = response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      final code = err['code'];
      final retry = err['retry_after'];
      final details = err['details'];
      final attempts = details is Map ? details['attempts_left'] : err['attempts_left'];
      return ApiFailure(
        status: status,
        code: code is String && code.isNotEmpty ? code : 'HTTP_${status ?? 0}',
        message: err['message'] is String ? err['message'] as String : null,
        retryAfter: retry is num ? Duration(seconds: retry.round()) : null,
        attemptsLeft: attempts is num ? attempts.toInt() : null,
        details: details is Map ? details.map((key, value) => MapEntry(key.toString(), value)) : const {},
      );
    }
    return ApiFailure(status: status, code: 'HTTP_${status ?? 0}');
  }

  final int? status;
  final String code;

  /// Localized message from the server (`Accept-Language`). Screens use their own copy for
  /// the codes they know.
  final String? message;
  final Duration? retryAfter;
  final int? attemptsLeft;
  final Map<String, Object?> details;

  @override
  String toString() => 'ApiFailure($status, $code)';
}

/// No connection, DNS failure, connection reset or timeout.
class NetworkFailure extends AppFailure {
  const NetworkFailure({this.timedOut = false});

  final bool timedOut;

  @override
  String toString() => 'NetworkFailure(timedOut: $timedOut)';
}

/// The response did not match the contract (a required field is missing or has the wrong
/// type). The screen shows its error state; there is never a default value.
class ContractFailure extends AppFailure {
  const ContractFailure(this.detail);

  final String detail;

  @override
  String toString() => 'ContractFailure($detail)';
}

/// The build has no API base URL (`--dart-define-from-file` missing).
class ConfigurationFailure extends AppFailure {
  const ConfigurationFailure();
}

/// The Keychain or Keystore failed (review M-04): common on Android after a backup restore
/// or a Keystore reset. Screens treat it like a request that did not go through.
class StorageFailure extends AppFailure {
  const StorageFailure(this.detail);

  final String detail;

  @override
  String toString() => 'StorageFailure($detail)';
}

/// The TLS handshake failed (bad or untrusted certificate). Kept apart from
/// [NetworkFailure] so it is never shown or retried as "no internet".
class SecurityFailure extends AppFailure {
  const SecurityFailure();
}

class CancelledFailure extends AppFailure {
  const CancelledFailure();
}

class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(this.detail);

  final String detail;

  @override
  String toString() => 'UnexpectedFailure($detail)';
}
