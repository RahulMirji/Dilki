import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';

/// Causes retained by screen state; connectivity is only called offline when observed.
enum FailureKind {
  offline,
  connection,
  timeout,
  rateLimited,
  unauthorized,
  forbidden,
  unavailable,
  validation,
  server,
  security,
  storage,
  configuration,
  unexpected,
  cancelled,
}

/// Localized recovery copy. The feature supplies the task's title, not raw server text.
class FailureMessage {
  const FailureMessage({required this.title, required this.body, required this.kind});

  final String title;
  final String body;
  final FailureKind kind;

  String get description => '$title\n$body';

  bool get retryable => switch (kind) {
    FailureKind.unauthorized ||
    FailureKind.forbidden ||
    FailureKind.unavailable ||
    FailureKind.validation ||
    FailureKind.security ||
    FailureKind.configuration ||
    FailureKind.cancelled => false,
    _ => true,
  };

  static FailureKind kindOf(AppFailure? failure, {bool? online, int retrySeconds = 0}) {
    if (failure is CancelledFailure) return FailureKind.cancelled;
    if (failure is StorageFailure) return FailureKind.storage;
    if (failure is ConfigurationFailure) return FailureKind.configuration;
    if (failure is SecurityFailure) return FailureKind.security;
    if (retrySeconds > 0) return FailureKind.rateLimited;
    if (failure is ApiFailure) {
      if (failure.status == 429 || failure.code == 'RATE_LIMITED') return FailureKind.rateLimited;
      if (failure.status == 401) return FailureKind.unauthorized;
      if (failure.status == 403) return FailureKind.forbidden;
      if (failure.status == 404 || failure.status == 410) return FailureKind.unavailable;
      if (failure.status == 400 || failure.status == 422) return FailureKind.validation;
      if ((failure.status ?? 0) >= 500) return FailureKind.server;
    }
    if (online == false) return FailureKind.offline;
    if (failure is NetworkFailure) return failure.timedOut ? FailureKind.timeout : FailureKind.connection;
    return FailureKind.unexpected;
  }

  static FailureMessage resolve(
    AppLocalizations l, {
    AppFailure? failure,
    required String title,
    String? fallbackBody,
    bool? online,
    int retrySeconds = 0,
  }) {
    final kind = kindOf(failure, online: online, retrySeconds: retrySeconds);
    final body = switch (kind) {
      FailureKind.offline => l.failureOfflineBody,
      FailureKind.connection => l.failureConnectionBody,
      FailureKind.timeout => l.failureTimeoutBody,
      FailureKind.rateLimited =>
        retrySeconds > 0
            ? l.failureRateLimitBody(formatCountdown(Duration(seconds: retrySeconds)))
            : l.failureRateLimitUnknownBody,
      FailureKind.unauthorized => l.failureSessionBody,
      FailureKind.forbidden => l.failureForbiddenBody,
      FailureKind.unavailable => l.failureUnavailableBody,
      FailureKind.validation => l.failureValidationBody,
      FailureKind.server => l.failureServerBody,
      FailureKind.security => l.failureSecureBody,
      FailureKind.unexpected => fallbackBody ?? l.failureUnexpectedBody,
      FailureKind.storage => l.failureStorageBody,
      FailureKind.configuration => l.failureConfigurationBody,
      FailureKind.cancelled => '',
    };
    return FailureMessage(title: title, body: body, kind: kind);
  }
}
