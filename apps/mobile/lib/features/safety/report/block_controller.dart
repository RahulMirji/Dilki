import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BlockPhase { loading, targetFailed, confirm, blocking, failed, offline, done }

class BlockState {
  const BlockState({required this.phase, this.target});

  final BlockPhase phase;

  /// Set once the person loaded.
  final ReportTarget? target;

  BlockState copyWith({BlockPhase? phase}) => BlockState(phase: phase ?? this.phase, target: target);
}

/// 16's Block: asks to confirm, then `POST /blocks` with no reason and no report. The person
/// comes from `GET /reports/target`, the same server lookup the report uses, so the screen
/// never trusts a name from the link.
class BlockController extends Notifier<BlockState> {
  BlockController(this.subject);

  final ReportSubject subject;

  @override
  BlockState build() {
    unawaited(Future.microtask(loadTarget));
    return const BlockState(phase: BlockPhase.loading);
  }

  Future<void> loadTarget() async {
    state = const BlockState(phase: BlockPhase.loading);
    BlockState next;
    try {
      next = BlockState(phase: BlockPhase.confirm, target: await ref.read(reportRepositoryProvider).target(subject));
    } on AppFailure {
      next = const BlockState(phase: BlockPhase.targetFailed);
    }
    if (ref.mounted) state = next;
  }

  /// Blocks once; taps while a block is on its way are ignored. Blocking is idempotent on the
  /// server, so a retry after a lost answer is safe.
  Future<void> block() async {
    final s = state;
    final target = s.target;
    if (target == null || !const {BlockPhase.confirm, BlockPhase.failed, BlockPhase.offline}.contains(s.phase)) return;
    state = s.copyWith(phase: BlockPhase.blocking);
    BlockPhase outcome;
    try {
      await ref.read(blocksRepositoryProvider).block(target.id);
      outcome = BlockPhase.done;
      if (ref.mounted) ref.read(blocksRevisionProvider.notifier).bump();
    } on NetworkFailure {
      outcome = BlockPhase.offline;
    } on AppFailure {
      outcome = BlockPhase.failed;
    }
    if (ref.mounted) state = state.copyWith(phase: outcome);
  }
}

final blockControllerProvider = NotifierProvider.autoDispose.family<BlockController, BlockState, ReportSubject>(
  BlockController.new,
);
