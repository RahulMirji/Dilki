import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';

/// The banner above the content after a failed send.
enum EndedBannerKind { error, offline }

sealed class CallEndedState {
  const CallEndedState();
}

class CallEndedLoading extends CallEndedState {
  const CallEndedLoading();
}

class CallEndedFailed extends CallEndedState {
  const CallEndedFailed(this.failure);

  final AppFailure failure;
}

class CallEndedLoaded extends CallEndedState {
  const CallEndedLoaded({
    required this.summary,
    this.rating = 0,
    this.tags = const {},
    this.addFriend = false,
    this.addFavorite = false,
    this.submitting = false,
    this.banner,
    this.queued,
    this.done = false,
  });

  final CallSummary summary;
  final int rating;
  final Set<CallTag> tags;
  final bool addFriend;
  final bool addFavorite;
  final bool submitting;
  final EndedBannerKind? banner;

  /// A rating that could not be sent while offline; sent again once the device is back online.
  final CallRating? queued;

  /// The rating was sent (or queued): the screen leaves.
  final bool done;

  CallEndedLoaded copyWith({
    int? rating,
    Set<CallTag>? tags,
    bool? addFriend,
    bool? addFavorite,
    bool? submitting,
    EndedBannerKind? Function()? banner,
    CallRating? Function()? queued,
    bool? done,
  }) => CallEndedLoaded(
    summary: summary,
    rating: rating ?? this.rating,
    tags: tags ?? this.tags,
    addFriend: addFriend ?? this.addFriend,
    addFavorite: addFavorite ?? this.addFavorite,
    submitting: submitting ?? this.submitting,
    banner: banner == null ? this.banner : banner(),
    queued: queued == null ? this.queued : queued(),
    done: done ?? this.done,
  );
}

class CallEndedController extends Notifier<CallEndedState> {
  CallEndedController(this.callId);

  final String callId;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);

  @override
  CallEndedState build() {
    ref.listen<AsyncValue<bool>>(onlineProvider, (prev, next) {
      if (next.value == true && prev?.value == false) unawaited(_sendQueued());
    });
    unawaited(Future.microtask(load));
    return const CallEndedLoading();
  }

  Future<void> load() async {
    state = const CallEndedLoading();
    try {
      final summary = await _repo.getSummary(callId);
      if (!ref.mounted) return;
      state = CallEndedLoaded(summary: summary);
    } on Object catch (e) {
      if (ref.mounted) state = CallEndedFailed(AppFailure.from(e));
    }
  }

  void _edit(CallEndedLoaded Function(CallEndedLoaded s) change) {
    final s = state;
    if (s is CallEndedLoaded && !s.submitting) state = change(s);
  }

  void setRating(int stars) => _edit((s) => s.copyWith(rating: stars.clamp(1, 5), banner: () => null));

  void toggleTag(CallTag tag) =>
      _edit((s) => s.copyWith(tags: s.tags.contains(tag) ? ({...s.tags}..remove(tag)) : {...s.tags, tag}));

  void toggleFriend() => _edit((s) => s.copyWith(addFriend: !s.addFriend));

  void toggleFavorite() => _edit((s) => s.copyWith(addFavorite: !s.addFavorite));

  /// Sends the rating. Offline (or a dropped connection) keeps it queued and shows the offline
  /// banner; any other failure shows the error banner so the user can try again.
  Future<void> submit(String comment) async {
    final s = state;
    if (s is! CallEndedLoaded || s.submitting) return;
    // Submit without stars sends nothing, like Skip.
    if (s.rating == 0) {
      state = s.copyWith(done: true);
      return;
    }
    final rating = CallRating(
      stars: s.rating,
      tags: s.tags,
      comment: comment,
      addFriend: s.addFriend,
      addFavorite: s.addFavorite,
    );
    if (ref.read(onlineProvider).value == false) {
      state = s.copyWith(banner: () => EndedBannerKind.offline, queued: () => rating);
      return;
    }
    state = s.copyWith(submitting: true, banner: () => null);
    try {
      await _repo.rate(callId, rating);
      if (!ref.mounted) return;
      state = s.copyWith(submitting: false, banner: () => null, queued: () => null, done: true);
    } on Object catch (e) {
      if (!ref.mounted) return;
      final offline = AppFailure.from(e) is NetworkFailure;
      state = s.copyWith(
        submitting: false,
        banner: () => offline ? EndedBannerKind.offline : EndedBannerKind.error,
        queued: () => offline ? rating : null,
      );
    }
  }

  Future<void> _sendQueued() async {
    final s = state;
    final queued = s is CallEndedLoaded ? s.queued : null;
    if (s is! CallEndedLoaded || queued == null || s.submitting) return;
    state = s.copyWith(submitting: true);
    try {
      await _repo.rate(callId, queued);
      if (!ref.mounted) return;
      state = s.copyWith(submitting: false, banner: () => null, queued: () => null);
    } on Object catch (_) {
      if (ref.mounted) state = s.copyWith(submitting: false);
    }
  }
}

final callEndedControllerProvider = NotifierProvider.autoDispose.family<CallEndedController, CallEndedState, String>(
  CallEndedController.new,
);
