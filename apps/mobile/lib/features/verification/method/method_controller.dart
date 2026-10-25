import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';

/// 07 Verification Method.
sealed class MethodState {
  const MethodState();
}

/// Checking for an existing application (07 Loading).
final class MethodLoading extends MethodState {
  const MethodLoading();
}

/// No open application: pick the method. [failed] when the check could not run.
final class MethodReady extends MethodState {
  const MethodReady({required this.selected, this.failed = false});
  final bool selected;
  final bool failed;
}

/// An application already exists: leave 07 for [screenId] (10 pending, 24 approved).
final class MethodRedirect extends MethodState {
  const MethodRedirect(this.screenId);
  final String screenId;
}

class MethodController extends Notifier<MethodState> {
  @override
  MethodState build() {
    unawaited(Future.microtask(load));
    return const MethodLoading();
  }

  Future<void> load() async {
    state = const MethodLoading();
    try {
      final status = await ref.read(verificationRepositoryProvider).applicationStatus();
      if (!ref.mounted) return;
      state = switch (status) {
        ApplicationStatus.pending => const MethodRedirect('10'),
        ApplicationStatus.approved => const MethodRedirect('24'),
        ApplicationStatus.none || ApplicationStatus.rejected => const MethodReady(selected: false),
      };
    } on AppFailure {
      if (ref.mounted) state = const MethodReady(selected: false, failed: true);
    }
  }

  void select() {
    if (state case MethodReady(:final failed)) state = MethodReady(selected: true, failed: failed);
  }
}

final methodControllerProvider = NotifierProvider.autoDispose<MethodController, MethodState>(MethodController.new);
