import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/account/restore/data/account_api.dart';
import 'package:frndu_mobile/features/account/restore/data/account_deletion.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';

class AccountRestoreState {
  const AccountRestoreState({
    this.deletion,
    this.loading = false,
    this.failed = false,
    this.restoring = false,
    this.limitReached = false,
  });

  /// The deletion details; null until loaded (or when loading failed).
  final AccountDeletion? deletion;
  final bool loading;

  /// The last request failed (network, server or contract): the Error banner.
  final bool failed;
  final bool restoring;

  /// No restores left (`can_restore` false, or the restore was refused for that reason).
  final bool limitReached;

  AccountRestoreState copyWith({bool? loading, bool? failed, bool? restoring, bool? limitReached}) =>
      AccountRestoreState(
        deletion: deletion,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        restoring: restoring ?? this.restoring,
        limitReached: limitReached ?? this.limitReached,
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
      state = AccountRestoreState(deletion: deletion, limitReached: !deletion.canRestore);
    } on AppFailure {
      if (ref.mounted) state = state.copyWith(loading: false, failed: true);
    }
  }

  bool canRestore({required bool online}) => online && !state.loading && !state.restoring && !state.limitReached;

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
      state = f is ApiFailure && f.code == AccountApi.restoreLimitCode
          ? state.copyWith(restoring: false, limitReached: true)
          : state.copyWith(restoring: false, failed: true);
    }
    return null;
  }
}

final accountRestoreControllerProvider = NotifierProvider.autoDispose<AccountRestoreController, AccountRestoreState>(
  AccountRestoreController.new,
);
