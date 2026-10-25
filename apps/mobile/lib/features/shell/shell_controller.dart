import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';

/// The account summary behind the bottom bar badge and the drawer header.
sealed class ShellState {
  const ShellState();
}

class ShellLoading extends ShellState {
  const ShellLoading();
}

class ShellLoaded extends ShellState {
  const ShellLoaded(this.summary);
  final ShellSummary summary;
}

class ShellFailed extends ShellState {
  const ShellFailed();
}

/// Loads `GET /shell/summary` once per shell; [refresh] loads it again (drawer opened, retry).
class ShellController extends Notifier<ShellState> {
  var _loading = false;

  @override
  ShellState build() {
    // After build: the load sets the state.
    unawaited(Future.microtask(refresh));
    return const ShellLoading();
  }

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    // A reload keeps what is shown; only a failed state goes back to loading.
    if (state is ShellFailed) state = const ShellLoading();
    try {
      final summary = await ref.read(shellRepositoryProvider).summary();
      if (ref.mounted) state = ShellLoaded(summary);
    } on AppFailure {
      if (ref.mounted && state is! ShellLoaded) state = const ShellFailed();
    } finally {
      _loading = false;
    }
  }
}

final shellControllerProvider = NotifierProvider<ShellController, ShellState>(ShellController.new);

/// The app version shown in the drawer footer ("Frndu v1.0.0"). Overridden in `main()` with
/// the platform version; the footer is hidden while it is null.
final appVersionProvider = Provider<String?>((ref) => null);
