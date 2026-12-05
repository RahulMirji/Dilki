import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class ProfileLoad {
  const ProfileLoad();
}

class ProfileLoading extends ProfileLoad {
  const ProfileLoading();
}

class ProfileFailed extends ProfileLoad {
  const ProfileFailed({this.failure});
  final AppFailure? failure;
}

class ProfileReady extends ProfileLoad {
  const ProfileReady(this.profile);
  final HostProfile profile;
}

/// The toast over the call bar.
enum ProfileToast { chatOff, lowBalance }

enum CallMode { voice, video }

class HostProfileState {
  const HostProfileState({
    required this.load,
    this.bioExpanded = false,
    this.toast,
    this.presenceUncertain = false,
    this.retrySeconds = 0,
    this.failure,
    this.refreshing = false,
  });

  final ProfileLoad load;
  final bool presenceUncertain;
  final bool bioExpanded;
  final ProfileToast? toast;
  final int retrySeconds;
  final AppFailure? failure;
  final bool refreshing;

  HostProfileState copyWith({
    ProfileLoad? load,
    bool? bioExpanded,
    ProfileToast? Function()? toast,
    bool? presenceUncertain,
    int? retrySeconds,
    AppFailure? Function()? failure,
    bool? refreshing,
  }) => HostProfileState(
    load: load ?? this.load,
    bioExpanded: bioExpanded ?? this.bioExpanded,
    toast: toast == null ? this.toast : toast(),
    presenceUncertain: presenceUncertain ?? this.presenceUncertain,
    retrySeconds: retrySeconds ?? this.retrySeconds,
    failure: failure == null ? this.failure : failure(),
    refreshing: refreshing ?? this.refreshing,
  );
}

/// 16 Host Profile for the host [hostId].
class HostProfileController extends Notifier<HostProfileState> {
  HostProfileController(this.hostId);

  final String hostId;

  static const toastDuration = Duration(seconds: 3);

  Timer? _toastTimer;
  Timer? _retryTimer;
  DateTime? _retryUntil;
  bool _polling = false;
  int _generation = 0;
  Future<void>? _loading;

  @override
  HostProfileState build() {
    ref.listen(onlineProvider, (_, next) {
      // Reconnecting alone cannot confirm a cached host's availability.
      if (next.value == false) state = state.copyWith(presenceUncertain: true);
    });
    ref.onDispose(() {
      _toastTimer?.cancel();
      _retryTimer?.cancel();
    });
    unawaited(Future.microtask(load));
    return const HostProfileState(load: ProfileLoading());
  }

  HostsRepository get _repo => ref.read(hostsRepositoryProvider);
  bool get _online => ref.read(onlineProvider).value ?? true;

  Future<void> load() {
    if (_syncCooldown()) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  /// Recompute from wall time so a backgrounded app does not extend the server cooldown.
  bool _syncCooldown() {
    final until = _retryUntil;
    if (until == null) return false;
    final remaining = until.difference(ref.read(clockProvider)()).inMilliseconds;
    final seconds = remaining > 0 ? (remaining / 1000).ceil() : 0;
    if (state.retrySeconds != seconds) state = state.copyWith(retrySeconds: seconds);
    if (seconds == 0) {
      _retryUntil = null;
      _retryTimer?.cancel();
      _retryTimer = null;
    }
    return seconds > 0;
  }

  void _coolDown(ApiFailure failure) {
    final delay = failure.retryAfter;
    _retryUntil = ref
        .read(clockProvider)()
        .add(delay != null && delay > Duration.zero ? delay : const Duration(seconds: 5));
    _retryTimer?.cancel();
    _syncCooldown();
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (ref.mounted) _syncCooldown();
    });
  }

  /// Foreground refresh keeps the profile visible through transient network failures.
  Future<void> refresh() => load();

  Future<void> _load() async {
    final generation = ++_generation;
    final previous = state.load;
    state = state.copyWith(refreshing: true);
    try {
      final p = await _repo.profile(hostId);
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(
          load: ProfileReady(p),
          presenceUncertain: !_online,
          failure: () => null,
          refreshing: false,
        );
      }
    } on AppFailure catch (error) {
      if (!ref.mounted || generation != _generation) return;
      if (error is CancelledFailure) {
        state = state.copyWith(refreshing: false);
        return;
      }
      if (error is ApiFailure && error.status == 429) _coolDown(error);
      final transient =
          error is NetworkFailure || (error is ApiFailure && (error.status == 429 || (error.status ?? 0) >= 500));
      if (ref.mounted && generation == _generation && (previous is! ProfileReady || !transient)) {
        state = state.copyWith(
          load: ProfileFailed(failure: error),
          failure: () => error,
          refreshing: false,
        );
      } else if (ref.mounted && generation == _generation) {
        state = state.copyWith(presenceUncertain: true, failure: () => error, refreshing: false);
      }
    }
  }

  void expandBio() => state = state.copyWith(bioExpanded: true);

  /// Optimistic toggle; reverted when the request fails.
  Future<void> toggleFavorite() async {
    if (_syncCooldown()) return;
    final load = state.load;
    if (load is! ProfileReady || !load.profile.favoriteEnabled) return;
    final next = !load.profile.favorite;
    state = state.copyWith(load: ProfileReady(load.profile.withFavorite(next)));
    try {
      await _repo.setFavorite(hostId, favorite: next);
    } on AppFailure {
      final now = state.load;
      if (ref.mounted && now is ProfileReady) {
        state = state.copyWith(load: ProfileReady(now.profile.withFavorite(!next)));
      }
    }
  }

  Future<void> pollPresence() async {
    if (_syncCooldown() || _polling || _loading != null || state.load is! ProfileReady) return;
    final generation = _generation;
    _polling = true;
    try {
      final changes = await ref.read(feedRepositoryProvider).presence([hostId]);
      if (!ref.mounted || generation != _generation) return;
      final load = state.load;
      final presence = changes[hostId];
      if (load is ProfileReady && presence != null) {
        final status = switch (presence.presence) {
          HostPresence.online => HostStatus.online,
          HostPresence.busy => HostStatus.busy,
          HostPresence.offline => HostStatus.offline,
        };
        state = state.copyWith(
          load: ProfileReady(load.profile.withStatus(status)),
          presenceUncertain: !_online,
          failure: () => null,
        );
      }
    } on AppFailure catch (error) {
      if (error is CancelledFailure) return;
      // Preserve the last response and retry at the next foreground poll.
      if (ref.mounted && generation == _generation) {
        if (error is ApiFailure && error.status == 429) _coolDown(error);
        state = state.copyWith(presenceUncertain: true, failure: () => error);
      }
    } finally {
      _polling = false;
    }
  }

  void _toast(ProfileToast t) {
    _toastTimer?.cancel();
    state = state.copyWith(toast: () => t);
    _toastTimer = Timer(toastDuration, () {
      if (ref.mounted) state = state.copyWith(toast: () => null);
    });
  }

  /// Message: returns true when chat (28) may open, else shows the chat-off toast.
  bool message() {
    final load = state.load;
    if (load is! ProfileReady) return false;
    if (load.profile.chatEnabled) return true;
    _toast(ProfileToast.chatOff);
    return false;
  }

  /// A call button: the screen to open, '17' (call) or '30' (recharge, after the toast);
  /// null when the mode cannot be called.
  String? call(CallMode mode) {
    if (_syncCooldown() || !_online || state.presenceUncertain || state.refreshing) return null;
    final load = state.load;
    if (load is! ProfileReady) return null;
    final p = load.profile;
    if ((mode == CallMode.voice ? p.nonBillableVoice : p.nonBillableVideo) && p.status == HostStatus.online) {
      return '17';
    }
    final rate = mode == CallMode.voice ? p.voiceRate : p.videoRate;
    if (rate == null || p.status != HostStatus.online) return null;
    if (p.paidCalls) return '17'; // The server admits exact subunits, including partial minutes.
    if (p.balance >= rate) return '17';
    _toast(ProfileToast.lowBalance);
    return '30';
  }
}

final hostProfileControllerProvider = NotifierProvider.autoDispose
    .family<HostProfileController, HostProfileState, String>(HostProfileController.new);
