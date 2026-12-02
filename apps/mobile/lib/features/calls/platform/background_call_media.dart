import 'dart:async';

import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/widgets.dart';

/// Retains the existing room; the native service owns no second media connection.
class BackgroundCallMedia with WidgetsBindingObserver implements ManagedCallMedia {
  BackgroundCallMedia({required this.media, required this.platform, required this.permissions}) {
    WidgetsBinding.instance.addObserver(this);
    _floating?.window.addListener(_windowChanged);
  }

  final ManagedCallMedia media;
  final CallPlatform platform;
  final DevicePermissions permissions;
  String? _callId;
  int _generation = 0;
  StreamSubscription<CallMediaState>? _notificationState;
  Future<void>? _joining;
  Future<void>? _leaving;
  bool _closed = false;
  CallSession? _call;
  CallMediaState _state = const CallMediaState(cameraOn: false);
  FloatingCallPlatform? get _floating => platform is FloatingCallPlatform ? platform as FloatingCallPlatform : null;

  bool readyFor(String callId) => !_closed && _callId == callId && platform.readyFor(callId);
  bool get backgroundReady => _callId != null && readyFor(_callId!);
  bool get cameraVisible {
    final floating = _floating;
    if (floating != null && floating.window.value.callId == _callId) {
      return floating.window.value.cameraVisible;
    }
    return visible;
  }

  void _windowChanged() {
    final id = _callId;
    if (id != null && !cameraVisible && readyFor(id) && _state.cameraOn) {
      unawaited(media.setCamera(id, on: false).catchError((Object _) {}));
    }
  }

  Future<void> _syncPresentation() async {
    final call = _call;
    final floating = _floating;
    if (call != null && floating != null && readyFor(call.id)) {
      await floating.mediaState(
        call.id,
        active: call.status == CallStatus.active && !call.ended,
        video: call.kind == CallKind.video,
        cameraOn: _state.cameraOn,
      );
    }
  }

  static bool get visible => !{
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  }.contains(WidgetsBinding.instance.lifecycleState);

  @override
  Future<void> connect(CallSession call) async {
    await _leaving;
    if (_closed || call.ended || call.rtc == null) throw StateError('The call is no longer authorized.');
    if (_callId != null) {
      if (_callId != call.id) throw StateError('Another call is already connected.');
      _call = call;
      await _joining;
      if (_callId != call.id || _closed) throw StateError('The call was cancelled.');
      await media.connect(call);
      return _syncPresentation();
    }
    if (!visible) throw StateError('Start the call from the visible app.');
    _call = call;
    _callId = call.id;
    final generation = ++_generation;
    return _joining = _join(call, generation);
  }

  Future<void> _join(CallSession call, int generation) async {
    void check() {
      if (_closed || _generation != generation || _callId != call.id) throw StateError('The call was cancelled.');
    }

    try {
      check();
      var answer = await permissions.status(AppPermission.microphone);
      check();
      if (answer == PermissionAnswer.denied && visible) answer = await permissions.request(AppPermission.microphone);
      check();
      if (answer != PermissionAnswer.granted || !visible) throw StateError('Call permission requires the visible app.');
      await platform.start(call);
      check();
      if (!visible && !readyFor(call.id)) throw StateError('Background calling is unavailable.');
      await media.connect(call);
      check();
      _notificationState = media.states(call.id).listen((state) {
        if (_generation == generation) {
          _state = state;
          unawaited(platform.update(call.id, muted: state.muted));
          unawaited(_syncPresentation());
        }
      });
    } on Object {
      if (_generation == generation) await disconnect(call.id);
      rethrow;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final id = _callId;
    if (id != null && !visible && !cameraVisible && readyFor(id) && _state.cameraOn) {
      // Background audio must never retain an invisible camera publication.
      unawaited(media.setCamera(id, on: false).catchError((Object _) {}));
    }
  }

  @override
  Future<void> disconnect([String? callId]) {
    final current = _callId;
    if (current == null || (callId != null && current != callId)) return _leaving ?? Future.value();
    _callId = null;
    _call = null;
    _state = const CallMediaState(cameraOn: false);
    _generation++;
    return _leaving = _disconnect(current);
  }

  Future<void> _disconnect(String current) async {
    // Notification observers must not delay microphone teardown. The generation guard
    // already rejects late state updates, including a stream with slow cancellation.
    unawaited(_notificationState?.cancel());
    _notificationState = null;
    try {
      await media.disconnect(current);
    } finally {
      await platform.stop(current);
    }
  }

  Future<void> close() async {
    _closed = true;
    WidgetsBinding.instance.removeObserver(this);
    _floating?.window.removeListener(_windowChanged);
    await disconnect();
  }

  @override
  Stream<CallMediaState> states(String callId) => media.states(callId);
  @override
  Future<void> setMuted(String callId, {required bool muted}) => media.setMuted(callId, muted: muted);
  @override
  Future<void> setCamera(String callId, {required bool on}) => media.setCamera(callId, on: on && cameraVisible);
  @override
  Future<void> flipCamera(String callId) => media.flipCamera(callId);
  @override
  Future<void> setSpeaker(String callId, {required bool on}) => media.setSpeaker(callId, on: on);
  @override
  Widget? remoteVideo(String callId) => media.remoteVideo(callId);
  @override
  Widget? localVideo(String callId) => media.localVideo(callId);
}
