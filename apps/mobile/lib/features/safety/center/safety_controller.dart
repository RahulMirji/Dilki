import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/safety/data/safety_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The helplines part of 59; the tips and protections are app copy and always shown.
sealed class SafetyState {
  const SafetyState();
}

class SafetyLoading extends SafetyState {
  const SafetyLoading();
}

class SafetyFailed extends SafetyState {
  const SafetyFailed({required this.offline, this.failure});

  final AppFailure? failure;

  /// The request failed while disconnected (timeouts remain separate).
  final bool offline;
}

class SafetyLoaded extends SafetyState {
  const SafetyLoaded(this.resources, {this.saved = false, this.failure});

  final AppFailure? failure;

  final SafetyResources resources;

  /// The last answer kept on this phone (offline, or the fresh one is still on its way).
  final bool saved;
}

/// 59 Safety Center: `GET /safety` for the emergency resources of the account country. The last
/// good answer shows at once and when the request fails, so the emergency number (and the
/// Emergency dialog's Call) does not wait for, or depend on, the network.
class SafetyController extends Notifier<SafetyState> {
  int _generation = 0;

  @override
  SafetyState build() {
    ref.watch(safetyRepositoryProvider);
    ++_generation;
    unawaited(Future.microtask(load));
    return const SafetyLoading();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final repo = ref.read(safetyRepositoryProvider);
    final previous = state is SafetyLoaded ? state as SafetyLoaded : null;
    if (previous == null) state = const SafetyLoading();
    unawaited(
      repo.saved().then((saved) {
        if (saved != null && ref.mounted && generation == _generation && state is SafetyLoading) {
          state = SafetyLoaded(saved, saved: true);
        }
      }),
    );
    SafetyState next;
    try {
      next = SafetyLoaded(await repo.resources());
    } on AppFailure catch (f) {
      final saved = await repo.saved();
      next =
          (previous != null
              ? SafetyLoaded(previous.resources, failure: f is CancelledFailure ? previous.failure : f)
              : null) ??
          (saved != null
              ? SafetyLoaded(saved, saved: true)
              : SafetyFailed(offline: f is NetworkFailure && !f.timedOut, failure: f));
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }
}

final safetyControllerProvider = NotifierProvider.autoDispose<SafetyController, SafetyState>(SafetyController.new);
