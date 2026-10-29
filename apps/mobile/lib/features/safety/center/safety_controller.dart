import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/safety/data/safety_repository.dart';

/// The helplines part of 59; the tips and protections are app copy and always shown.
sealed class SafetyState {
  const SafetyState();
}

class SafetyLoading extends SafetyState {
  const SafetyLoading();
}

class SafetyFailed extends SafetyState {
  const SafetyFailed({required this.offline});

  /// The request did not reach the server (no connection or a timeout).
  final bool offline;
}

class SafetyLoaded extends SafetyState {
  const SafetyLoaded(this.resources);

  final SafetyResources resources;
}

/// 59 Safety Center: `GET /safety` for the emergency resources of the account country.
class SafetyController extends Notifier<SafetyState> {
  int _generation = 0;

  @override
  SafetyState build() {
    unawaited(Future.microtask(load));
    return const SafetyLoading();
  }

  Future<void> load() async {
    final generation = ++_generation;
    state = const SafetyLoading();
    SafetyState next;
    try {
      next = SafetyLoaded(await ref.read(safetyRepositoryProvider).resources());
    } on NetworkFailure {
      next = const SafetyFailed(offline: true);
    } on AppFailure {
      next = const SafetyFailed(offline: false);
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }
}

final safetyControllerProvider = NotifierProvider.autoDispose<SafetyController, SafetyState>(SafetyController.new);
