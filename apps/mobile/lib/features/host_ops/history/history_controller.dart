import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the list of 25 shows. Exclusive cases, drawn by `HistoryView`.
sealed class HistoryBody {
  const HistoryBody();
}

class HistoryLoading extends HistoryBody {
  const HistoryLoading();
}

class HistoryFailed extends HistoryBody {
  const HistoryFailed([this.failure]);

  final AppFailure? failure;
}

class HistoryLoaded extends HistoryBody {
  const HistoryLoaded({
    required this.items,
    required this.nextCursor,
    this.cached = false,
    this.loadingMore = false,
    this.pageFailed = false,
  });

  final List<HostCall> items;

  /// Null on the last page.
  final String? nextCursor;

  /// The list is the saved copy of the last response (the device is offline).
  final bool cached;
  final bool loadingMore;

  /// The next page did not load; a Try again row replaces the spinner.
  final bool pageFailed;

  HistoryLoaded copyWith({List<HostCall>? items, String? nextCursor, bool? loadingMore, bool? pageFailed}) =>
      HistoryLoaded(
        items: items ?? this.items,
        nextCursor: nextCursor,
        cached: cached,
        loadingMore: loadingMore ?? this.loadingMore,
        pageFailed: pageFailed ?? this.pageFailed,
      );
}

class HistoryState {
  const HistoryState({required this.filters, required this.body});

  /// The status filter and date range (never a cursor).
  final HostCallsQuery filters;
  final HistoryBody body;

  bool get filtered => filters.status != null || filters.from != null || filters.to != null;
}

/// 25 Host Call History: the calls of `GET /host/calls` for a status filter and a date range,
/// paged by cursor. Only real responses are saved for the offline view.
class HistoryController extends Notifier<HistoryState> {
  /// Bumped by every new first-page load; an answer of an older one is dropped.
  int _generation = 0;

  @override
  HistoryState build() {
    ref.listen(onlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true) unawaited(refresh());
    });
    ref.listen(callSessionTrackerProvider, (previous, next) {
      if (next != null && next.ended && (previous?.id != next.id || previous?.ended != true)) unawaited(refresh());
    });
    unawaited(Future.microtask(load));
    return const HistoryState(filters: HostCallsQuery(), body: HistoryLoading());
  }

  HostOpsRepository get _repo => ref.read(hostOpsRepositoryProvider);

  /// First page of the current filters. Shows Loading unless a list is already there.
  Future<void> load() async {
    final filters = state.filters;
    final generation = ++_generation;
    if (state.body is! HistoryLoaded) state = HistoryState(filters: filters, body: const HistoryLoading());
    await _fetchFirst(filters, generation, keepOnFailure: state.body is HistoryLoaded);
  }

  Future<void> _fetchFirst(HostCallsQuery filters, int generation, {required bool keepOnFailure}) async {
    HistoryBody next;
    try {
      final page = await _repo.calls(filters.firstPage());
      next = HistoryLoaded(items: page.items, nextCursor: page.nextCursor);
    } on NetworkFailure catch (failure) {
      if (keepOnFailure) return;
      final saved = await _repo.cachedCalls(filters);
      if (saved != null) {
        next = HistoryLoaded(items: saved.items, nextCursor: saved.nextCursor, cached: true);
      } else if (keepOnFailure) {
        return;
      } else {
        next = HistoryFailed(failure);
      }
    } on AppFailure catch (failure) {
      if (keepOnFailure) return;
      next = HistoryFailed(failure);
    }
    if (!ref.mounted || generation != _generation) return;
    state = HistoryState(filters: filters, body: next);
  }

  /// Pull to refresh: loads the first page again and keeps the list on a failure.
  Future<void> refresh() async {
    final generation = ++_generation;
    await _fetchFirst(state.filters, generation, keepOnFailure: state.body is HistoryLoaded);
  }

  Future<void> _applyFilters(HostCallsQuery filters) async {
    final generation = ++_generation;
    state = HistoryState(filters: filters, body: const HistoryLoading());
    await _fetchFirst(filters, generation, keepOnFailure: false);
  }

  Future<void> setStatus(HostCallStatus? status) {
    final f = state.filters;
    if (f.status == status) return Future.value();
    return _applyFilters(HostCallsQuery(status: status, from: f.from, to: f.to));
  }

  Future<void> setDates({DateTime? from, DateTime? to}) {
    final f = state.filters;
    return _applyFilters(HostCallsQuery(status: f.status, from: from, to: to));
  }

  /// "Reset filters": the All chip and no dates.
  Future<void> resetFilters() => _applyFilters(const HostCallsQuery());

  /// The next page, appended. Does nothing on the last page, on the saved copy, or while a page
  /// is on its way.
  Future<void> loadMore() async {
    final body = state.body;
    if (body is! HistoryLoaded || body.cached || body.loadingMore || body.nextCursor == null) return;
    final filters = state.filters;
    final generation = _generation;
    state = HistoryState(
      filters: filters,
      body: body.copyWith(nextCursor: body.nextCursor, loadingMore: true, pageFailed: false),
    );
    HistoryLoaded? next;
    try {
      final page = await _repo.calls(filters.after(body.nextCursor!));
      next = HistoryLoaded(
        items: [...body.items, ...page.items.where((item) => !body.items.any((old) => old.id == item.id))],
        nextCursor: page.nextCursor,
      );
    } on AppFailure {
      next = null;
    }
    if (!ref.mounted || generation != _generation) return;
    state = HistoryState(
      filters: filters,
      body: next ?? body.copyWith(nextCursor: body.nextCursor, loadingMore: false, pageFailed: true),
    );
  }
}

final historyControllerProvider = NotifierProvider.autoDispose<HistoryController, HistoryState>(HistoryController.new);
