import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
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
  const ProfileFailed();
}

class ProfileReady extends ProfileLoad {
  const ProfileReady(this.profile);
  final HostProfile profile;
}

/// The toast over the call bar.
enum ProfileToast { chatOff, lowBalance }

enum CallMode { voice, video }

class HostProfileState {
  const HostProfileState({required this.load, this.bioExpanded = false, this.toast, this.presenceUncertain = false});

  final ProfileLoad load;
  final bool presenceUncertain;
  final bool bioExpanded;
  final ProfileToast? toast;

  HostProfileState copyWith({
    ProfileLoad? load,
    bool? bioExpanded,
    ProfileToast? Function()? toast,
    bool? presenceUncertain,
  }) => HostProfileState(
    load: load ?? this.load,
    bioExpanded: bioExpanded ?? this.bioExpanded,
    toast: toast == null ? this.toast : toast(),
    presenceUncertain: presenceUncertain ?? this.presenceUncertain,
  );
}

/// 16 Host Profile for the host [hostId].
class HostProfileController extends Notifier<HostProfileState> {
  HostProfileController(this.hostId);

  final String hostId;

  static const toastDuration = Duration(seconds: 3);

  Timer? _toastTimer;
  bool _polling = false;
  int _generation = 0;
  Future<void>? _loading;

  @override
  HostProfileState build() {
    ref.onDispose(() => _toastTimer?.cancel());
    unawaited(Future.microtask(load));
    return const HostProfileState(load: ProfileLoading());
  }

  HostsRepository get _repo => ref.read(hostsRepositoryProvider);

  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  /// Foreground refresh keeps the profile visible through transient network failures.
  Future<void> refresh() => load();

  Future<void> _load() async {
    final generation = ++_generation;
    final previous = state.load;
    if (previous is! ProfileReady) state = state.copyWith(load: const ProfileLoading());
    try {
      final p = await _repo.profile(hostId);
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(load: ProfileReady(p), presenceUncertain: false);
      }
    } on AppFailure catch (error) {
      final transient =
          error is NetworkFailure || (error is ApiFailure && (error.status == 429 || (error.status ?? 0) >= 500));
      if (ref.mounted && generation == _generation && (previous is! ProfileReady || !transient)) {
        state = state.copyWith(load: const ProfileFailed());
      } else if (ref.mounted && generation == _generation) {
        state = state.copyWith(presenceUncertain: true);
      }
    }
  }

  void expandBio() => state = state.copyWith(bioExpanded: true);

  /// Optimistic toggle; reverted when the request fails.
  Future<void> toggleFavorite() async {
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
    if (_polling || _loading != null || state.load is! ProfileReady) return;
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
        state = state.copyWith(load: ProfileReady(load.profile.withStatus(status)), presenceUncertain: false);
      }
    } on AppFailure {
      // Preserve the last response and retry at the next foreground poll.
      if (ref.mounted && generation == _generation) state = state.copyWith(presenceUncertain: true);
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
    final load = state.load;
    if (load is! ProfileReady) return null;
    final p = load.profile;
    if ((mode == CallMode.voice ? p.nonBillableVoice : p.nonBillableVideo) && p.status == HostStatus.online) {
      return '17';
    }
    final rate = mode == CallMode.voice ? p.voiceRate : p.videoRate;
    if (rate == null || p.status != HostStatus.online) return null;
    if (p.balance >= rate) return '17';
    _toast(ProfileToast.lowBalance);
    return '30';
  }
}

final hostProfileControllerProvider = NotifierProvider.autoDispose
    .family<HostProfileController, HostProfileState, String>(HostProfileController.new);
