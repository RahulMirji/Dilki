import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GenderState {
  const GenderState({this.selected, this.locked = false, this.busy = false, this.failed = false, this.failure});

  /// The picked card. When [locked], the gender saved on the account (null until it loaded).
  final Gender? selected;

  /// The gender is already saved: 04 was opened again (Back from 05, or a resumed
  /// onboarding). The other card is disabled and Continue goes on without saving.
  final bool locked;

  /// A request is running: saving, loading the saved gender, or reading the session.
  final bool busy;

  /// The last request failed (the error banner).
  final bool failed;
  final AppFailure? failure;

  bool get canContinue => !busy && (locked || selected != null);
}

/// 04 Gender. A new account (`onboarding_step` GENDER) picks a card, confirms and saves it;
/// on any other step the gender is already saved, so it is loaded from `GET /users/me` and
/// shown locked.
class GenderController extends Notifier<GenderState> {
  @override
  GenderState build() {
    if (ref.read(sessionProvider)?.onboardingStep == OnboardingStep.gender) return const GenderState();
    // After build: the load sets the state.
    unawaited(Future.microtask(_loadSaved));
    return const GenderState(locked: true, busy: true);
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await ref.read(genderApiProvider).savedGender();
      if (!ref.mounted) return;
      state = saved == null ? const GenderState() : GenderState(selected: saved, locked: true);
    } on CancelledFailure {
      if (ref.mounted) state = GenderState(selected: state.selected, locked: state.locked);
    } on AppFailure catch (failure) {
      if (ref.mounted) state = GenderState(locked: true, failed: true, failure: failure);
    }
  }

  void select(Gender gender) {
    if (state.locked || state.busy) return;
    state = GenderState(selected: gender);
  }

  /// Saves the picked gender (after the confirm dialog). Returns the next session, or null
  /// when the request failed (the error state).
  Future<SessionInfo?> save() async {
    final gender = state.selected;
    if (gender == null || state.locked || state.busy) return null;
    state = GenderState(selected: gender, busy: true);
    try {
      final session = await ref.read(genderApiProvider).save(gender);
      if (ref.mounted) state = GenderState(selected: gender, locked: true);
      return session;
    } on ApiFailure catch (failure) {
      if (!ref.mounted) return null;
      if (failure.code == 'USER_GENDER_LOCKED') {
        // Another device may have confirmed first. Show the stored value before continuing.
        if (!ref.mounted) return null;
        state = const GenderState(locked: true, busy: true);
        await _loadSaved();
        if (ref.mounted && !state.locked) state = GenderState(locked: true, failed: true, failure: failure);
      } else if (failure.code == 'LEGAL_ACCEPTANCE_REQUIRED') {
        // Refresh the session so the existing router opens the required legal gate.
        try {
          final session = await ref.read(authRepositoryProvider).getSession();
          if (ref.mounted) state = GenderState(selected: gender);
          return session;
        } on CancelledFailure {
      if (ref.mounted) state = GenderState(selected: state.selected, locked: state.locked);
    } on AppFailure catch (failure) {
          if (ref.mounted) state = GenderState(selected: gender, failed: true, failure: failure);
        }
      } else {
        if (ref.mounted) state = GenderState(selected: gender, failed: true, failure: failure);
      }
      return null;
    } on CancelledFailure {
      if (ref.mounted) state = GenderState(selected: state.selected, locked: state.locked);
      return null;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = GenderState(selected: gender, failed: true, failure: failure);
      return null;
    }
  }

  /// Continue in the locked state: goes on where the server's session says, without saving
  /// again. Returns null when the request failed.
  Future<SessionInfo?> resume() async {
    if (!state.locked || state.busy) return null;
    final saved = state.selected;
    state = GenderState(selected: saved, locked: true, busy: true);
    try {
      final session = await ref.read(authRepositoryProvider).getSession();
      if (ref.mounted) state = GenderState(selected: saved, locked: true);
      return session;
    } on CancelledFailure {
      if (ref.mounted) state = GenderState(selected: state.selected, locked: state.locked);
      return null;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = GenderState(selected: saved, locked: true, failed: true, failure: failure);
      return null;
    }
  }
}

final genderControllerProvider = NotifierProvider.autoDispose<GenderController, GenderState>(GenderController.new);
