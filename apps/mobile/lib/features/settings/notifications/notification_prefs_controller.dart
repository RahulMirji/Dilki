import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class NotifPrefsState {
  const NotifPrefsState();
}

class NotifPrefsLoading extends NotifPrefsState {
  const NotifPrefsLoading();
}

class NotifPrefsFailed extends NotifPrefsState {
  const NotifPrefsFailed(this.failure);

  final AppFailure failure;
}

class NotifPrefsLoaded extends NotifPrefsState {
  const NotifPrefsLoaded({required this.prefs, this.saving = const {}, this.savingFrequency = false});

  /// The preferences as shown: the server's copy with the changes still being saved applied.
  final NotificationPrefs prefs;

  /// Categories whose change is being saved.
  final Set<NotifCategoryKey> saving;
  final bool savingFrequency;

  bool get busy => saving.isNotEmpty || savingFrequency;
}

/// Loads 60's preferences and saves each change: the switch moves at once, the change goes to the
/// server, and a failed save puts that one value back. Saves go one at a time, in the order they
/// were made: every answer is the whole object, so a late answer to an older save must not land
/// after a newer one (it would turn back a switch the server already has the other way).
class NotifPrefsController extends Notifier<NotifPrefsState> {
  /// Optimistic values not confirmed yet, re-applied over every server answer that arrives first.
  final Map<NotifCategoryKey, bool> _pending = {};
  PresenceFrequency? _pendingFrequency;

  /// The end of the last save asked for; the next one starts after it.
  Future<void> _queue = Future.value();

  /// Saves are numbered in the order they go out; only an answer newer than the one shown is
  /// applied (the code after an older save's answer can still run after a newer one's).
  int _sent = 0;
  int _shown = 0;

  Future<(int, NotificationPrefs)> _save(NotifChange change) {
    final seq = ++_sent;
    final run = _queue.then((_) => _repo.save(change));
    _queue = run.then<void>((_) {}, onError: (Object _) {});
    return run.then((prefs) => (seq, prefs));
  }

  /// The server's answer [seq] over [shown], unless a newer answer is shown already.
  NotificationPrefs _answer(int seq, NotificationPrefs server, NotificationPrefs shown) {
    if (seq <= _shown) return shown;
    _shown = seq;
    return _withPending(server);
  }

  @override
  NotifPrefsState build() {
    unawaited(Future.microtask(load));
    return const NotifPrefsLoading();
  }

  NotificationPrefsRepository get _repo => ref.read(notificationPrefsRepositoryProvider);

  Future<void> load() async {
    if (state is NotifPrefsLoaded && (state as NotifPrefsLoaded).busy) return;
    state = const NotifPrefsLoading();
    try {
      final prefs = await _repo.load();
      if (ref.mounted) state = NotifPrefsLoaded(prefs: prefs);
    } on Object catch (e) {
      if (ref.mounted) state = NotifPrefsFailed(AppFailure.from(e));
    }
  }

  NotificationPrefs _withPending(NotificationPrefs server) {
    var p = server;
    for (final MapEntry(:key, :value) in _pending.entries) {
      p = p.withCategory(key, value);
    }
    final f = _pendingFrequency;
    if (f != null) p = p.withFrequency(f);
    return p;
  }

  /// Returns false when the save failed (the switch is back where it was); null when nothing was
  /// sent (not loaded, locked, unknown, unchanged or already saving).
  Future<bool?> setCategory(NotifCategoryKey key, bool enabled) async {
    final s = state;
    if (s is! NotifPrefsLoaded || s.saving.contains(key)) return null;
    final current = s.prefs.category(key);
    if (current == null || current.lock != null || current.enabled == enabled) return null;
    _pending[key] = enabled;
    state = NotifPrefsLoaded(
      prefs: s.prefs.withCategory(key, enabled),
      saving: {...s.saving, key},
      savingFrequency: s.savingFrequency,
    );
    var ok = false;
    (int, NotificationPrefs)? answer;
    try {
      answer = await _save(CategoryChange(key, enabled));
      ok = true;
    } on Object catch (_) {
      ok = false;
    } finally {
      _pending.remove(key);
      final now = state;
      if (ref.mounted && now is NotifPrefsLoaded) {
        state = NotifPrefsLoaded(
          prefs: switch (answer) {
            (final seq, final server) => _answer(seq, server, now.prefs),
            null => now.prefs.withCategory(key, current.enabled),
          },
          saving: {...now.saving}..remove(key),
          savingFrequency: now.savingFrequency,
        );
      }
    }
    return ok;
  }

  /// Same contract as [setCategory], for the presence alert frequency.
  Future<bool?> setFrequency(PresenceFrequency frequency) async {
    final s = state;
    if (s is! NotifPrefsLoaded || s.savingFrequency) return null;
    final previous = s.prefs.presenceFrequency;
    if (previous == null || previous == frequency) return null;
    _pendingFrequency = frequency;
    state = NotifPrefsLoaded(prefs: s.prefs.withFrequency(frequency), saving: s.saving, savingFrequency: true);
    var ok = false;
    (int, NotificationPrefs)? answer;
    try {
      answer = await _save(FrequencyChange(frequency));
      ok = true;
    } on Object catch (_) {
      ok = false;
    } finally {
      _pendingFrequency = null;
      final now = state;
      if (ref.mounted && now is NotifPrefsLoaded) {
        state = NotifPrefsLoaded(
          prefs: switch (answer) {
            (final seq, final server) => _answer(seq, server, now.prefs),
            null => now.prefs.withFrequency(previous),
          },
          saving: now.saving,
        );
      }
    }
    return ok;
  }

  /// Saves quiet hours from the sheet, or turns them off with null (not optimistic: the sheet
  /// waits for the answer).
  Future<bool> setQuietHours(QuietHours? hours) async {
    if (state is! NotifPrefsLoaded) return false;
    try {
      final (seq, server) = await _save(QuietHoursChange(hours));
      final now = state;
      if (ref.mounted && now is NotifPrefsLoaded) {
        state = NotifPrefsLoaded(
          prefs: _answer(seq, server, now.prefs.withQuietHours(hours)),
          saving: now.saving,
          savingFrequency: now.savingFrequency,
        );
      }
      return true;
    } on Object catch (_) {
      return false;
    }
  }
}

final notifPrefsControllerProvider = NotifierProvider.autoDispose<NotifPrefsController, NotifPrefsState>(
  NotifPrefsController.new,
);
