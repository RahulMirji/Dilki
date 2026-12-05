import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The account summary behind the bottom bar badge and the drawer header.
sealed class ShellState {
  const ShellState();
}

class ShellLoading extends ShellState {
  const ShellLoading();
}

class ShellLoaded extends ShellState {
  const ShellLoaded(this.summary);
  final ShellSummary summary;
}

class ShellFailed extends ShellState {
  const ShellFailed();
}

/// Loads `GET /shell/summary` once per signed-in session; [refresh] loads it again (drawer
/// opened, retry). Signing out or in starts over, so the next account never sees the last
/// one's summary, and nothing keyed by [ShellSummary.publicId] is written or read under
/// the wrong account. Chat's encrypted inbox uses the authenticated UUID independently.
class ShellController extends Notifier<ShellState> {
  var _loading = false;
  var _refreshAgain = false;

  /// Bumped for reads and saved identities; earlier session or request responses are dropped.
  var _generation = 0;

  @override
  ShellState build() {
    ref.watch(
      sessionProvider.select((s) => (s != null, s?.raw['account_id'], s?.role, s?.onboardingStep, s?.hostStage)),
    );
    Timer? pending;
    void onEvent(ChatEvent event) {
      if (event is PeerTyping) return;
      pending?.cancel();
      pending = Timer(const Duration(milliseconds: 500), () => unawaited(refresh()));
    }

    StreamSubscription<ChatEvent>? events;
    void connect(ChatEvents source) {
      unawaited(events?.cancel());
      events = source.events.listen(onEvent);
    }

    connect(ref.read(chatEventsProvider));
    ref.listen<ChatEvents>(chatEventsProvider, (_, next) {
      connect(next);
      if (next is! NoChatEvents) onEvent(const ChatResync());
    });
    ref.onDispose(() {
      pending?.cancel();
      unawaited(events?.cancel());
    });
    _generation++;
    _loading = false;
    _refreshAgain = false;
    // After build: the load sets the state.
    unawaited(Future.microtask(refresh));
    return const ShellLoading();
  }

  /// Publish the acknowledged identity immediately, even if the next refresh is offline.
  void acceptProfileIdentity({required String? nickname, required String? avatarUrl}) {
    _generation++;
    _loading = false;
    final current = state;
    if (current is! ShellLoaded) return;
    final summary = current.summary;
    state = ShellLoaded(
      ShellSummary(
        nickname: nickname ?? summary.nickname,
        publicId: summary.publicId,
        hostId: summary.hostId,
        avatarUrl: avatarUrl,
        diamondBalance: summary.diamondBalance,
        balanceSubunits: summary.balanceSubunits,
        subunitsPerDiamond: summary.subunitsPerDiamond,
        availableEarnings: summary.availableEarnings,
        isApprovedHost: summary.isApprovedHost,
        unreadChats: summary.unreadChats,
      ),
    );
  }

  Future<void> refresh({bool force = false}) async {
    if (_loading && !force) {
      _refreshAgain = true;
      return;
    }
    final generation = ++_generation;
    _loading = true;
    // A reload keeps what is shown; only a failed state goes back to loading.
    if (state is ShellFailed) state = const ShellLoading();
    try {
      final summary = await ref.read(shellRepositoryProvider).summary();
      if (ref.mounted && generation == _generation) state = ShellLoaded(summary);
    } on AppFailure {
      if (ref.mounted && generation == _generation && state is! ShellLoaded) state = const ShellFailed();
    } finally {
      if (generation == _generation) {
        _loading = false;
        if (_refreshAgain) {
          _refreshAgain = false;
          unawaited(refresh());
        }
      }
    }
  }
}

final shellControllerProvider = NotifierProvider<ShellController, ShellState>(ShellController.new);

/// The app version shown in the drawer footer ("Dilki v1.0.0"). Overridden in `main()` with
/// the platform version; the footer is hidden while it is null.
final appVersionProvider = Provider<String?>((ref) => null);
