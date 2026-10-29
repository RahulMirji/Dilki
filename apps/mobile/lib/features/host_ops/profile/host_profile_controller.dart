import 'dart:async';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/host_ops/profile/data/host_media_uploads.dart';
import 'package:frndu_mobile/features/host_ops/profile/data/host_profile_repository.dart';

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
    required this.voiceRate,
    required this.videoRate,
    this.saving = false,
    this.saveFailed = false,
    this.toast = false,
    this.rateLockedError = false,
  });

  /// The profile the server last answered with. Dirty tracking compares against it.
  final HostProfile saved;

  /// The greeting as typed. Never longer than [HostProfileRepository.greetingMax].
  final String greeting;

  /// The rates as the host set them, in diamonds per minute, within the server's min and max.
  final int voiceRate;
  final int videoRate;

  final bool saving;

  /// The last save did not reach the server. The edits stay on screen for a retry.
  final bool saveFailed;

  /// The "Saved" toast is on screen.
  final bool toast;

  /// The server refused a rate change with RATE_LOCKED.
  final bool rateLockedError;

  bool get atLimit => greeting.characters.length >= HostProfileRepository.greetingMax;

  /// No greeting on the server and an empty box are the same thing.
  bool get greetingDirty => greeting != greetingOf(saved);

  /// A missing greeting is shown as an empty box; the field stays null in the model.
  static String greetingOf(HostProfile profile) => switch (profile.greeting) {
    null => '',
    final text => text,
  };

  bool get voiceDirty => voiceRate != saved.rates.voice.perMinute;

  bool get videoDirty => videoRate != saved.rates.video.perMinute;

  bool get dirty => greetingDirty || voiceDirty || videoDirty;

  /// Rates are locked until this time, or null when the host can change them now.
  DateTime? get lockedUntil => saved.rates.lockedUntil;

  HostProfileLoaded copyWith({
    HostProfile? saved,
    String? greeting,
    int? voiceRate,
    int? videoRate,
    bool? saving,
    bool? saveFailed,
    bool? toast,
    bool? rateLockedError,
  }) => HostProfileLoaded(
    saved: saved ?? this.saved,
    greeting: greeting ?? this.greeting,
    voiceRate: voiceRate ?? this.voiceRate,
    videoRate: videoRate ?? this.videoRate,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    toast: toast ?? this.toast,
    rateLockedError: rateLockedError ?? this.rateLockedError,
  );
}

/// 26 Host Profile & Rates: greeting, rates, and the save that sends the changes.
class HostProfileController extends Notifier<HostProfileState> {
  @override
  HostProfileState build() {
    unawaited(Future.microtask(load));
    return const HostProfileLoading();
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

  /// Keeps what the host typed and changed; a fresh copy of the server state replaces the saved one.
  static HostProfileLoaded _loaded(HostProfile profile) => HostProfileLoaded(
    saved: profile,
    greeting: HostProfileLoaded.greetingOf(profile),
    voiceRate: profile.rates.voice.perMinute,
    videoRate: profile.rates.video.perMinute,
  );

  void editGreeting(String value) {
    final s = state;
    if (s is! HostProfileLoaded || s.saving) return;
    // Count and cut by what the host sees as characters: an emoji is several UTF-16 code units, and
    // cutting between them would leave half of it.
    final capped = value.characters.length > HostProfileRepository.greetingMax
        ? value.characters.take(HostProfileRepository.greetingMax).toString()
        : value;
    state = s.copyWith(greeting: capped, saveFailed: false, toast: false, rateLockedError: false);
  }

  /// Moves the rate of one call type. The value is clamped to the min and max the server gave.
  void setRate({required bool video, required int perMinute}) {
    final s = state;
    if (s is! HostProfileLoaded || s.saving) return;
    final range = video ? s.saved.rates.video : s.saved.rates.voice;
    final clamped = perMinute < range.min ? range.min : (perMinute > range.max ? range.max : perMinute);
    state = video
        ? s.copyWith(videoRate: clamped, saveFailed: false, toast: false, rateLockedError: false)
        : s.copyWith(voiceRate: clamped, saveFailed: false, toast: false, rateLockedError: false);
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

  /// Sends the changed fields. Answers true when the server has them.
  Future<bool> save() async {
    final s = state;
    if (s is! HostProfileLoaded || s.saving || !s.dirty) return false;
    final change = HostProfileChange(
      greeting: s.greetingDirty ? s.greeting : null,
      voiceRate: s.voiceDirty ? s.voiceRate : null,
      videoRate: s.videoDirty ? s.videoRate : null,
    );
    state = s.copyWith(saving: true, saveFailed: false, toast: false, rateLockedError: false);
    HostProfile? next;
    var locked = false;
    try {
      next = await _repo.update(change);
    } on ApiFailure catch (e) {
      locked = e.code == 'RATE_LOCKED';
    } on AppFailure {
      next = null;
    } finally {
      if (ref.mounted) {
        final now = state;
        if (now is HostProfileLoaded) {
          if (next != null) {
            state = _loaded(next).copyWith(toast: true);
          } else {
            state = now.copyWith(saving: false, saveFailed: !locked, rateLockedError: locked);
          }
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
