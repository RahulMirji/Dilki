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
