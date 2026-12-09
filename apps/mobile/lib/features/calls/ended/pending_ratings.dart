import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ratings that could not be sent because the device was offline, by call id. They outlive the
/// 23 Call Ended screen (leaving it must not lose a rating the user submitted) and are sent as
/// soon as the device is back online. They are kept in memory for the app session.
///
/// An answer from the server that is not a connection problem (it refused the rating) drops the
/// rating: sending it again would be refused again.
class PendingRatings extends Notifier<Map<String, CallRating>> {
  String? _account;
  var _generation = 0;
  int? _flushingGeneration;
  final _entries = <String, Object>{};

  @override
  Map<String, CallRating> build() {
    _account = ref.watch(chatAccountProvider);
    ++_generation;
    _flushingGeneration = null;
    _entries.clear();
    ref.listen<AsyncValue<bool>>(onlineProvider, (prev, next) {
      if (next.value == true && prev?.value == false) unawaited(flush());
    });
    return const {};
  }

  void queue(String callId, CallRating rating) {
    if (_account == null) return;
    _entries[callId] = Object();
    state = {...state, callId: rating};
  }

  /// Sends every queued rating once. A rating that fails on the connection stays queued.
  Future<void> flush() async {
    final account = _account;
    final generation = _generation;
    if (account == null || _flushingGeneration == generation) return;
    _flushingGeneration = generation;
    bool current() => ref.mounted && generation == _generation && account == ref.read(chatAccountProvider);
    try {
      final queued = [for (final entry in state.entries) (entry.key, entry.value, _entries[entry.key])];
      for (final (callId, rating, identity) in queued) {
        if (!current()) return;
        if (!identical(_entries[callId], identity)) continue;
        try {
          await ref.read(callsRepositoryProvider).rate(callId, rating);
        } on Object catch (e) {
          if (AppFailure.from(e) is NetworkFailure) continue;
        }
        if (!current()) return;
        if (!identical(_entries[callId], identity)) continue;
        _entries.remove(callId);
        state = {...state}..remove(callId);
      }
    } finally {
      if (_flushingGeneration == generation) _flushingGeneration = null;
    }
  }
}

final pendingRatingsProvider = NotifierProvider<PendingRatings, Map<String, CallRating>>(PendingRatings.new);
