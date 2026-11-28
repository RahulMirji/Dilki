import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_terms_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/tutorial_video.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 11A Host Tutorial & Terms.
sealed class TutorialState {
  const TutorialState();
}

final class TutorialLoading extends TutorialState {
  const TutorialLoading();
}

final class TutorialFailed extends TutorialState {
  const TutorialFailed();
}

final class TutorialReady extends TutorialState {
  const TutorialReady({
    required this.tutorial,
    required this.showVideo,
    this.reachedEnd = false,
    this.watched = 0,
    this.checked = false,
    this.highlight = false,
    this.saving = false,
    this.saveFailed = false,
  });

  final HostTutorial tutorial;

  /// The API supplied a video and a player is available: the video variant.
  final bool showVideo;

  /// Static variant: the guidelines were scrolled to the end.
  final bool reachedEnd;

  /// Video variant: furthest watched fraction, 0 to 1.
  final double watched;
  final bool checked;

  /// The short highlight of the checkbox right after it unlocks (11A Video-Unlocked).
  final bool highlight;
  final bool saving;
  final bool saveFailed;

  bool get unlocked => showVideo ? watched >= tutorial.video!.unlockAt : reachedEnd;
  bool get canAccept => unlocked && checked && !saving;

  TutorialReady copyWith({
    bool? reachedEnd,
    double? watched,
    bool? checked,
    bool? highlight,
    bool? saving,
    bool? saveFailed,
  }) => TutorialReady(
    tutorial: tutorial,
    showVideo: showVideo,
    reachedEnd: reachedEnd ?? this.reachedEnd,
    watched: watched ?? this.watched,
    checked: checked ?? this.checked,
    highlight: highlight ?? this.highlight,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

class HostTutorialController extends Notifier<TutorialState> {
  /// How long the checkbox stays highlighted after the video unlocks it.
  static const highlightFor = Duration(milliseconds: 1500);

  Timer? _highlight;
  StreamSubscription<double>? _video;

  @override
  TutorialState build() {
    ref.onDispose(() {
      _highlight?.cancel();
      unawaited(_video?.cancel());
    });
    unawaited(Future.microtask(load));
    return const TutorialLoading();
  }

  Future<void> load() async {
    state = const TutorialLoading();
    try {
      final tutorial = await ref.read(hostTermsRepositoryProvider).tutorial();
      if (!ref.mounted) return;
      final player = ref.read(tutorialVideoPlayerProvider);
      state = TutorialReady(tutorial: tutorial, showVideo: tutorial.video != null && player != null);
    } on AppFailure {
      if (ref.mounted) state = const TutorialFailed();
    }
  }

  /// Static variant: the end of the guidelines came into view.
  void reachedEnd() {
    final s = state;
    if (s is TutorialReady && !s.reachedEnd) state = s.copyWith(reachedEnd: true);
  }

  /// Video variant: progress from the player. Only forward progress counts.
  void watched(double fraction) {
    final s = state;
    if (s is! TutorialReady || !s.showVideo) return;
    final f = fraction.clamp(0.0, 1.0);
    if (f <= s.watched) return;
    final wasLocked = !s.unlocked;
    final next = s.copyWith(watched: f);
    if (wasLocked && next.unlocked) {
      state = next.copyWith(highlight: true);
      _highlight?.cancel();
      _highlight = Timer(highlightFor, () {
        if (state case final TutorialReady now when now.highlight) state = now.copyWith(highlight: false);
      });
    } else {
      state = next;
    }
  }

  /// Follows [progress] (the player's stream) until it ends or another one starts.
  void follow(Stream<double> progress) {
    unawaited(_video?.cancel());
    _video = progress.listen(watched, onError: (Object _) {});
  }

  void toggle(bool value) {
    final s = state;
    if (s is! TutorialReady || !s.unlocked || s.saving) return;
    state = s.copyWith(checked: value, highlight: false);
  }

  /// Records the acceptance. True when saved.
  Future<bool> accept() async {
    final s = state;
    if (s is! TutorialReady || !s.canAccept) return false;
    state = s.copyWith(saving: true, saveFailed: false);
    try {
      await ref.read(hostTermsRepositoryProvider).accept(s.tutorial.termsVersion);
      return true;
    } on ApiFailure catch (failure) {
      if (!ref.mounted) return false;
      if (failure.code == 'LEGAL_VERSION_MISMATCH') {
        await load();
      } else {
        state = s.copyWith(saveFailed: true);
      }
      return false;
    } on AppFailure {
      if (ref.mounted) state = s.copyWith(saveFailed: true);
      return false;
    } finally {
      if (ref.mounted) {
        if (state case final TutorialReady now when now.saving) state = now.copyWith(saving: false);
      }
    }
  }

  void sessionReloadFailed() {
    if (state case final TutorialReady current) state = current.copyWith(saving: false, saveFailed: true);
  }
}

final hostTutorialControllerProvider = NotifierProvider.autoDispose<HostTutorialController, TutorialState>(
  HostTutorialController.new,
);
