import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/safety/data/blocks_repository.dart';

sealed class BlockedState {
  const BlockedState();
}

class BlockedLoading extends BlockedState {
  const BlockedLoading();
}

class BlockedFailed extends BlockedState {
  const BlockedFailed({required this.offline});

  /// The request did not reach the server (no connection or a timeout).
  final bool offline;
}

class BlockedLoaded extends BlockedState {
  const BlockedLoaded({required this.items, this.busy = const {}});

  final List<BlockedUser> items;

  /// User ids with an unblock on its way.
  final Set<String> busy;
}

enum UnblockOutcome {
  done,
  failed,
  offline,

  /// Not loaded, or an unblock for this person is already on its way.
  ignored,
}

/// 41 Blocked Users: `GET /blocks`, and `DELETE /blocks/{id}` after the user confirmed.
/// A row leaves the list only once the server lifted the block.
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
    state = const BlockedLoading();
    BlockedState next;
    try {
      next = BlockedLoaded(items: await _repo.list());
    } on NetworkFailure {
      next = const BlockedFailed(offline: true);
    } on AppFailure {
      next = const BlockedFailed(offline: false);
    }
    if (!ref.mounted || generation != _generation) return;
    state = next;
  }

  Future<UnblockOutcome> unblock(BlockedUser user) async {
    final before = state;
    if (before is! BlockedLoaded || before.busy.contains(user.userId)) return UnblockOutcome.ignored;
    final generation = _generation;
    state = BlockedLoaded(items: before.items, busy: {...before.busy, user.userId});
    UnblockOutcome outcome;
    try {
      await _repo.unblock(user.userId);
      outcome = UnblockOutcome.done;
    } on NetworkFailure {
      outcome = UnblockOutcome.offline;
    } on ApiFailure catch (e) {
      // 404: the block is already gone (lifted on another device), which is what the user wanted.
      outcome = e.status == 404 ? UnblockOutcome.done : UnblockOutcome.failed;
    } on AppFailure {
      outcome = UnblockOutcome.failed;
    }
    if (!ref.mounted) return outcome;
    final now = state;
    if (generation != _generation || now is! BlockedLoaded) return outcome;
    state = BlockedLoaded(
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
