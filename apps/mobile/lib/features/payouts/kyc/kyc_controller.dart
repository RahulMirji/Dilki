import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class KycState {
  const KycState();
}

class KycLoading extends KycState {
  const KycLoading();
}

class KycFailed extends KycState {
  const KycFailed(this.failure);

  final AppFailure failure;
}

class KycLoaded extends KycState {
  const KycLoaded(this.info, {this.acting = false});

  final KycInfo info;

  /// Starting or resubmitting is in flight.
  final bool acting;
}

/// The bottom action of 51, from the status.
enum KycCta {
  /// "Complete KYC": `POST {action: START}`, then 33.
  start,

  /// "Re-upload details": `POST {action: RESUBMIT}`, then 33 (or the document camera).
  resubmit,

  /// "Request Cash Out": 34.
  cashOut,

  /// In review: only "Contact support".
  none,
}

KycCta kycCtaOf(KycInfo k) => switch (k.status) {
  KycStatus.notStarted => KycCta.start,
  KycStatus.rejected => KycCta.resubmit,
  KycStatus.verified => KycCta.cashOut,
  KycStatus.inReview || KycStatus.manualReview => KycCta.none,
};

/// Contact support shows while the host waits or must fix something.
bool kycShowsSupport(KycInfo k) =>
    k.status == KycStatus.inReview || k.status == KycStatus.manualReview || k.status == KycStatus.rejected;

/// An unclear document is fixed with a new photo, not new payout details.
bool kycNeedsDocument(KycInfo k) => k.reason == KycReason.documentUnclear;

sealed class KycActResult {
  const KycActResult();
}

/// The server accepted; open 33.
class KycOpenPayout extends KycActResult {
  const KycOpenPayout();
}

/// A new document was uploaded; the status was read again.
class KycDocumentSent extends KycActResult {
  const KycDocumentSent();
}

/// The status changed since it was read (409); it was read again.
class KycStale extends KycActResult {
  const KycStale();
}

class KycActFailed extends KycActResult {
  const KycActFailed(this.failure);

  final AppFailure failure;
}

/// The scan refused the document photo, or had not finished checking it: take it again.
class KycDocumentRetake extends KycActResult {
  const KycDocumentRetake();
}

/// The camera did not open for the document photo (no permission or no camera).
class KycDocumentUnavailable extends KycActResult {
  const KycDocumentUnavailable();
}

/// Nothing to do (already acting, cancelled, or the status has no such action).
class KycNothing extends KycActResult {
  const KycNothing();
}

class KycController extends Notifier<KycState> {
  Future<void>? _loading;

  @override
  KycState build() {
    unawaited(Future.microtask(load));
    return const KycLoading();
  }

  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  /// Reads the status again without the skeleton (back from 33); a failure keeps what is shown.
  Future<void> refresh() => load();

  Future<void> _load() async {
    if (state is! KycLoaded) state = const KycLoading();
    try {
      final info = await ref.read(kycRepositoryProvider).status();
      if (ref.mounted) state = KycLoaded(info);
    } on Object catch (e) {
      if (!ref.mounted) return;
      if (state is! KycLoaded) state = KycFailed(AppFailure.from(e));
    }
  }

  /// Runs the status's bottom action (start or resubmit).
  Future<KycActResult> act() async {
    final s = state;
    if (s is! KycLoaded || s.acting) return const KycNothing();
    final cta = kycCtaOf(s.info);
    if (cta != KycCta.start && cta != KycCta.resubmit) return const KycNothing();
    state = KycLoaded(s.info, acting: true);
    try {
      if (cta == KycCta.resubmit && kycNeedsDocument(s.info)) {
        final outcome = await ref.read(kycDocumentsProvider).captureAndUpload();
        if (ref.mounted) state = KycLoaded(s.info);
        switch (outcome) {
          case KycDocumentOutcome.cancelled:
            return const KycNothing();
          case KycDocumentOutcome.retake:
            return const KycDocumentRetake();
          case KycDocumentOutcome.sent:
            if (ref.mounted) await refresh();
            return const KycDocumentSent();
        }
      }
      await ref.read(kycRepositoryProvider).act(cta == KycCta.start ? KycAction.start : KycAction.resubmit);
      if (ref.mounted) state = KycLoaded(s.info);
      return const KycOpenPayout();
    } on KycCameraUnavailable {
      if (ref.mounted) state = KycLoaded(s.info);
      return const KycDocumentUnavailable();
    } on Object catch (e) {
      final failure = AppFailure.from(e);
      if (!ref.mounted) return KycActFailed(failure);
      state = KycLoaded(s.info);
      if (failure is ApiFailure && kycStaleCodes.contains(failure.code)) {
        await refresh();
        return const KycStale();
      }
      return KycActFailed(failure);
    }
  }
}

final kycControllerProvider = NotifierProvider.autoDispose<KycController, KycState>(KycController.new);
