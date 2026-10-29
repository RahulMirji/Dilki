import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';
import 'package:frndu_mobile/features/calls/ended/pending_ratings.dart';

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
    this.done = false,
  });

  final CallSummary summary;
  final int rating;
  final Set<CallTag> tags;
  final bool addFriend;
  final bool addFavorite;
  final bool submitting;
  final EndedBannerKind? banner;

  /// The rating was sent, or handed to the app's offline queue: the screen leaves.
  final bool done;

  CallEndedLoaded copyWith({
    int? rating,
    Set<CallTag>? tags,
    bool? addFriend,
    bool? addFavorite,
    bool? submitting,
    EndedBannerKind? Function()? banner,
    bool? done,
  }) => CallEndedLoaded(
    summary: summary,
    rating: rating ?? this.rating,
    tags: tags ?? this.tags,
    addFriend: addFriend ?? this.addFriend,
    addFavorite: addFavorite ?? this.addFavorite,
    submitting: submitting ?? this.submitting,
    banner: banner == null ? this.banner : banner(),
    done: done ?? this.done,
  );
}

class CallEndedController extends Notifier<CallEndedState> {
  CallEndedController(this.callId);

  final String callId;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);

  @override
  CallEndedState build() {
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

  /// Sends the rating. Offline (or a dropped connection) hands it to the app's queue and leaves;
  /// any other failure shows the error banner so the user can try again.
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
      _handOver(s, rating);
      return;
    }
    state = s.copyWith(submitting: true, banner: () => null);
    try {
      await _repo.rate(callId, rating);
      if (!ref.mounted) return;
      state = s.copyWith(submitting: false, banner: () => null, done: true);
    } on Object catch (e) {
      if (!ref.mounted) return;
      if (AppFailure.from(e) is NetworkFailure) {
        _handOver(s.copyWith(submitting: false), rating);
      } else {
        state = s.copyWith(submitting: false, banner: () => EndedBannerKind.error);
      }
    }
  }

  /// The device is offline: the rating is queued for the whole app (it is sent when the device is
  /// back, even after this screen is gone) and the user leaves, as after a normal send.
  void _handOver(CallEndedLoaded s, CallRating rating) {
    ref.read(pendingRatingsProvider.notifier).queue(callId, rating);
    state = s.copyWith(banner: () => EndedBannerKind.offline, done: true);
  }
}

final callEndedControllerProvider = NotifierProvider.autoDispose.family<CallEndedController, CallEndedState, String>(
  CallEndedController.new,
);
