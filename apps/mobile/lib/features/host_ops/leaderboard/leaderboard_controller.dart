import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';

/// What 69 shows. Exclusive cases, drawn by `LeaderboardView`.
sealed class LeaderboardState {
  const LeaderboardState();
}

class LeaderboardLoading extends LeaderboardState {
  const LeaderboardLoading();
}

class LeaderboardFailed extends LeaderboardState {
  const LeaderboardFailed(this.failure);

  final AppFailure failure;
}

class LeaderboardLoaded extends LeaderboardState {
  const LeaderboardLoaded(this.board);

  final Leaderboard board;
}

/// 69 Host Leaderboard: today's board from `GET /host/leaderboard`.
class LeaderboardController extends Notifier<LeaderboardState> {
  /// The running load; a second call while it runs waits for it instead of reading twice.
  Future<void>? _loading;

  @override
  LeaderboardState build() {
    unawaited(Future.microtask(load));
    return const LeaderboardLoading();
  }

  /// Shows the skeleton unless a board is already there.
  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  /// Pull to refresh: reads the board again and keeps it on a failure.
  Future<void> refresh() => load();

  Future<void> _load() async {
    if (state is! LeaderboardLoaded) state = const LeaderboardLoading();
    try {
      final board = await ref.read(leaderboardRepositoryProvider).today();
      if (ref.mounted) state = LeaderboardLoaded(board);
    } on Object catch (e) {
      if (!ref.mounted) return;
      if (state is! LeaderboardLoaded) state = LeaderboardFailed(AppFailure.from(e));
    }
  }
}

final leaderboardControllerProvider = NotifierProvider.autoDispose<LeaderboardController, LeaderboardState>(
  LeaderboardController.new,
);
