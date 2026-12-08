import 'dart:async';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  const LeaderboardLoaded(this.board, {this.failure, this.changingVisibility = false});
  final Leaderboard board;
  final AppFailure? failure;
  final bool changingVisibility;
}

/// One account and selected calendar period per board; stale requests cannot overwrite either.
class LeaderboardController extends Notifier<LeaderboardState> {
  Future<void>? _loading;
  int _generation = 0;
  LeaderboardPeriod period = LeaderboardPeriod.daily;
  @override
  LeaderboardState build() {
    ref.watch(chatAccountProvider);
    _generation++;
    _loading = null;
    period = LeaderboardPeriod.daily;
    final refresh = Timer.periodic(const Duration(minutes: 5), (_) {
      if (ref.mounted) unawaited(load());
    });
    ref.onDispose(() {
      _generation++;
      refresh.cancel();
    });
    unawaited(Future.microtask(load));
    return const LeaderboardLoading();
  }

  Future<void> select(LeaderboardPeriod value) {
    if (state case LeaderboardLoaded(changingVisibility: true)) return Future.value();
    if (value == period) return load();
    period = value;
    _generation++;
    _loading = null;
    state = const LeaderboardLoading();
    return load();
  }

  Future<void> refresh() => load();
  Future<void> load() {
    if (_loading != null) return _loading!;
    if (state case LeaderboardLoaded(changingVisibility: true)) return Future.value();
    final token = ++_generation;
    return _loading = _fetch(token).whenComplete(() {
      if (token == _generation) _loading = null;
    });
  }

  Future<void> _fetch(int token) async {
    if (state is! LeaderboardLoaded) state = const LeaderboardLoading();
    try {
      final board = await ref.read(leaderboardRepositoryProvider).load(period);
      if (ref.mounted && token == _generation) state = LeaderboardLoaded(board);
    } on Object catch (error) {
      if (!ref.mounted || token != _generation) return;
      final failure = AppFailure.from(error), old = state;
      state = old is LeaderboardLoaded ? LeaderboardLoaded(old.board, failure: failure) : LeaderboardFailed(failure);
    }
  }

  Future<void> setVisibility(bool visible) async {
    final old = state;
    if (old is! LeaderboardLoaded || old.changingVisibility) return;
    final token = ++_generation;
    _loading = null;
    var confirmed = old.board;
    state = LeaderboardLoaded(confirmed, changingVisibility: true);
    try {
      final repository = ref.read(leaderboardRepositoryProvider);
      await repository.setVisibility(visible);
      if (!ref.mounted || token != _generation) return;
      confirmed = old.board.withVisibility(visible);
      state = LeaderboardLoaded(confirmed, changingVisibility: true);
      final fresh = await repository.load(period);
      if (ref.mounted && token == _generation) state = LeaderboardLoaded(fresh);
    } on Object catch (error) {
      if (ref.mounted && token == _generation) state = LeaderboardLoaded(confirmed, failure: AppFailure.from(error));
    }
  }
}

final leaderboardControllerProvider = NotifierProvider.autoDispose<LeaderboardController, LeaderboardState>(
  LeaderboardController.new,
);
