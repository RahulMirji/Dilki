import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Successful call responses belong to the account's repository lifetime, not a
/// discovery timer. This includes a create or accept that completes after pause.
class CallSessionTracker extends Notifier<CallSession?> {
  final _snapshots = <String, CallSession>{};
  final _superseded = <String>{};

  @override
  CallSession? build() => null;

  void record(CallSession call) {
    if (_superseded.contains(call.id)) return;
    final previous = _snapshots[call.id];
    if (previous != null && (previous.ended || previous.version > call.version)) return;
    _snapshots[call.id] = call;
    // An old call's terminal response must not replace a newer live call.
    if (call.ended && state != null && state!.id != call.id && !state!.ended) return;
    if (!call.ended && state != null && state!.id != call.id) _superseded.add(state!.id);
    state = call;
  }

  void clear() {
    _snapshots.clear();
    _superseded.clear();
    state = null;
  }
}

final callSessionTrackerProvider = NotifierProvider<CallSessionTracker, CallSession?>(CallSessionTracker.new);

/// An allocation screen owns outgoing navigation until it confirms a match or cancellation.
final pendingQuickMatchesProvider = Provider<Set<String>>((ref) => {});

/// Retry cancellation after a disposed search loses its network response.
final pendingQuickMatchCancellationsProvider = Provider<Map<String, Future<void> Function()>>((ref) => {});

/// A definitive rejection cannot become a successful cancellation on retry.
bool terminalQuickMatchCancellation(Object cause) {
  final error = AppFailure.from(cause);
  final status = error is ApiFailure ? error.status : null;
  return status != null && status >= 400 && status < 500 && status != 408 && status != 429;
}

/// Keep the owning account's cleanup alive after leaving Radar. Share an in-flight
/// request with foreground recovery instead of sending a second cancellation.
void queueQuickMatchCancellation({
  required String id,
  required Future<void> Function() cancel,
  required Map<String, Future<void> Function()> cancellations,
  required Set<String> allocations,
}) {
  if (cancellations.containsKey(id)) return;
  Future<void>? running;
  late Future<void> Function() retry;
  Future<void> perform() async {
    try {
      await cancel();
    } on Object catch (error) {
      if (!terminalQuickMatchCancellation(error)) rethrow;
    }
    if (identical(cancellations[id], retry)) {
      cancellations.remove(id);
      allocations.remove(id);
    }
  }

  retry = () => running ??= perform().whenComplete(() => running = null);
  cancellations[id] = retry;
  unawaited(retry().catchError((Object _) {}));
}
