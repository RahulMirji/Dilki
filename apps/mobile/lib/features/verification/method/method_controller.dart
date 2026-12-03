import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  const MethodReady({required this.selected, this.failed = false, this.failure});
  final bool selected;
  final bool failed;
  final AppFailure? failure;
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
    final previous = state;
    state = const MethodLoading();
    try {
      final status = await ref.read(verificationRepositoryProvider).applicationStatus();
      if (!ref.mounted) return;
      state = switch (status) {
        ApplicationStatus.pending || ApplicationStatus.approved => MethodRedirect(
          ref.read(sessionProvider)?.hostStage == null
              ? (status == ApplicationStatus.pending ? '10' : '11')
              : screenForSession(ref.read(sessionProvider)!),
        ),
        ApplicationStatus.none || ApplicationStatus.rejected => const MethodReady(selected: false),
      };
    } on CancelledFailure {
      if (ref.mounted) state = previous;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = MethodReady(selected: false, failed: true, failure: failure);
    }
  }

  void select() {
    if (state case MethodReady(:final failed, :final failure)) {
      state = MethodReady(selected: true, failed: failed, failure: failure);
    }
  }
}

final methodControllerProvider = NotifierProvider.autoDispose<MethodController, MethodState>(MethodController.new);
