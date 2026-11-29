import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the account card of 40 shows. Exclusive cases, drawn by the view.
sealed class SettingsProfileState {
  const SettingsProfileState();
}

class SettingsProfileLoading extends SettingsProfileState {
  const SettingsProfileLoading();
}

class SettingsProfileFailed extends SettingsProfileState {
  const SettingsProfileFailed(this.failure);

  final AppFailure failure;
}

class SettingsProfileLoaded extends SettingsProfileState {
  const SettingsProfileLoaded(this.profile);

  final MyProfile profile;
}

/// 40 Profile & Settings: the signed-in account (`GET /users/me`).
class SettingsProfileController extends Notifier<SettingsProfileState> {
  /// Counts loads, so an older answer never replaces a newer one.
  int _run = 0;

  @override
  SettingsProfileState build() {
    unawaited(Future.microtask(load));
    return const SettingsProfileLoading();
  }

  /// A saved response takes precedence over an older account read still in flight.
  void acceptSaved(MyProfile profile) {
    _run++;
    state = SettingsProfileLoaded(profile);
  }

  /// First load, Try again, and the refresh after 40.1. Keeps the card while it reloads.
  Future<void> load() async {
    final run = ++_run;
    if (state is! SettingsProfileLoaded) state = const SettingsProfileLoading();
    try {
      final profile = await ref.read(myProfileRepositoryProvider).load();
      if (!ref.mounted || run != _run) return;
      state = SettingsProfileLoaded(profile);
    } on AppFailure catch (f) {
      if (!ref.mounted || run != _run) return;
      if (state is! SettingsProfileLoaded) state = SettingsProfileFailed(f);
    }
  }
}

final settingsProfileControllerProvider = NotifierProvider.autoDispose<SettingsProfileController, SettingsProfileState>(
  SettingsProfileController.new,
);
