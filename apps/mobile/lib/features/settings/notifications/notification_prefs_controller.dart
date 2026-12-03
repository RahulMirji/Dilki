import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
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
  const NotifPrefsLoaded({
    required this.prefs,
    this.saving = const {},
    this.savingFrequency = false,
    this.savingQuietHours = false,
  });

  /// The preferences as shown: the server's copy with the changes still being saved applied.
  final NotificationPrefs prefs;

  /// Categories whose change is being saved.
  final Set<NotifCategoryKey> saving;
  final bool savingFrequency;
  final bool savingQuietHours;

  bool get busy => saving.isNotEmpty || savingFrequency || savingQuietHours;
}

/// Loads 60's preferences and saves each change: the switch moves at once, the change goes to the
/// server, and a failed save reconciles its value (or rolls back when offline). Saves go one at a time, in the order they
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
  int _generation = 0;
  int _read = 0;

  Future<(int, NotificationPrefs, bool)> _save(NotifChange change) {
    // A read started before this edit cannot overwrite its optimistic or confirmed result.
    _read++;
    final seq = ++_sent;
    final generation = _generation;
    final repo = _repo;
    final run = _queue.then((_) async {
      // Queued edits belong to this screen and session, never to the next signed-in account.
      if (!ref.mounted || generation != _generation) throw StateError('Notification preferences owner changed');
      try {
        return (await repo.save(change), true);
      } on Object {
        if (!ref.mounted || generation != _generation) rethrow;
        // A conflict can change effective locks; a lost answer may already have committed.
        // Reconcile with the server before falling back to the previous local value.
        return (await repo.load(), false);
      }
    });
    _queue = run.then<void>((_) {}, onError: (Object _) {});
    return run.then((answer) => (seq, answer.$1, answer.$2));
  }

  /// The server's answer [seq] over [shown], unless a newer answer is shown already.
  NotificationPrefs _answer(int seq, NotificationPrefs server, NotificationPrefs shown) {
    if (seq <= _shown) return shown;
    _shown = seq;
    return _withPending(server);
  }

  @override
  NotifPrefsState build() {
    // A different account may have the same role and onboarding state. Every session
    // replacement invalidates ownership, including a coalesced sign-out/sign-in.
    ref.watch(sessionProvider);
    _generation++;
    _pending.clear();
    _pendingFrequency = null;
    _queue = Future.value();
    ref.onDispose(() => _generation++);
    unawaited(Future.microtask(load));
    return const NotifPrefsLoading();
  }

  NotificationPrefsRepository get _repo => ref.read(notificationPrefsRepositoryProvider);

  Future<void> load() async {
    if (!ref.mounted) return;
    if (state is NotifPrefsLoaded && (state as NotifPrefsLoaded).busy) return;
    final generation = _generation;
    final read = ++_read;
    state = const NotifPrefsLoading();
    try {
      final prefs = await _repo.load();
      if (ref.mounted && generation == _generation && read == _read) state = NotifPrefsLoaded(prefs: prefs);
    } on Object catch (e) {
      if (ref.mounted && generation == _generation && read == _read) state = NotifPrefsFailed(AppFailure.from(e));
    }
  }

  /// Refresh locks and choices after resume without replacing the loaded screen or an open
  /// sheet. A transient failure keeps the last confirmed values; connectivity shows its banner.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    final current = state;
    if (current is! NotifPrefsLoaded) return load();
    if (current.busy) return;
    final generation = _generation;
    final read = ++_read;
    try {
      final prefs = await _repo.load();
      if (!ref.mounted || generation != _generation || read != _read) return;
      final now = state;
      if (now is NotifPrefsLoaded && !now.busy) state = NotifPrefsLoaded(prefs: prefs);
    } on Object {
      // Background refresh is best effort. Initial and explicit retry loads still show errors.
    }
  }

  NotificationPrefs _withPending(NotificationPrefs server) {
    var p = server;
    for (final MapEntry(:key, :value) in _pending.entries) {
      // A newly enforced server lock wins over an older optimistic edit.
      if (p.category(key)?.lock == null) p = p.withCategory(key, value);
    }
    final f = _pendingFrequency;
    if (f != null) p = p.withFrequency(f);
    return p;
  }

  /// Returns false when the save failed (canonical state reloaded, or rolled back when offline);
  /// null when nothing was sent or the screen/session no longer owns the result.
  Future<bool?> setCategory(NotifCategoryKey key, bool enabled) async {
    if (!ref.mounted) return null;
    final generation = _generation;
    final s = state;
    if (s is! NotifPrefsLoaded || s.saving.contains(key)) return null;
    final current = s.prefs.category(key);
    if (current == null || current.lock != null || current.enabled == enabled) return null;
    _pending[key] = enabled;
    state = NotifPrefsLoaded(
      prefs: s.prefs.withCategory(key, enabled),
      saving: {...s.saving, key},
      savingFrequency: s.savingFrequency,
      savingQuietHours: s.savingQuietHours,
    );
    var ok = false;
    (int, NotificationPrefs, bool)? answer;
    try {
      answer = await _save(CategoryChange(key, enabled));
      ok = answer.$3;
    } on Object catch (_) {
      ok = false;
    } finally {
      if (ref.mounted && generation == _generation && state is NotifPrefsLoaded) {
        _pending.remove(key);
        final now = state as NotifPrefsLoaded;
        state = NotifPrefsLoaded(
          prefs: switch (answer) {
            (final seq, final server, _) => _answer(seq, server, now.prefs),
            null => now.prefs.category(key)?.lock == null ? now.prefs.withCategory(key, current.enabled) : now.prefs,
          },
          saving: {...now.saving}..remove(key),
          savingFrequency: now.savingFrequency,
          savingQuietHours: now.savingQuietHours,
        );
      }
    }
    return ref.mounted && generation == _generation ? ok : null;
  }

  /// Same contract as [setCategory], for the presence alert frequency.
  Future<bool?> setFrequency(PresenceFrequency frequency) async {
    if (!ref.mounted) return null;
    final generation = _generation;
    final s = state;
    if (s is! NotifPrefsLoaded || s.savingFrequency) return null;
    final previous = s.prefs.presenceFrequency;
    if (previous == null || previous == frequency) return null;
    _pendingFrequency = frequency;
    state = NotifPrefsLoaded(
      prefs: s.prefs.withFrequency(frequency),
      saving: s.saving,
      savingFrequency: true,
      savingQuietHours: s.savingQuietHours,
    );
    var ok = false;
    (int, NotificationPrefs, bool)? answer;
    try {
      answer = await _save(FrequencyChange(frequency));
      ok = answer.$3;
    } on Object catch (_) {
      ok = false;
    } finally {
      if (ref.mounted && generation == _generation && state is NotifPrefsLoaded) {
        _pendingFrequency = null;
        final now = state as NotifPrefsLoaded;
        state = NotifPrefsLoaded(
          prefs: switch (answer) {
            (final seq, final server, _) => _answer(seq, server, now.prefs),
            null => now.prefs.withFrequency(previous),
          },
          saving: now.saving,
          savingQuietHours: now.savingQuietHours,
        );
      }
    }
    return ref.mounted && generation == _generation ? ok : null;
  }

  /// Saves quiet hours from the sheet, or turns them off with null (not optimistic: the sheet
  /// waits for the answer).
  Future<bool> setQuietHours(QuietHours? hours) async {
    if (!ref.mounted) return false;
    final generation = _generation;
    final s = state;
    if (s is! NotifPrefsLoaded || s.savingQuietHours) return false;
    state = NotifPrefsLoaded(
      prefs: s.prefs,
      saving: s.saving,
      savingFrequency: s.savingFrequency,
      savingQuietHours: true,
    );
    try {
      final (seq, server, ok) = await _save(QuietHoursChange(hours));
      if (!ref.mounted || generation != _generation) return false;
      final now = state;
      if (now is NotifPrefsLoaded) {
        state = NotifPrefsLoaded(
          prefs: _answer(seq, server, now.prefs),
          saving: now.saving,
          savingFrequency: now.savingFrequency,
        );
      }
      return ok;
    } on Object catch (_) {
      return false;
    } finally {
      if (ref.mounted && generation == _generation && state is NotifPrefsLoaded) {
        final now = state as NotifPrefsLoaded;
        state = NotifPrefsLoaded(prefs: now.prefs, saving: now.saving, savingFrequency: now.savingFrequency);
      }
    }
  }
}

final notifPrefsControllerProvider = NotifierProvider.autoDispose<NotifPrefsController, NotifPrefsState>(
  NotifPrefsController.new,
);
