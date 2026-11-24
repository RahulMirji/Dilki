import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class WdHistoryState {
  const WdHistoryState();
}

class WdHistoryLoading extends WdHistoryState {
  const WdHistoryLoading();
}

class WdHistoryFailed extends WdHistoryState {
  const WdHistoryFailed(this.failure);

  final AppFailure failure;
}

class WdHistoryLoaded extends WdHistoryState {
  const WdHistoryLoaded({required this.items, required this.nextCursor, this.loadingMore = false});

  final List<Withdrawal> items;

  /// Null on the last page.
  final String? nextCursor;
  final bool loadingMore;
}

/// 35 Withdrawal History: `GET /host/withdrawals`, paged by cursor. An answer to an older load is
/// dropped, so a refresh never mixes with a page that was on its way.
class WithdrawalHistoryController extends Notifier<WdHistoryState> {
  int _generation = 0;

  WithdrawalHistoryRepository get _repo => ref.read(withdrawalHistoryRepositoryProvider);

  @override
  WdHistoryState build() {
    unawaited(Future.microtask(_load));
    return const WdHistoryLoading();
  }

  Future<void> _load({bool keepList = false}) async {
    final generation = ++_generation;
    if (!keepList) state = const WdHistoryLoading();
    WdHistoryState next;
    try {
      final page = await _repo.list();
      next = WdHistoryLoaded(items: page.items, nextCursor: page.nextCursor);
    } on AppFailure catch (f) {
      if (!ref.mounted || generation != _generation) return;
      final s = state;
      if (keepList && s is WdHistoryLoaded) {
        // A page that was loading was dropped by this refresh: its spinner goes too.
        if (s.loadingMore) state = WdHistoryLoaded(items: s.items, nextCursor: s.nextCursor);
        return;
      }
      next = WdHistoryFailed(f);
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }

  Future<void> retry() => _load();

  Future<void>? _refreshing;

  /// Pull to refresh: a failure keeps the list on screen. One at a time.
  Future<void> refresh() =>
      _refreshing ??= _load(keepList: state is WdHistoryLoaded).whenComplete(() => _refreshing = null);

  /// Appends the next page; nothing on the last page or while one is on its way. A failed page
  /// leaves the list as it was, so scrolling to the end tries again.
  Future<void> loadMore() async {
    final s = state;
    if (s is! WdHistoryLoaded || s.loadingMore || s.nextCursor == null) return;
    final generation = _generation;
    state = WdHistoryLoaded(items: s.items, nextCursor: s.nextCursor, loadingMore: true);
    WdHistoryLoaded next;
    try {
      final page = await _repo.list(cursor: s.nextCursor);
      next = WdHistoryLoaded(items: [...s.items, ...page.items], nextCursor: page.nextCursor);
    } on AppFailure {
      next = s;
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }
}

final withdrawalHistoryControllerProvider = NotifierProvider.autoDispose<WithdrawalHistoryController, WdHistoryState>(
  WithdrawalHistoryController.new,
);
