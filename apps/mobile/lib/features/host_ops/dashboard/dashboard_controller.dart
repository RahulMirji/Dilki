import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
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
  const DashboardFailed([this.failure]);

  final AppFailure? failure;
}

class DashboardLoaded extends DashboardState {
  const DashboardLoaded({
    required this.availability,
    required this.stats,
    required this.granted,
    this.notice,
    this.saving = false,
    this.saveFailed = false,
    this.connectionUncertain = false,
    this.statsFailed = false,
    this.statsFailure,
    this.saveFailure,
    this.pendingOnline,
    this.saveErrorCode,
    this.rejectedRequirements = const {},
  });

  final HostAvailability availability;
  final HostStats? stats;
  final bool statsFailed;
  final AppFailure? statsFailure;
  final AppFailure? saveFailure;
  final bool connectionUncertain;
  final bool? pendingOnline;
  final String? saveErrorCode;
  final Set<String> rejectedRequirements;

  /// The device permissions that are granted right now.
  final Set<AppPermission> granted;

  /// Why the server set the host Offline. The server tells it once, so it is kept here until the
  /// host goes online again.
  final AutoOfflineNotice? notice;

  /// A switch change is on its way to the server; further changes wait.
  final bool saving;

  /// The last change did not reach the server (the switch went back).
  final bool saveFailed;

  bool get permissionsDone =>
      granted.length == AppPermission.values.length && !missingRequirements.contains('PERMISSIONS');

  Set<String> get missingRequirements => {...availability.requirements.missing, ...rejectedRequirements};

  /// Everything the host needs before going online is in place.
  bool get readyToGoOnline => permissionsDone && availability.requirements.complete && missingRequirements.isEmpty;

  DashboardLoaded copyWith({
    HostAvailability? availability,
    HostStats? stats,
    Set<AppPermission>? granted,
    bool clearNotice = false,
    bool? saving,
    bool? saveFailed,
    bool? connectionUncertain,
    bool? statsFailed,
    AppFailure? statsFailure,
    AppFailure? saveFailure,
    bool? pendingOnline,
    String? saveErrorCode,
    bool clearPending = false,
    bool clearError = false,
    Set<String>? rejectedRequirements,
  }) => DashboardLoaded(
    availability: availability ?? this.availability,
    stats: stats ?? this.stats,
    granted: granted ?? this.granted,
    notice: clearNotice ? null : notice,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    connectionUncertain: connectionUncertain ?? this.connectionUncertain,
    statsFailed: statsFailed ?? this.statsFailed,
    statsFailure: statsFailed == false ? null : statsFailure ?? this.statsFailure,
    saveFailure: clearError ? null : saveFailure ?? this.saveFailure,
    pendingOnline: clearPending ? null : pendingOnline ?? this.pendingOnline,
    saveErrorCode: clearError ? null : saveErrorCode ?? this.saveErrorCode,
    rejectedRequirements: rejectedRequirements ?? this.rejectedRequirements,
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
  Timer? _expiry;
  void Function()? _releasePresence;
  _PresenceLifecycle? _lifecycle;
  bool _active = true;
  bool _renewing = false;
  bool _renewAgain = false;
  bool _ownsLease = false;
  int _generation = 0;
  int _statsGeneration = 0;
  DateTime? _expiresAt;
  static const heartbeatEvery = Duration(seconds: 15);

  @override
  DashboardState build() {
    _active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lifecycle = _PresenceLifecycle(setActive);
    WidgetsBinding.instance.addObserver(_lifecycle!);
    ref.onDispose(() {
      _heartbeat?.cancel();
      _expiry?.cancel();
      if (_lifecycle != null) WidgetsBinding.instance.removeObserver(_lifecycle!);
    });
    ref.onCancel(() {
      if (_ownsLease) return;
      _heartbeat?.cancel();
      _expiry?.cancel();
    });
    ref.onResume(
      () => unawaited(
        Future.microtask(() {
          if (ref.mounted) _scheduleHeartbeat();
        }),
      ),
    );
    ref.listen(callSessionTrackerProvider, (previous, next) {
      if (next != null && next.ended && (previous?.id != next.id || previous?.ended != true)) unawaited(_loadStats());
    });
    ref.listen(sessionProvider, (_, next) {
      if (!isApprovedHostOrNull(next)) {
        _generation++;
        _statsGeneration++;
        _heartbeat?.cancel();
        _expiry?.cancel();
        _ownsLease = false;
        _expiresAt = null;
        _renewAgain = false;
        _releasePresence?.call();
        _releasePresence = null;
        state = const DashboardLoading();
      }
    });
    // The go-online requirements name languages in the app language: reload them on a switch.
    ref.listen(localeControllerProvider, (_, _) => unawaited(refresh()));
    ref.listen(onlineProvider, (previous, next) {
      if (state case final DashboardLoaded current when next.value == false) {
        state = current.copyWith(connectionUncertain: true);
        _heartbeat?.cancel();
      } else if (next.value == true && previous?.value == false && _active) {
        unawaited(_reconnect());
      }
    });
    unawaited(Future.microtask(load));
    return const DashboardLoading();
  }

  HostOpsRepository get _repo => ref.read(hostOpsRepositoryProvider);
  DateTime get _now => ref.read(clockProvider)();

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
  Future<void> refresh({bool renewOwnedLease = false}) async {
    if (state is DashboardLoaded && (state as DashboardLoaded).saving) return;
    final generation = ++_generation;
    try {
      final availability = await _repo.availability();
      final granted = await _granted();
      if (!ref.mounted || generation != _generation) return;
      _accept(availability, granted: granted);
      if (renewOwnedLease && availability.online && availability.ownedByThisDevice && _active) {
        await _renewLease();
      }
    } on AppFailure catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      final current = state;
      state = current is DashboardLoaded ? current.copyWith(connectionUncertain: true) : DashboardFailed(failure);
      _scheduleHeartbeat();
    }
    // Metrics never hold availability, permissions, or heartbeat scheduling hostage.
    await _loadStats();
  }

  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    try {
      final stats = await _repo.stats();
      if (!ref.mounted || generation != _statsGeneration) return;
      if (state case final DashboardLoaded current) {
        state = current.copyWith(stats: stats, statsFailed: false);
      }
    } on AppFailure catch (failure) {
      if (!ref.mounted || generation != _statsGeneration) return;
      if (state case final DashboardLoaded current) state = current.copyWith(statsFailed: true, statsFailure: failure);
    }
  }

  void _accept(HostAvailability availability, {Set<AppPermission>? granted}) {
    final current = state;
    _expiry?.cancel();
    final remaining = availability.leaseRemaining;
    _expiresAt = remaining == null ? null : _now.add(remaining);
    if (availability.online && remaining != null && isApprovedHostOrNull(ref.read(sessionProvider))) {
      if (remaining <= Duration.zero) {
        availability = availability.withOnline(false);
      } else {
        _expiry = Timer(remaining, () {
          if (state case final DashboardLoaded current when ref.mounted) {
            state = current.copyWith(availability: current.availability.withOnline(false));
            _scheduleHeartbeat();
          }
        });
      }
    }
    state = DashboardLoaded(
      availability: availability,
      stats: current is DashboardLoaded ? current.stats : null,
      granted: granted ?? (current is DashboardLoaded ? current.granted : const {}),
      statsFailed: current is DashboardLoaded && current.statsFailed,
      statsFailure: current is DashboardLoaded ? current.statsFailure : null,
      notice: availability.autoOffline ?? (current is DashboardLoaded ? current.notice : null),
    );
    _scheduleHeartbeat();
  }

  /// Re-reads the device permissions (after the user came back from Settings).
  Future<void> refreshPermissions({bool clearRejection = false}) async {
    final granted = await _granted();
    final s = state;
    if (!ref.mounted || s is! DashboardLoaded) return;
    state = s.copyWith(
      granted: granted,
      rejectedRequirements: clearRejection
          ? s.rejectedRequirements.difference({'PERMISSIONS'})
          : s.rejectedRequirements,
    );
  }

  void clearSaveFailed() {
    final s = state;
    if (s is DashboardLoaded) state = s.copyWith(saveFailed: false, clearError: true);
  }

  Future<void> setChannel(HostChannel channel, bool on) async {
    final s = state;
    if (s is! DashboardLoaded ||
        s.saving ||
        s.availability.onlineElsewhere ||
        s.connectionUncertain ||
        s.availability.channel(channel) == on) {
      return;
    }
    final next = s.availability.withChannel(channel, on);
    if (s.availability.online && !next.canTakeCalls) {
      state = s.copyWith(saveErrorCode: 'HOST_CHANNEL_REQUIRED');
      return;
    }
    await _save(channels: {channel: on});
  }

  /// Goes online or offline. Going online without what it needs answers [MasterResult.blocked].
  Future<MasterResult> setMaster(bool on) async {
    var s = state;
    if (s is! DashboardLoaded || s.saving || s.availability.onCall || s.availability.onlineElsewhere) {
      return MasterResult.done;
    }
    if (s.availability.online == on && !s.connectionUncertain) return MasterResult.done;
    if (on) {
      final generation = ++_generation;
      state = s.copyWith(saving: true, pendingOnline: true);
      final granted = await _granted();
      if (!ref.mounted || generation != _generation) return MasterResult.failed;
      s = state;
      if (s is! DashboardLoaded) return MasterResult.failed;
      s = s.copyWith(granted: granted, saving: false, clearPending: true);
      state = s;
      if (!s.availability.canTakeCalls) {
        state = s.copyWith(saveErrorCode: 'HOST_CHANNEL_REQUIRED');
        return MasterResult.done;
      }
      if (!s.readyToGoOnline) return MasterResult.blocked;
      if (s.connectionUncertain) return MasterResult.failed;
    }
    return _save(online: on);
  }

  Future<MasterResult> _save({bool? online, Map<HostChannel, bool> channels = const {}}) async {
    final before = state as DashboardLoaded;
    final generation = ++_generation;
    _heartbeat?.cancel();
    var optimistic = before.availability;
    for (final entry in channels.entries) {
      optimistic = optimistic.withChannel(entry.key, entry.value);
    }
    state = before.copyWith(
      availability: optimistic,
      saving: true,
      saveFailed: false,
      pendingOnline: online,
      clearError: true,
    );
    HostAvailability? next;
    AppFailure? failure;
    try {
      next = await _repo.setAvailability(online: online, channels: channels, leaseId: before.availability.leaseId);
    } on AppFailure catch (error) {
      failure = error;
      // A timeout can happen after commit. Read before claiming a rollback or success.
      try {
        next = await _repo.availability();
      } on AppFailure {
        // Keep the last confirmed presence and label its connection as uncertain.
      }
    }
    if (!ref.mounted || generation != _generation) return MasterResult.failed;
    final code = failure is ApiFailure ? failure.code : null;
    if (next != null) {
      _accept(next);
      final applied =
          (online == null || (next.online == online && (online != true || next.ownedByThisDevice))) &&
          channels.entries.every((entry) => next!.channel(entry.key) == entry.value);
      if (state case final DashboardLoaded current when failure != null && !applied) {
        state = current.copyWith(
          saveFailed: code != HostOpsRepository.notReadyCode && code != 'HOST_ONLINE_ON_ANOTHER_DEVICE',
          saveErrorCode: code,
          saveFailure: failure,
          rejectedRequirements: failure is ApiFailure && failure.details['missing'] is List
              ? (failure.details['missing'] as List).whereType<String>().toSet()
              : const {},
        );
      }
      if (applied) {
        if (state case final DashboardLoaded current when online == true) {
          state = current.copyWith(clearNotice: true);
        }
        return MasterResult.done;
      }
    } else {
      state = before.copyWith(
        connectionUncertain: true,
        saveFailed: failure != null,
        saveErrorCode: code,
        saveFailure: failure,
        saving: false,
        clearPending: true,
        rejectedRequirements: failure is ApiFailure && failure.details['missing'] is List
            ? (failure.details['missing'] as List).whereType<String>().toSet()
            : const {},
      );
    }
    if (code == HostOpsRepository.notReadyCode) {
      // The server knows more than the device: read what is missing.
      await refreshPermissions();
      _scheduleHeartbeat();
      return MasterResult.blocked;
    }
    _scheduleHeartbeat();
    return MasterResult.failed;
  }

  void setActive(bool active) {
    _active = active;
    _heartbeat?.cancel();
    if (!active) _renewAgain = false;
    if (active) unawaited(_reconnect());
  }

  Future<void> _reconnect() => refresh(renewOwnedLease: true);

  void _scheduleHeartbeat() {
    _heartbeat?.cancel();
    final s = state;
    final ownLease = s is DashboardLoaded && s.availability.online && s.availability.ownedByThisDevice;
    _ownsLease = ownLease && isApprovedHostOrNull(ref.read(sessionProvider));
    if (isApprovedHostOrNull(ref.read(sessionProvider)) && ownLease) {
      if (_releasePresence == null) {
        final link = ref.keepAlive();
        _releasePresence = link.close;
      }
    } else {
      _releasePresence?.call();
      _releasePresence = null;
    }
    if (!_active || s is! DashboardLoaded || !isApprovedHostOrNull(ref.read(sessionProvider))) return;
    _heartbeat = Timer(heartbeatEvery, () {
      if (ownLease && !s.connectionUncertain) {
        unawaited(_renewLease());
      } else {
        unawaited(refresh());
      }
    });
  }

  Future<void> _renewLease() async {
    final s = state;
    if (!_active ||
        s is! DashboardLoaded ||
        !s.availability.online ||
        !s.availability.ownedByThisDevice ||
        s.connectionUncertain) {
      return;
    }
    if (_renewing) {
      _renewAgain = true;
      return;
    }
    if (s.saving) {
      _scheduleHeartbeat();
      return;
    }
    if (_expiresAt != null && !_expiresAt!.isAfter(_now)) {
      state = s.copyWith(availability: s.availability.withOnline(false));
      _scheduleHeartbeat();
      return;
    }
    _renewing = true;
    final generation = ++_generation;
    try {
      final next = await _repo.setAvailability(online: true, leaseId: s.availability.leaseId, renew: true);
      if (ref.mounted && generation == _generation) _accept(next);
    } on AppFailure {
      if (ref.mounted && generation == _generation) {
        try {
          final next = await _repo.availability();
          if (ref.mounted && generation == _generation) _accept(next);
        } on AppFailure {
          if (state case final DashboardLoaded current when ref.mounted && generation == _generation) {
            state = current.copyWith(connectionUncertain: true, saving: false, clearPending: true);
          }
        }
      }
    } finally {
      _renewing = false;
      if (ref.mounted && generation == _generation) {
        _scheduleHeartbeat();
      }
      if (ref.mounted && _renewAgain) {
        _renewAgain = false;
        unawaited(_renewLease());
      }
    }
  }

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
    await refreshPermissions(clearRejection: true);
    await _syncPermissions();
    return blocked;
  }

  /// Opens the system settings and re-reads the permissions when the user is back.
  Future<void> openSettings() async {
    try {
      await ref.read(devicePermissionsProvider).openSettings();
    } on Object {
      // Settings could not open; the permissions are read again either way.
    }
    if (ref.mounted) {
      await refreshPermissions(clearRejection: true);
      await _syncPermissions();
    }
  }

  Future<void> _syncPermissions() async {
    try {
      await ref.read(hostPermissionsSyncProvider)(force: true);
      if (ref.mounted) await refresh();
    } on Object {
      if (state case final DashboardLoaded current when ref.mounted) {
        state = current.copyWith(connectionUncertain: true);
      }
    }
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
