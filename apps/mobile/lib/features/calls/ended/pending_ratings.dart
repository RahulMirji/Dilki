import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';

/// Ratings that could not be sent because the device was offline, by call id. They outlive the
/// 23 Call Ended screen (leaving it must not lose a rating the user submitted) and are sent as
/// soon as the device is back online. They are kept in memory for the app session.
///
/// An answer from the server that is not a connection problem (it refused the rating) drops the
/// rating: sending it again would be refused again.
class PendingRatings extends Notifier<Map<String, CallRating>> {
  var _flushing = false;

  @override
  Map<String, CallRating> build() {
    ref.listen<AsyncValue<bool>>(onlineProvider, (prev, next) {
      if (next.value == true && prev?.value == false) unawaited(flush());
    });
    return const {};
  }

  void queue(String callId, CallRating rating) => state = {...state, callId: rating};

  /// Sends every queued rating once. A rating that fails on the connection stays queued.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      for (final entry in state.entries.toList()) {
        try {
          await ref.read(callsRepositoryProvider).rate(entry.key, entry.value);
        } on Object catch (e) {
          if (AppFailure.from(e) is NetworkFailure) continue;
        }
        if (!ref.mounted) return;
        state = {...state}..remove(entry.key);
      }
    } finally {
      _flushing = false;
    }
  }
}

final pendingRatingsProvider = NotifierProvider<PendingRatings, Map<String, CallRating>>(PendingRatings.new);
