import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/account/restore/data/account_api.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountRestoreState {
  const AccountRestoreState({
    this.deletion,
    this.loading = false,
    this.failed = false,
    this.failure,
    this.restoring = false,
    this.limitReached = false,
    this.adminOnly = false,
  });

  /// The deletion details; null until loaded (or when loading failed).
  final AccountDeletion? deletion;
  final bool loading;

  /// The last request failed (network, server or contract): the Error banner.
  final bool failed;
  final AppFailure? failure;
  final bool restoring;

  /// The self-restore allowance is exhausted.
  final bool limitReached;
  final bool adminOnly;

  AccountRestoreState copyWith({
    bool? loading,
    bool? failed,
    bool? restoring,
    bool? limitReached,
    bool? adminOnly,
    AppFailure? failure,
  }) => AccountRestoreState(
    deletion: deletion,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
    failure: failed == false ? null : failure ?? this.failure,
    restoring: restoring ?? this.restoring,
    limitReached: limitReached ?? this.limitReached,
    adminOnly: adminOnly ?? this.adminOnly,
  );
}

/// 03A Account Restore: loads the deletion details and restores the account.
class AccountRestoreController extends Notifier<AccountRestoreState> {
  @override
  AccountRestoreState build() => const AccountRestoreState(loading: true);

  AccountApi get _api => ref.read(accountApiProvider);

  Future<void> load() async {
    state = state.copyWith(loading: true, failed: false);
    try {
      final deletion = await _api.getDeletion();
      if (!ref.mounted) return;
      state = AccountRestoreState(
        deletion: deletion,
        limitReached: !deletion.canRestore && !deletion.adminOnly,
        adminOnly: deletion.adminOnly,
      );
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(loading: false, failed: failure is! CancelledFailure, failure: failure);
    }
  }

  bool canRestore({required bool online}) =>
      online && !state.loading && !state.restoring && !state.limitReached && !state.adminOnly;

  /// Restores the account. Returns the next session on success, null otherwise.
  Future<SessionInfo?> restore({required bool online}) async {
    if (!canRestore(online: online)) return null;
    state = state.copyWith(restoring: true, failed: false);
    try {
      final session = await _api.restore();
      if (ref.mounted) state = state.copyWith(restoring: false);
      return session;
    } on AppFailure catch (f) {
      if (!ref.mounted) return null;
      state = f is ApiFailure && f.code == AccountApi.adminRestoreCode
          ? state.copyWith(restoring: false, adminOnly: true, limitReached: false)
          : f is ApiFailure && f.code == AccountApi.restoreLimitCode
          ? state.copyWith(restoring: false, limitReached: true)
          : state.copyWith(restoring: false, failed: f is! CancelledFailure, failure: f);
    }
    return null;
  }
}

final accountRestoreControllerProvider = NotifierProvider.autoDispose<AccountRestoreController, AccountRestoreState>(
  AccountRestoreController.new,
);
