import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class TxBody {
  const TxBody();
}

class TxLoading extends TxBody {
  const TxLoading();
}

class TxFailed extends TxBody {
  const TxFailed();
}

class TxLoaded extends TxBody {
  const TxLoaded({required this.items, required this.nextCursor, this.loadingMore = false});

  final List<Transaction> items;

  /// Null on the last page.
  final String? nextCursor;
  final bool loadingMore;
}

class TxState {
  const TxState({required this.query, required this.body});

  final TxQuery query;
  final TxBody body;
}

/// 31 Transaction History: `GET /wallet/transactions` for a tab and a chip filter, paged by
/// cursor. An answer for an older query is dropped.
class TransactionsController extends Notifier<TxState> {
  TransactionsController(this.initialTab);

  final TxTab initialTab;

  int _generation = 0;

  TransactionsRepository get _repo => ref.read(transactionsRepositoryProvider);

  @override
  TxState build() {
    final query = TxQuery(tab: initialTab);
    unawaited(Future.microtask(() => _load(query)));
    return TxState(query: query, body: const TxLoading());
  }

  Future<void> _load(TxQuery query, {bool keepList = false}) async {
    final generation = ++_generation;
    if (!keepList) state = TxState(query: query, body: const TxLoading());
    TxBody next;
    try {
      final page = await _repo.list(query);
      next = TxLoaded(items: page.items, nextCursor: page.nextCursor);
    } on AppFailure {
      if (keepList && state.body is TxLoaded) return;
      next = const TxFailed();
    }
    if (!ref.mounted || generation != _generation) return;
    state = TxState(query: query, body: next);
  }

  Future<void> retry() => _load(state.query);

  /// Pull to refresh: keeps the list on a failure.
  Future<void> refresh() => _load(state.query, keepList: state.body is TxLoaded);

  Future<void> setTab(TxTab tab) => tab == state.query.tab ? Future.value() : _load(TxQuery(tab: tab));

  Future<void> setType(TxKind? type) {
    final q = state.query;
    return type == q.type ? Future.value() : _load(TxQuery(tab: q.tab, type: type));
  }

  Future<void> setStatus(TxStatus? status) {
    final q = state.query;
    return status == q.status ? Future.value() : _load(TxQuery(tab: q.tab, status: status));
  }

  /// Appends the next page; nothing on the last page or while one is on its way. A failed page
  /// leaves the list as it was, so scrolling to the end tries again.
  Future<void> loadMore() async {
    final body = state.body;
    if (body is! TxLoaded || body.loadingMore || body.nextCursor == null) return;
    final query = state.query;
    final generation = _generation;
    state = TxState(
      query: query,
      body: TxLoaded(items: body.items, nextCursor: body.nextCursor, loadingMore: true),
    );
    TxLoaded next;
    try {
      final page = await _repo.list(query, cursor: body.nextCursor);
      next = TxLoaded(items: [...body.items, ...page.items], nextCursor: page.nextCursor);
    } on AppFailure {
      next = body;
    }
    if (!ref.mounted || generation != _generation) return;
    state = TxState(query: query, body: next);
  }
}

final transactionsControllerProvider = NotifierProvider.autoDispose.family<TransactionsController, TxState, TxTab>(
  TransactionsController.new,
);
