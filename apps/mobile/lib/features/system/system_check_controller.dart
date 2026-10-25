import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/features/startup/startup.dart';
import 'package:frndu_mobile/features/system/soft_update.dart';
import 'package:go_router/go_router.dart';

/// The frame state 64 shows, from its route `reason` (the names `startup.dart` uses).
enum SystemStateKind { noInternet, serverError, maintenance, forceUpdate, regionUnavailable }

SystemStateKind systemStateKindOf(String? reason) => switch (reason) {
  'No-Internet' => SystemStateKind.noInternet,
  'Maintenance' => SystemStateKind.maintenance,
  'Force-Update' => SystemStateKind.forceUpdate,
  'Region-Unavailable' => SystemStateKind.regionUnavailable,
  // 'Server-Error', and a reason this build does not know.
  _ => SystemStateKind.serverError,
};

class SystemCheckState {
  const SystemCheckState({this.checking = false});

  /// The launch checks are running again (the Retrying frame).
  final bool checking;
}

/// Runs the launch checks of 01 again for 64 (Retry, and the automatic retry of Maintenance).
class SystemCheckController extends Notifier<SystemCheckState> {
  @override
  SystemCheckState build() => const SystemCheckState();

  /// Loads the config again, then the saved session, and returns where the app belongs now.
  /// Null when a check is already running.
  Future<StartupDecision?> recheck() async {
    if (state.checking) return null;
    state = const SystemCheckState(checking: true);
    ref.invalidate(remoteConfigProvider);
    ref.invalidate(startupProvider);
    try {
      return await ref.read(startupProvider.future);
    } finally {
      if (ref.mounted) state = const SystemCheckState();
    }
  }
}

final systemCheckProvider = NotifierProvider.autoDispose<SystemCheckController, SystemCheckState>(
  SystemCheckController.new,
);

/// Opens where the launch checks point, as 01 Splash does (the welcome, or a screen by ID),
/// then offers the soft update when it is due.
void goToDecision(BuildContext context, StartupDecision decision) {
  switch (decision) {
    case ShowWelcome():
      context.go(AppRoutes.splash);
    case OpenScreen(:final screenId, :final reason, :final params):
      context.go(AppRoutes.screen(screenId, reason: reason, params: params));
  }
  unawaited(offerSoftUpdate(context, decision));
}
