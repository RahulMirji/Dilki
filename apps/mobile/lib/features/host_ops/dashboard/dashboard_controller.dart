import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What 24 shows. Exclusive cases, drawn by `DashboardView`.
sealed class DashboardState {
  const DashboardState();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardFailed extends DashboardState {
  const DashboardFailed();
}

class DashboardLoaded extends DashboardState {
  const DashboardLoaded({
    required this.availability,
    required this.stats,
    required this.granted,
    this.notice,
    this.saving = false,
    this.saveFailed = false,
  });

  final HostAvailability availability;
  final HostStats stats;

  /// The device permissions that are granted right now.
  final Set<AppPermission> granted;

  /// Why the server set the host Offline. The server tells it once, so it is kept here until the
  /// host goes online again.
  final AutoOfflineNotice? notice;

  /// A switch change is on its way to the server; further changes wait.
  final bool saving;

  /// The last change did not reach the server (the switch went back).
  final bool saveFailed;

  bool get permissionsDone => granted.length == AppPermission.values.length;

  /// Everything the host needs before going online is in place.
  bool get readyToGoOnline => permissionsDone && availability.requirements.complete;

  DashboardLoaded copyWith({
    HostAvailability? availability,
    HostStats? stats,
    Set<AppPermission>? granted,
    bool clearNotice = false,
    bool? saving,
    bool? saveFailed,
  }) => DashboardLoaded(
    availability: availability ?? this.availability,
    stats: stats ?? this.stats,
    granted: granted ?? this.granted,
    notice: clearNotice ? null : notice,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// How a try to switch the master switch ended.
enum MasterResult {
  /// The server has the new state (or there was nothing to change).
  done,

  /// Going online needs something first: the "Before you go online" sheet.
  blocked,

  /// The change did not reach the server; the switch is back where it was.
  failed,
}

/// 24 Host Dashboard: availability (`/host/availability`), today's numbers (`/host/stats`) and
/// the device permissions that decide whether the host can go online.
class DashboardController extends Notifier<DashboardState> {
  Timer? _heartbeat;
  void Function()? _releasePresence;
  _PresenceLifecycle? _lifecycle;
  bool _active = true;
  bool _renewing = false;
  static const heartbeatEvery = Duration(seconds: 15);
  @override
  DashboardState build() {
    ref.onDispose(() {
      _heartbeat?.cancel();
      if (_lifecycle != null) WidgetsBinding.instance.removeObserver(_lifecycle!);
    });
    ref.listen(sessionProvider, (_, next) {
      if (!isApprovedHostOrNull(next)) {
        _heartbeat?.cancel();
        _releasePresence?.call();
        _releasePresence = null;
      }
    });
    // The go-online requirements name languages in the app language: reload them on a switch.
    ref.listen(localeControllerProvider, (_, _) => unawaited(refresh()));
    unawaited(Future.microtask(load));
    return const DashboardLoading();
  }

  HostOpsRepository get _repo => ref.read(hostOpsRepositoryProvider);

  Future<Set<AppPermission>> _granted() async {
    final perms = ref.read(devicePermissionsProvider);
    final granted = <AppPermission>{};
    for (final p in AppPermission.values) {
      try {
        if (await perms.status(p) == PermissionAnswer.granted) granted.add(p);
      } on Object {
        // A permission the platform cannot report counts as not granted.
      }
    }
    return granted;
  }

  /// First load, and Try again from the error state: shows Loading unless the content is there.
  Future<void> load() async {
    if (state is! DashboardLoaded) state = const DashboardLoading();
    await refresh();
  }

  /// Loads again; a failure keeps what is on screen, or shows the error when there is nothing.
  Future<void> refresh() async {
    try {
      final availability = await _repo.availability();
      final stats = await _repo.stats();
      final granted = await _granted();
      if (!ref.mounted) return;
      final current = state;
      state = DashboardLoaded(
        availability: availability,
        stats: stats,
        granted: granted,
        notice: availability.autoOffline ?? (current is DashboardLoaded ? current.notice : null),
        saving: current is DashboardLoaded && current.saving,
      );
      _scheduleHeartbeat();
    } on AppFailure {
      if (ref.mounted && state is! DashboardLoaded) state = const DashboardFailed();
    }
  }

  /// Re-reads the device permissions (after the user came back from Settings).
  Future<void> refreshPermissions() async {
    final granted = await _granted();
    final s = state;
    if (!ref.mounted || s is! DashboardLoaded) return;
    state = s.copyWith(granted: granted);
  }

  void clearSaveFailed() {
    final s = state;
    if (s is DashboardLoaded && s.saveFailed) state = s.copyWith(saveFailed: false);
  }

  Future<void> setChannel(HostChannel channel, bool on) async {
    final s = state;
    if (s is! DashboardLoaded || s.saving || s.availability.channel(channel) == on) return;
    final before = s.availability;
    state = s.copyWith(availability: before.withChannel(channel, on), saving: true, saveFailed: false);
    HostAvailability? next;
    try {
      next = await _repo.setAvailability(channels: {channel: on});
    } on AppFailure {
      next = null;
    } finally {
      if (ref.mounted) {
        final now = state;
        if (now is DashboardLoaded) {
          state = now.copyWith(availability: next ?? before, saving: false, saveFailed: next == null);
        }
      }
    }
  }

  /// Goes online or offline. Going online without what it needs answers [MasterResult.blocked].
  Future<MasterResult> setMaster(bool on) async {
    final s = state;
    if (s is! DashboardLoaded || s.saving || s.availability.onCall || s.availability.online == on) {
      return MasterResult.done;
    }
    if (on && !s.availability.canTakeCalls) return MasterResult.done;
    if (on && !s.readyToGoOnline) return MasterResult.blocked;
    final before = s.availability;
    state = s.copyWith(availability: _withOnline(before, on), saving: true, saveFailed: false);
    HostAvailability? next;
    var blocked = false;
    try {
      next = await _repo.setAvailability(online: on);
    } on ApiFailure catch (e) {
      blocked = e.code == HostOpsRepository.notReadyCode;
    } on AppFailure {
      next = null;
    } finally {
      if (ref.mounted) {
        final now = state;
        if (now is DashboardLoaded) {
          state = now.copyWith(
            availability: next ?? before,
            clearNotice: on && next != null,
            saving: false,
            saveFailed: next == null && !blocked,
          );
        }
      }
    }
    if (blocked) {
      // The server knows more than the device: read what is missing.
      await refresh();
      return MasterResult.blocked;
    }
    _scheduleHeartbeat();
    return next == null ? MasterResult.failed : MasterResult.done;
  }

  void setActive(bool active) {
    _active = active;
    _heartbeat?.cancel();
    if (active) unawaited(refresh());
  }

  void _scheduleHeartbeat() {
    _heartbeat?.cancel();
    final s = state;
    if (isApprovedHostOrNull(ref.read(sessionProvider)) && s is DashboardLoaded && s.availability.online) {
      if (_releasePresence == null) {
        final link = ref.keepAlive();
        _releasePresence = link.close;
      }
      if (_lifecycle == null) {
        _lifecycle = _PresenceLifecycle(setActive);
        WidgetsBinding.instance.addObserver(_lifecycle!);
      }
    } else {
      _releasePresence?.call();
      _releasePresence = null;
      return;
    }
    if (_active) {
      _heartbeat = Timer(heartbeatEvery, () => unawaited(_renewLease()));
    }
  }

  Future<void> _renewLease() async {
    final s = state;
    if (!_active || _renewing || s is! DashboardLoaded || !s.availability.online) return;
    if (s.saving) {
      _scheduleHeartbeat();
      return;
    }
    _renewing = true;
    state = s.copyWith(saving: true);
    try {
      final next = await _repo.setAvailability(online: true);
      if (ref.mounted) {
        if (state case final DashboardLoaded current when current.availability.online) {
          state = current.copyWith(availability: next, saving: false);
        }
      }
    } on AppFailure {
      if (ref.mounted) await refresh();
    } finally {
      _renewing = false;
      if (ref.mounted) {
        if (state case final DashboardLoaded current when current.saving) state = current.copyWith(saving: false);
        _scheduleHeartbeat();
      }
    }
  }

  static HostAvailability _withOnline(HostAvailability a, bool online) => HostAvailability(
    online: online,
    onCall: a.onCall,
    voice: a.voice,
    video: a.video,
    chat: a.chat,
    requirements: a.requirements,
    autoOffline: a.autoOffline,
  );

  /// Asks for every permission that is not granted yet. Answers the first one the system will
  /// not ask for again (only Settings can change it), or null.
  Future<AppPermission?> requestPermissions() async {
    final s = state;
    if (s is! DashboardLoaded) return null;
    final perms = ref.read(devicePermissionsProvider);
    AppPermission? blocked;
    for (final p in AppPermission.values) {
      if (s.granted.contains(p)) continue;
      try {
        final answer = await perms.request(p);
        if (answer == PermissionAnswer.blocked) blocked ??= p;
      } on Object {
        blocked ??= p;
      }
    }
    await refreshPermissions();
    return blocked;
  }

  /// Opens the system settings and re-reads the permissions when the user is back.
  Future<void> openSettings() async {
    try {
      await ref.read(devicePermissionsProvider).openSettings();
    } on Object {
      // Settings could not open; the permissions are read again either way.
    }
    if (ref.mounted) await refreshPermissions();
  }
}

class _PresenceLifecycle with WidgetsBindingObserver {
  _PresenceLifecycle(this.changed);
  final void Function(bool) changed;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => changed(state == AppLifecycleState.resumed);
}

final dashboardControllerProvider = NotifierProvider.autoDispose<DashboardController, DashboardState>(
  DashboardController.new,
);
