import 'package:dilki_mobile/core/network/app_failure.dart';

import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/onboarding/role/data/role_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RoleState {
  const RoleState({this.selected, this.saving = false, this.failed = false});

  final IntendedRole? selected;
  final bool saving;

  /// The last save failed (the error banner).
  final bool failed;

  bool get canContinue => selected != null && !saving;
}

/// 05 Role Select (women only): pick a card, then Continue saves it.
class RoleController extends Notifier<RoleState> {
  @override
  RoleState build() => const RoleState();

  void select(IntendedRole role) {
    if (state.saving) return;
    state = RoleState(selected: role);
  }

  /// Saves the picked role. Returns the next session, or null when the request failed.
  Future<SessionInfo?> save() async {
    final role = state.selected;
    if (role == null || state.saving) return null;
    state = RoleState(selected: role, saving: true);
    try {
      final session = await ref.read(roleApiProvider).save(role);
      if (ref.mounted) state = RoleState(selected: role);
      return session;
    } on ApiFailure catch (failure) {
      if (!ref.mounted) return null;
      if (failure.code == 'LEGAL_ACCEPTANCE_REQUIRED') {
        try {
          final session = await ref.read(authRepositoryProvider).getSession();
          if (ref.mounted) state = RoleState(selected: role);
          return session;
        } on AppFailure {
          if (ref.mounted) state = RoleState(selected: role, failed: true);
        }
      } else {
        state = RoleState(selected: role, failed: true);
      }
      return null;
    } on AppFailure {
      if (ref.mounted) state = RoleState(selected: role, failed: true);
      return null;
    }
  }
}

final roleControllerProvider = NotifierProvider.autoDispose<RoleController, RoleState>(RoleController.new);
