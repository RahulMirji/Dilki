import 'dart:async';

import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/telemetry/error_reporter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key prefixes of the per-account copies kept for the offline views:
/// 27's chat list (`dilki.chats.<account>`: names and the last message of each chat), 25's
/// call history (`dilki.hostcalls.<account>...`) and 59's helplines of the account country
/// (`dilki.safety.last`). A new per-account cache adds its prefix here.
const accountCachePrefixes = ['dilki.chats.', 'dilki.hostcalls.', 'dilki.safety.'];

/// Deletes every per-account copy, so none outlives the account's session on this phone.
Future<void> clearAccountCaches(Future<SharedPreferences> Function() prefs) async {
  final p = await prefs();
  final keys = [
    for (final key in p.getKeys())
      if (accountCachePrefixes.any(key.startsWith)) key,
  ];
  for (final key in keys) {
    await p.remove(key);
  }
}

/// [clearAccountCaches] on the device's SharedPreferences; tests override it.
final accountCachesCleanerProvider = Provider<Future<void> Function()>(
  (ref) =>
      () => clearAccountCaches(SharedPreferences.getInstance),
);

/// Clears the per-account copies whenever the session ends: Log Out, account deletion (42 signs
/// out) and a rejected refresh token. `DilkiApp` keeps it alive for the whole run.
final accountCachesGuardProvider = Provider<void>((ref) {
  ref.listen(sessionProvider, (was, session) {
    if (was == null || (session != null && was.raw['account_id'] == session.raw['account_id'])) return;
    unawaited(() async {
      try {
        await ref.read(accountCachesCleanerProvider)();
      } on Object catch (e, s) {
        // Best effort: the next account's copies use their own keys anyway.
        ref.read(errorReporterProvider).report(e, s, source: 'account caches');
      }
    }());
  });
});
