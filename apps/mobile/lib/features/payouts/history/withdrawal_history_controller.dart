import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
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
  int _epoch = 0;
  String? _account;
  final _details = <String, int>{};

  WithdrawalHistoryRepository get _repo => ref.read(withdrawalHistoryRepositoryProvider);
  bool _current(int epoch, int generation, String? account) =>
      ref.mounted &&
      epoch == _epoch &&
      generation == _generation &&
      account != null &&
      account.isNotEmpty &&
      ref.read(chatAccountProvider) == account;

  @override
  WdHistoryState build() {
    _account = ref.watch(chatAccountProvider);
    ref.watch(withdrawalHistoryRepositoryProvider);
    final epoch = ++_epoch;
    ++_generation;
    _refreshing = null;
    _details.clear();
    ref.onDispose(() {
      ++_epoch;
      ++_generation;
      _refreshing = null;
      _details.clear();
    });
    if (_account == null || _account!.isEmpty) return const WdHistoryFailed(CancelledFailure());
    unawaited(Future.microtask(() => _load(expectedEpoch: epoch)));
    return const WdHistoryLoading();
  }

  Future<void> _load({bool keepList = false, int? expectedEpoch}) async {
    if (!ref.mounted || (expectedEpoch != null && expectedEpoch != _epoch)) return;
    final epoch = _epoch, account = _account;
    final generation = ++_generation;
    if (!_current(epoch, generation, account)) return;
    final repository = _repo;
    if (!keepList) state = const WdHistoryLoading();
    WdHistoryState next;
    try {
      final page = await repository.list();
      next = WdHistoryLoaded(items: page.items, nextCursor: page.nextCursor);
    } on Object catch (error) {
      if (!_current(epoch, generation, account)) return;
      final s = state;
      if (keepList && s is WdHistoryLoaded) {
        // A page that was loading was dropped by this refresh: its spinner goes too.
        if (s.loadingMore) state = WdHistoryLoaded(items: s.items, nextCursor: s.nextCursor);
        return;
      }
      next = WdHistoryFailed(AppFailure.from(error));
    }
    if (!_current(epoch, generation, account)) return;
    state = next;
  }

  Future<void> retry() => _load();

  Future<void>? _refreshing;

  /// Pull to refresh: a failure keeps the list on screen. One at a time.
  Future<void> refresh() {
    final current = _refreshing;
    if (current != null) return current;
    final epoch = _epoch;
    late final Future<void> refreshing;
    refreshing = _load(keepList: state is WdHistoryLoaded).whenComplete(() {
      if (ref.mounted && epoch == _epoch && identical(_refreshing, refreshing)) _refreshing = null;
    });
    _refreshing = refreshing;
    return refreshing;
  }

  /// Appends the next page; nothing on the last page or while one is on its way. A failed page
  /// leaves the list as it was, so scrolling to the end tries again.
  Future<void> loadMore() async {
    final s = state;
    if (_refreshing != null || s is! WdHistoryLoaded || s.loadingMore || s.nextCursor == null) return;
    final epoch = _epoch, generation = _generation, account = _account;
    if (!_current(epoch, generation, account)) return;
    final repository = _repo;
    state = WdHistoryLoaded(items: s.items, nextCursor: s.nextCursor, loadingMore: true);
    try {
      final page = await repository.list(cursor: s.nextCursor);
      if (!_current(epoch, generation, account)) return;
      final current = state;
      if (current is! WdHistoryLoaded || current.nextCursor != s.nextCursor || !current.loadingMore) return;
      final known = current.items.map((item) => item.id).toSet();
      state = WdHistoryLoaded(
        items: [
          ...current.items,
          for (final item in page.items)
            if (known.add(item.id)) item,
        ],
        nextCursor: page.nextCursor,
      );
    } on Object {
      if (!_current(epoch, generation, account)) return;
      final current = state;
      if (current is WdHistoryLoaded && current.nextCursor == s.nextCursor && current.loadingMore) {
        state = WdHistoryLoaded(items: current.items, nextCursor: current.nextCursor);
      }
    }
  }

  /// Refreshes an owned row before opening its sheet, without replacing a newer account or list.
  Future<Withdrawal> detail(String id) async {
    final epoch = _epoch, generation = _generation, account = _account;
    if (!_current(epoch, generation, account)) throw const CancelledFailure();
    final repository = _repo;
    if (repository is! WithdrawalHistoryDetailsRepository) throw const ConfigurationFailure();
    final request = (_details[id] ?? 0) + 1;
    _details[id] = request;
    try {
      final withdrawal = await (repository as WithdrawalHistoryDetailsRepository).get(id);
      if (!_current(epoch, generation, account) || _details[id] != request) throw const CancelledFailure();
      if (withdrawal.id != id) throw const ContractFailure('Withdrawal detail belongs to another request');
      final current = state;
      if (current is WdHistoryLoaded) {
        state = WdHistoryLoaded(
          items: [for (final item in current.items) item.id == id ? withdrawal : item],
          nextCursor: current.nextCursor,
          loadingMore: current.loadingMore,
        );
      }
      return withdrawal;
    } on Object catch (error) {
      if (!_current(epoch, generation, account) || _details[id] != request) throw const CancelledFailure();
      throw AppFailure.from(error);
    }
  }
}

final withdrawalHistoryControllerProvider = NotifierProvider.autoDispose<WithdrawalHistoryController, WdHistoryState>(
  WithdrawalHistoryController.new,
);
