import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 10 and 11: the latest verification status, polled while pending (the decision push
/// arrives through the same endpoint until the WebSocket lands). Null until the first answer.
class HostStatusController extends Notifier<VerificationStatus?> {
  static const pollEvery = Duration(seconds: 30);

  Timer? _poll;
  bool _loading = false;
  bool _active = true;

  @override
  VerificationStatus? build() {
    ref.onDispose(() => _poll?.cancel());
    unawaited(Future.microtask(refresh));
    return null;
  }

  Future<void> refresh() async {
    if (_loading || !_active) return;
    _loading = true;
    _poll?.cancel();
    try {
      final next = await ref.read(hostStatusRepositoryProvider).status();
      if (!ref.mounted) return;
      state = next;
      _poll?.cancel();
      if (_active && next is VerificationPending) _poll = Timer(pollEvery, () => unawaited(refresh()));
      if (_active && next is VerificationRejected && !next.canReapply && next.retryAt != null) {
        final wait = next.retryAt!.difference(DateTime.now());
        _poll = Timer(wait > Duration.zero ? wait : pollEvery, () => unawaited(refresh()));
      }
    } on AppFailure {
      // Offline or a hiccup: the screen keeps what it shows and tries again later.
      if (ref.mounted) {
        state ??= const VerificationUnavailable();
        if (_active) _poll = Timer(pollEvery, () => unawaited(refresh()));
      }
    } finally {
      _loading = false;
    }
  }

  void setActive(bool active) {
    _active = active;
    _poll?.cancel();
    if (active) unawaited(refresh());
  }
}

final hostStatusControllerProvider = NotifierProvider.autoDispose<HostStatusController, VerificationStatus?>(
  HostStatusController.new,
);
