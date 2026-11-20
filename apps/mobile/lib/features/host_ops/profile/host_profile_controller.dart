import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/host_ops/profile/data/host_media_uploads.dart';
import 'package:dilki_mobile/features/host_ops/profile/data/host_profile_repository.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 26 shows. Exclusive cases, drawn by the view.
sealed class HostProfileState {
  const HostProfileState();
}

class HostProfileLoading extends HostProfileState {
  const HostProfileLoading();
}

class HostProfileFailed extends HostProfileState {
  const HostProfileFailed();
}

/// The profile as the server has it, plus what the host has changed on this screen.
class HostProfileLoaded extends HostProfileState {
  const HostProfileLoaded({
    required this.saved,
    required this.greeting,
    this.saving = false,
    this.saveFailed = false,
    this.toast = false,
  });

  /// The profile the server last answered with. Dirty tracking compares against it.
  final HostProfile saved;

  /// The greeting as typed. Never longer than [HostProfileRepository.greetingMax].
  final String greeting;

  final bool saving;

  /// The last save did not reach the server. The edits stay on screen for a retry.
  final bool saveFailed;

  /// The "Saved" toast is on screen.
  final bool toast;

  bool get atLimit => greeting.characters.length >= HostProfileRepository.greetingMax;

  /// No greeting on the server and an empty box are the same thing.
  bool get greetingDirty => greeting != greetingOf(saved);

  /// A missing greeting is shown as an empty box; the field stays null in the model.
  static String greetingOf(HostProfile profile) => switch (profile.greeting) {
    null => '',
    final text => text,
  };

  bool get dirty => greetingDirty;

  HostProfileLoaded copyWith({HostProfile? saved, String? greeting, bool? saving, bool? saveFailed, bool? toast}) =>
      HostProfileLoaded(
        saved: saved ?? this.saved,
        greeting: greeting ?? this.greeting,
        saving: saving ?? this.saving,
        saveFailed: saveFailed ?? this.saveFailed,
        toast: toast ?? this.toast,
      );
}

/// 26 Host Profile: the greeting, and the save that sends it.
class HostProfileController extends Notifier<HostProfileState> {
  @override
  HostProfileState build() {
    // The language names come in the app language: reload them on a switch.
    ref.listen(localeControllerProvider, (_, _) => unawaited(_reloadLanguages()));
    unawaited(Future.microtask(load));
    return const HostProfileLoading();
  }

  /// Takes the server's profile again but keeps a greeting the host is still editing.
  Future<void> _reloadLanguages() async {
    if (state is! HostProfileLoaded) return load();
    try {
      final profile = await _repo.load();
      final s = state;
      if (!ref.mounted || s is! HostProfileLoaded) return;
      state = s.dirty || s.saving ? s.copyWith(saved: profile.withGreeting(s.saved.greeting)) : _loaded(profile);
    } on AppFailure {
      // The names stay as they were; the next visit loads them again.
    }
  }

  HostProfileRepository get _repo => ref.read(hostProfileRepositoryProvider);

  /// First load, and Try again: shows Loading unless the content is there.
  Future<void> load() async {
    if (state is! HostProfileLoaded) state = const HostProfileLoading();
    try {
      final profile = await _repo.load();
      if (!ref.mounted) return;
      state = _loaded(profile);
    } on AppFailure {
      if (ref.mounted && state is! HostProfileLoaded) state = const HostProfileFailed();
    }
  }

  /// A fresh copy of the server state, with the greeting box set to the saved greeting.
  static HostProfileLoaded _loaded(HostProfile profile) =>
      HostProfileLoaded(saved: profile, greeting: HostProfileLoaded.greetingOf(profile));

  void editGreeting(String value) {
    final s = state;
    if (s is! HostProfileLoaded || s.saving) return;
    // Count and cut by what the host sees as characters: an emoji is several UTF-16 code units, and
    // cutting between them would leave half of it.
    final capped = value.characters.length > HostProfileRepository.greetingMax
        ? value.characters.take(HostProfileRepository.greetingMax).toString()
        : value;
    state = s.copyWith(greeting: capped, saveFailed: false, toast: false);
  }

  /// Throws away the edits and goes back to the saved values.
  void discard() {
    final s = state;
    if (s is! HostProfileLoaded) return;
    state = _loaded(s.saved).copyWith(saved: s.saved);
  }

  void clearToast() {
    final s = state;
    if (s is HostProfileLoaded && s.toast) state = s.copyWith(toast: false);
  }

  /// Sends the greeting. Answers true when the server has it.
  Future<bool> save() async {
    final s = state;
    if (s is! HostProfileLoaded || s.saving || !s.dirty) return false;
    state = s.copyWith(saving: true, saveFailed: false, toast: false);
    HostProfile? next;
    try {
      next = await _repo.update(HostProfileChange(greeting: s.greeting));
    } on AppFailure {
      next = null;
    } finally {
      if (ref.mounted) {
        final now = state;
        if (now is HostProfileLoaded) {
          state = next != null ? _loaded(next).copyWith(toast: true) : now.copyWith(saving: false, saveFailed: true);
        }
      }
    }
    return next != null;
  }

  /// Uploads a new cover photo. Returns true when the server took it.
  Future<bool> uploadCover() async {
    final s = state;
    if (s is! HostProfileLoaded || s.saving) return false;
    try {
      await ref.read(hostMediaUploadsProvider).pickCover(onProgress: (_) {});
      if (!ref.mounted) return false;
      await load();
      return true;
    } on AppFailure {
      return false;
    }
  }
}

final hostProfileControllerProvider = NotifierProvider.autoDispose<HostProfileController, HostProfileState>(
  HostProfileController.new,
);
