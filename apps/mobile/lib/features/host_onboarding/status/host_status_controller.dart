import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 10 and 11: the latest verification status, polled while pending (the decision push
/// arrives through the same endpoint until the WebSocket lands). Null until the first answer.
class HostStatusController extends Notifier<VerificationStatus?> {
  static const pollEvery = Duration(seconds: 30);

  Timer? _poll;

  @override
  VerificationStatus? build() {
    ref.onDispose(() => _poll?.cancel());
    unawaited(Future.microtask(refresh));
    return null;
  }

  Future<void> refresh() async {
    try {
      final next = await ref.read(hostStatusRepositoryProvider).status();
      if (!ref.mounted) return;
      state = next;
      _poll?.cancel();
      if (next is VerificationPending) _poll = Timer(pollEvery, () => unawaited(refresh()));
    } on AppFailure {
      // Offline or a hiccup: the screen keeps what it shows and tries again later.
      if (ref.mounted) _poll = Timer(pollEvery, () => unawaited(refresh()));
    }
  }
}

final hostStatusControllerProvider = NotifierProvider.autoDispose<HostStatusController, VerificationStatus?>(
  HostStatusController.new,
);
