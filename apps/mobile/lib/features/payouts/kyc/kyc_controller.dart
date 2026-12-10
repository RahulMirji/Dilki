import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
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

  /// Continue the current draft in 33 without starting another identity revision.
  payoutMethod,

  /// Capture an owned document for the current draft, then submit it for manual review.
  document,

  /// The draft already has a document; submit that same revision for manual review.
  submit,

  /// "Request Cash Out": 34.
  cashOut,

  /// In review: only "Contact support".
  none,
}

KycCta kycCtaOf(KycInfo k) => switch (k.status) {
  KycStatus.notStarted => KycCta.start,
  KycStatus.draft => switch (k.nextAction) {
    KycNextAction.payoutMethod => KycCta.payoutMethod,
    KycNextAction.document => KycCta.document,
    KycNextAction.submit => KycCta.submit,
    KycNextAction.wait => KycCta.none,
    KycNextAction.withdraw => KycCta.cashOut,
  },
  KycStatus.rejected => KycCta.resubmit,
  KycStatus.verified => KycCta.cashOut,
  KycStatus.inReview || KycStatus.manualReview => KycCta.none,
};

/// Contact support shows while the host waits or must fix something.
bool kycShowsSupport(KycInfo k) =>
    k.status == KycStatus.inReview || k.status == KycStatus.manualReview || k.status == KycStatus.rejected;

/// An unclear document is fixed with a new photo, not new payout details.
bool kycNeedsDocument(KycInfo k) =>
    k.reason == KycReason.documentUnclear || (k.status == KycStatus.draft && k.nextAction == KycNextAction.document);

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
  int _epoch = 0, _loadGeneration = 0, _actionGeneration = 0;
  String? _account;

  bool _current(int epoch, String? account) =>
      ref.mounted &&
      _epoch == epoch &&
      account != null &&
      account.isNotEmpty &&
      ref.read(chatAccountProvider) == account;

  @override
  KycState build() {
    _account = ref.watch(chatAccountProvider);
    ref.watch(kycRepositoryProvider);
    ref.watch(kycDocumentsProvider);
    final epoch = ++_epoch;
    ++_loadGeneration;
    ++_actionGeneration;
    _loading = null;
    ref.onDispose(() {
      ++_epoch;
      ++_actionGeneration;
    });
    unawaited(Future.microtask(() => _load(expectedEpoch: epoch)));
    return const KycLoading();
  }

  Future<void> load() {
    final loading = _loading;
    if (loading != null) return loading;
    final request = _load();
    _loading = request;
    return request.whenComplete(() {
      if (identical(_loading, request)) _loading = null;
    });
  }

  /// Reads the status again without the skeleton (back from 33); a failure keeps what is shown.
  Future<void> refresh() => load();

  Future<void> _load({int? expectedEpoch}) async {
    if (expectedEpoch != null && expectedEpoch != _epoch) return;
    final epoch = _epoch, account = _account, generation = ++_loadGeneration;
    if (!_current(epoch, account)) return;
    final repository = ref.read(kycRepositoryProvider);
    if (state is! KycLoaded) state = const KycLoading();
    try {
      final info = await repository.status();
      if (!_current(epoch, account) || generation != _loadGeneration) return;
      final shown = state;
      state = KycLoaded(info, acting: shown is KycLoaded && shown.acting);
    } on Object catch (e) {
      if (!_current(epoch, account) || generation != _loadGeneration) return;
      if (state is! KycLoaded) state = KycFailed(AppFailure.from(e));
    }
  }

  /// Runs the status's bottom action (start or resubmit).
  Future<KycActResult> act() async {
    final s = state;
    if (s is! KycLoaded || s.acting) return const KycNothing();
    final cta = kycCtaOf(s.info);
    if (cta == KycCta.none || cta == KycCta.cashOut) return const KycNothing();
    final epoch = _epoch, account = _account, action = ++_actionGeneration;
    bool current() => _current(epoch, account) && _actionGeneration == action;
    if (!current()) return const KycNothing();
    final repository = ref.read(kycRepositoryProvider), documents = ref.read(kycDocumentsProvider);
    ++_loadGeneration;
    _loading = null;
    var info = s.info;
    state = KycLoaded(s.info, acting: true);

    Future<void> update() async {
      final latest = await repository.status();
      if (!current()) throw const CancelledFailure();
      info = latest;
      state = KycLoaded(info, acting: true);
    }

    Future<void> finishRefresh() async {
      try {
        await update();
      } on Object {
        // The mutation was confirmed; a failed refresh keeps its last owned projection.
      }
    }

    try {
      if (cta == KycCta.start || cta == KycCta.resubmit) {
        await repository.act(cta == KycCta.start ? KycAction.start : KycAction.resubmit);
        if (!current()) return const KycNothing();
        await update();
        if (info.status != KycStatus.draft) return const KycStale();
        if (cta == KycCta.start || !kycNeedsDocument(s.info)) return const KycOpenPayout();
      }
      if (cta == KycCta.payoutMethod) return const KycOpenPayout();
      if (cta == KycCta.document || cta == KycCta.resubmit) {
        final outcome = await documents.captureAndUpload();
        if (!current()) return const KycNothing();
        switch (outcome) {
          case KycDocumentOutcome.cancelled:
            return const KycNothing();
          case KycDocumentOutcome.retake:
            return const KycDocumentRetake();
          case KycDocumentOutcome.sent:
            await finishRefresh();
            if (!current()) return const KycNothing();
            return const KycDocumentSent();
        }
      }
      await repository.act(KycAction.submit);
      if (!current()) return const KycNothing();
      await finishRefresh();
      if (!current()) return const KycNothing();
      return const KycDocumentSent();
    } on KycCameraUnavailable {
      if (!current()) return const KycNothing();
      return const KycDocumentUnavailable();
    } on Object catch (e) {
      if (!current() || e is CancelledFailure) return const KycNothing();
      final failure = AppFailure.from(e);
      if (failure is ApiFailure && kycStaleCodes.contains(failure.code)) {
        await finishRefresh();
        if (!current()) return const KycNothing();
        return const KycStale();
      }
      return KycActFailed(failure);
    } finally {
      if (current()) {
        final shown = state;
        state = KycLoaded(shown is KycLoaded ? shown.info : info);
      }
    }
  }
}

final kycControllerProvider = NotifierProvider.autoDispose<KycController, KycState>(KycController.new);
