import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class BlockedState {
  const BlockedState();
}

class BlockedLoading extends BlockedState {
  const BlockedLoading();
}

class BlockedFailed extends BlockedState {
  const BlockedFailed({required this.offline, this.failure});

  final AppFailure? failure;

  /// The request failed while disconnected (timeouts remain separate).
  final bool offline;
}

class BlockedLoaded extends BlockedState {
  const BlockedLoaded({
    required this.items,
    this.busy = const {},
    this.nextCursor,
    this.loadingMore = false,
    this.failure,
  });

  final List<BlockedUser> items;

  /// User ids with an unblock on its way.
  final Set<String> busy;

  /// Null on the last page.
  final String? nextCursor;
  final bool loadingMore;
  final AppFailure? failure;

  BlockedLoaded copyWith({
    List<BlockedUser>? items,
    Set<String>? busy,
    bool? loadingMore,
    AppFailure? Function()? failure,
  }) => BlockedLoaded(
    items: items ?? this.items,
    busy: busy ?? this.busy,
    nextCursor: nextCursor,
    loadingMore: loadingMore ?? this.loadingMore,
    failure: failure == null ? this.failure : failure(),
  );
}

enum UnblockOutcome {
  done,
  failed,
  offline,

  /// Not loaded, or an unblock for this person is already on its way.
  ignored,
}

/// 41 Blocked Users: `GET /blocks` a page at a time, and `DELETE /blocks/{id}` after the user
/// confirmed. A row leaves the list only once the server lifted the block.
class BlockedController extends Notifier<BlockedState> {
  int _generation = 0;

  BlocksRepository get _repo => ref.read(blocksRepositoryProvider);

  @override
  BlockedState build() {
    unawaited(Future.microtask(load));
    return const BlockedLoading();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final previous = state is BlockedLoaded ? state as BlockedLoaded : null;
    if (previous == null) state = const BlockedLoading();
    BlockedState next;
    try {
      final page = await _repo.list();
      next = BlockedLoaded(items: page.items, nextCursor: page.nextCursor);
    } on AppFailure catch (failure) {
      next =
          previous?.copyWith(failure: () => failure is CancelledFailure ? previous.failure : failure) ??
          BlockedFailed(offline: failure is NetworkFailure && !failure.timedOut, failure: failure);
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }

  /// The next page, near the end of the list; a failed page leaves the list as it was, so
  /// scrolling there again tries again.
  Future<void> loadMore() async {
    final s = state;
    if (s is! BlockedLoaded || s.loadingMore || s.nextCursor == null) return;
    final generation = _generation;
    state = s.copyWith(loadingMore: true);
    BlockedPage? page;
    try {
      page = await _repo.list(cursor: s.nextCursor);
    } on AppFailure {
      page = null;
    }
    if (!ref.mounted || generation != _generation) return;
    final now = state;
    if (now is! BlockedLoaded) return;
    if (page == null) {
      state = now.copyWith(loadingMore: false);
      return;
    }
    final seen = {for (final u in now.items) u.userId};
    state = BlockedLoaded(
      items: [...now.items, ...page.items.where((u) => !seen.contains(u.userId))],
      busy: now.busy,
      nextCursor: page.nextCursor,
    );
  }

  Future<UnblockOutcome> unblock(BlockedUser user) async {
    final before = state;
    if (before is! BlockedLoaded || before.busy.contains(user.userId)) return UnblockOutcome.ignored;
    final generation = _generation;
    state = before.copyWith(busy: {...before.busy, user.userId});
    UnblockOutcome outcome;
    try {
      await _repo.unblock(user.userId);
      outcome = UnblockOutcome.done;
    } on NetworkFailure catch (failure) {
      outcome = failure.timedOut ? UnblockOutcome.failed : UnblockOutcome.offline;
    } on ApiFailure catch (e) {
      // 404: the block is already gone (lifted on another device), which is what the user wanted.
      outcome = e.status == 404 ? UnblockOutcome.done : UnblockOutcome.failed;
    } on AppFailure {
      outcome = UnblockOutcome.failed;
    }
    if (!ref.mounted) return outcome;
    final now = state;
    if (outcome == UnblockOutcome.done) ref.read(blocksRevisionProvider.notifier).bump();
    if (generation != _generation || now is! BlockedLoaded) return outcome;
    state = now.copyWith(
      items: outcome == UnblockOutcome.done
          ? [
              for (final u in now.items)
                if (u.userId != user.userId) u,
            ]
          : now.items,
      busy: {...now.busy}..remove(user.userId),
    );
    return outcome;
  }
}

final blockedControllerProvider = NotifierProvider.autoDispose<BlockedController, BlockedState>(BlockedController.new);
