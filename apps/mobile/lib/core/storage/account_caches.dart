import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/telemetry/error_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key prefixes of the per-account copies kept for the offline views:
/// 27's chat list (`frndu.chats.<account>`: names and the last message of each chat), 25's
/// call history (`frndu.hostcalls.<account>...`) and 59's helplines of the account country
/// (`frndu.safety.last`). A new per-account cache adds its prefix here.
const accountCachePrefixes = ['frndu.chats.', 'frndu.hostcalls.', 'frndu.safety.'];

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
/// out) and a rejected refresh token. `FrnduApp` keeps it alive for the whole run.
final accountCachesGuardProvider = Provider<void>((ref) {
  ref.listen<bool>(sessionProvider.select((s) => s != null), (was, signedIn) {
    if (was != true || signedIn) return;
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
