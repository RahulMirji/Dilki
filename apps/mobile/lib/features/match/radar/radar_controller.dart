import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Searching reflects the real allocation request; host acceptance belongs to Ringing.
enum RadarPhase { searching, stillLooking, noHosts, failed, cancelling, cancelled, matched }

typedef RadarArgs = ({MatchMode mode, String? languages});

class RadarState {
  const RadarState({required this.phase, this.callId, this.matchResult, this.failure, this.cancelPending = false});
  final RadarPhase phase;
  final String? callId;
  final String? matchResult;
  final AppFailure? failure;
  final bool cancelPending;
}

class RadarController extends Notifier<RadarState> {
  RadarController(this.args);
  final RadarArgs args;
  String? _attempt;
  bool _handedOff = false;
  bool _requestActive = false;
  int _generation = 0;
  late MatchRepository _repository;
  late Set<String> _allocations;

  @override
  RadarState build() {
    _repository = ref.read(matchRepositoryProvider);
    _allocations = ref.read(pendingQuickMatchesProvider);
    final repository = _repository;
    final allocations = _allocations;
    final cancellations = ref.read(pendingQuickMatchCancellationsProvider);
    ref.onDispose(() {
      final id = _attempt;
      if (!_handedOff && id != null) {
        Future<void> cancelAttempt() => repository.cancel(id);
        cancellations[id] = cancelAttempt;
        unawaited(
          cancelAttempt().then<void>((_) {
            if (identical(cancellations[id], cancelAttempt)) cancellations.remove(id);
            allocations.remove(id);
          }, onError: (Object _) {}),
        );
      }
    });
    unawaited(Future.microtask(start));
    return const RadarState(phase: RadarPhase.searching);
  }

  Future<void> start() async {
    if (!ref.mounted || _requestActive || state.phase == RadarPhase.cancelling) return;
    final failure = state.failure;
    final resetAttempt =
        failure is ApiFailure &&
        [
          'QUICK_MATCH_EXPIRED',
          'QUICK_MATCH_CANCELLED',
          'QUICK_MATCH_CAMERA_REQUIRED',
          'QUICK_MATCH_MICROPHONE_REQUIRED',
        ].contains(failure.code);
    final uncertain = state.phase == RadarPhase.failed && !resetAttempt;
    final id = uncertain && _attempt != null ? _attempt! : const Uuid().v4();
    if (_attempt case final previous? when previous != id) _allocations.remove(previous);
    _attempt = id;
    _allocations.add(id);
    final generation = ++_generation;
    _requestActive = true;
    state = const RadarState(phase: RadarPhase.searching);
    try {
      if (!ref.read(appEnvironmentProvider).voiceCalls) {
        throw const ApiFailure(status: 403, code: 'CALL_FEATURE_UNAVAILABLE');
      }
      final permissions = ref.read(devicePermissionsProvider);
      for (final permission in [AppPermission.microphone, if (args.mode == MatchMode.video) AppPermission.camera]) {
        var access = await permissions.status(permission);
        if (access == PermissionAnswer.denied) access = await permissions.request(permission);
        if (!ref.mounted || generation != _generation) return;
        if (access != PermissionAnswer.granted) {
          throw ApiFailure(
            status: 403,
            code: permission == AppPermission.camera
                ? 'QUICK_MATCH_CAMERA_REQUIRED'
                : 'QUICK_MATCH_MICROPHONE_REQUIRED',
          );
        }
      }
      final result = await _repository.start(
        args.mode,
        attemptId: id,
        languages: args.languages == null || args.languages!.isEmpty ? [] : args.languages!.split(','),
      );
      if (!ref.mounted || generation != _generation) return;
      _handedOff = true;
      _allocations.remove(id);
      state = RadarState(phase: RadarPhase.matched, callId: result.call.id, matchResult: result.result);
    } on Object catch (cause) {
      final error = AppFailure.from(cause);
      if (!ref.mounted || generation != _generation) return;
      if (uncertain &&
          error is ApiFailure &&
          ['QUICK_MATCH_CAMERA_REQUIRED', 'QUICK_MATCH_MICROPHONE_REQUIRED'].contains(error.code)) {
        try {
          await _repository.cancel(id);
        } on Object catch (cancelError) {
          if (ref.mounted && generation == _generation) {
            state = RadarState(phase: RadarPhase.failed, failure: AppFailure.from(cancelError), cancelPending: true);
          }
          return;
        }
        if (!ref.mounted || generation != _generation) return;
      }
      final noHosts = error is ApiFailure && error.code == 'QUICK_MATCH_NO_HOSTS_AVAILABLE';
      if (error is ApiFailure && (error.status ?? 500) < 500) _allocations.remove(id);
      state = RadarState(phase: noHosts ? RadarPhase.noHosts : RadarPhase.failed, failure: noHosts ? null : error);
    } finally {
      if (generation == _generation) _requestActive = false;
    }
  }

  Future<void> openSettings() async {
    try {
      await ref.read(devicePermissionsProvider).openSettings();
      if (ref.mounted) await start();
    } on Object catch (error) {
      if (ref.mounted) state = RadarState(phase: RadarPhase.failed, failure: AppFailure.from(error));
    }
  }

  Future<void> cancel() async {
    if (!ref.mounted || state.phase == RadarPhase.cancelling) return;
    ++_generation;
    _requestActive = false;
    _handedOff = false;
    state = const RadarState(phase: RadarPhase.cancelling);
    final id = _attempt;
    try {
      if (id != null) await _repository.cancel(id);
      if (id != null) _allocations.remove(id);
      if (ref.mounted) state = const RadarState(phase: RadarPhase.cancelled);
    } on Object catch (cause) {
      final error = AppFailure.from(cause);
      if (ref.mounted) state = RadarState(phase: RadarPhase.failed, failure: error, cancelPending: true);
    }
  }
}

final radarControllerProvider = NotifierProvider.autoDispose.family<RadarController, RadarState, RadarArgs>(
  RadarController.new,
);
