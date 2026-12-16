import 'dart:async';

import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart' as rtc;

/// One foreground call room, owned by the application provider rather than a route.
class LivekitCallMedia implements ManagedCallMedia {
  LivekitCallMedia({
    required this.permissions,
    required this.canConnect,
    this.canPublishCamera,
    this.roomFactory,
    this.reportState,
  });

  final DevicePermissions permissions;
  final bool Function() canConnect;
  final bool Function(String callId)? canPublishCamera;
  final rtc.Room Function()? roomFactory;
  final Future<Map<String, Object?>?> Function(String, bool, bool)? reportState;
  bool _cameraAllowed(_AudioSession session) => canPublishCamera?.call(session.callId) ?? true;
  final _changes = StreamController<({String callId, CallMediaState state})>.broadcast();
  static Future<void>? _initialization;
  static const _videoEncoding = rtc.VideoEncoding(maxBitrate: 500000, maxFramerate: 15);
  static const _cameraOptions = rtc.CameraCaptureOptions(
    maxFrameRate: 15,
    params: rtc.VideoParameters(dimensions: rtc.VideoDimensionsPresets.h480_43, encoding: _videoEncoding),
  );
  static const _idle = CallMediaState(
    muted: true,
    cameraOn: false,
    remoteCameraOn: false,
    quality: CallLinkQuality.reconnecting,
  );

  _AudioSession? _session;
  CallMediaState _state = _idle;
  Future<void> _cleanup = Future.value();
  Future<void>? _closing;
  bool _closed = false;

  bool _current(_AudioSession session) =>
      !_closed && !session.cancelled && identical(_session, session) && canConnect();

  void _checkCurrent(_AudioSession session) {
    if (!_current(session)) throw StateError('The audio call connection was cancelled.');
  }

  void _emit(String callId, CallMediaState state) {
    if (_closed || _changes.isClosed) return;
    _state = state;
    _changes.add((callId: callId, state: state));
  }

  @override
  Stream<CallMediaState> states(String callId) async* {
    yield _session?.callId == callId ? _state : _idle;
    yield* _changes.stream.where((change) => change.callId == callId).map((change) => change.state);
  }

  @override
  Future<void> connect(CallSession call) {
    if (_closed) return Future.error(StateError('The audio call service has closed.'));
    if (!canConnect()) return Future.error(StateError('Audio calling requires a signed-in foreground session.'));
    if (call.ended || call.rtc == null) {
      return Future.error(StateError('This call has no authorized media connection.'));
    }
    final current = _session;
    if (current != null) {
      if (current.callId == call.id) return _synchronize(current, call);
      return Future.error(StateError('Another audio call is already connected.'));
    }
    final session = _AudioSession(call.id);
    session.paid = call.paid;
    _session = session;
    _emit(call.id, _idle);
    return session.joining = _join(session, call);
  }

  Future<void> _join(_AudioSession session, CallSession call) async {
    var failed = false;
    try {
      await _cleanup;
      _checkCurrent(session);
      await _permission(session, AppPermission.microphone);
      _checkCurrent(session);
      if (call.kind == CallKind.video && _cameraAllowed(session)) await _permission(session, AppPermission.camera);
      _checkCurrent(session);
      await (_initialization ??= rtc.LiveKitClient.initialize());
      _checkCurrent(session);

      final credentials = call.rtc!;
      final room =
          roomFactory?.call() ??
          rtc.Room(
            roomOptions: const rtc.RoomOptions(
              defaultCameraCaptureOptions: _cameraOptions,
              defaultVideoPublishOptions: rtc.VideoPublishOptions(videoEncoding: _videoEncoding, simulcast: false),
            ),
          );
      session.room = room;
      session.events = room.createListener()..listen((_) => _refresh(session));
      await room.connect(credentials.url, credentials.token);
      _checkCurrent(session);
      if (session.paid) _armDeadline(session, const Duration(seconds: 10));
      if (room.localParticipant?.identity != credentials.identity || room.name != credentials.room) {
        throw StateError('The audio room does not match the authorized call.');
      }
      await room.localParticipant!.setMicrophoneEnabled(true);
      _checkCurrent(session);
      session.mode = call.kind;
      session.version = call.version;
      if (call.kind == CallKind.video && _cameraAllowed(session)) {
        await room.localParticipant!.setCameraEnabled(true, cameraCaptureOptions: _cameraOptions);
        _checkCurrent(session);
        if (!_cameraAllowed(session)) await room.localParticipant!.setCameraEnabled(false);
      }
      session.appliedCameraMode = call.kind;
      await rtc.AudioManager.instance.setSpeakerOutputPreferred(false);
      _checkCurrent(session);
      _refresh(session);
      if (session.paid) {
        session.heartbeat = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_heartbeat(session)));
        unawaited(_heartbeat(session));
      }
    } on Object {
      failed = true;
      rethrow;
    } finally {
      // Cleanup waits for this marker, never the join Future itself. This avoids a
      // cycle when sign-out cancels a connection that is still awaiting the SDK.
      session.settled.complete();
      if (failed || !_current(session)) {
        if (identical(_session, session)) {
          _session = null;
          _emit(session.callId, _idle);
          _cleanup = _closeRoom(session);
        }
        await _closeRoom(session);
      }
    }
  }

  Future<void> _permission(_AudioSession session, AppPermission permission) async {
    _checkCurrent(session);
    var answer = await permissions.status(permission);
    _checkCurrent(session);
    if (answer == PermissionAnswer.denied) answer = await permissions.request(permission);
    _checkCurrent(session);
    if (answer != PermissionAnswer.granted) {
      throw StateError('${permission == AppPermission.camera ? 'Camera' : 'Microphone'} permission is required.');
    }
  }

  Future<void> _synchronize(_AudioSession session, CallSession call) async {
    await session.joining;
    _checkCurrent(session);
    final credentials = call.rtc!;
    if (session.room?.name != credentials.room || session.room?.localParticipant?.identity != credentials.identity) {
      throw StateError('The media credentials do not match the connected call.');
    }
    await _control(call.id, (room) async {
      if (call.version < session.version) return;
      session.version = call.version;
      if (!_cameraAllowed(session) && call.kind == CallKind.video) {
        session.mode = call.kind;
        if (room.localParticipant?.isCameraEnabled() ?? false) await room.localParticipant!.setCameraEnabled(false);
        return;
      }
      session.mode = call.kind;
      if (session.appliedCameraMode == call.kind) return;
      final participant = room.localParticipant;
      if (participant == null) throw StateError('The call participant is not connected.');
      if (call.kind == CallKind.video) {
        await _permission(session, AppPermission.camera);
        _checkCurrent(session);
        if (!_cameraAllowed(session)) return;
        await participant.setCameraEnabled(true, cameraCaptureOptions: _cameraOptions);
        if (!_cameraAllowed(session)) await participant.setCameraEnabled(false);
      } else {
        await participant.setCameraEnabled(false);
      }
      _checkCurrent(session);
      // A server mode is authoritative, but a failed camera transition must remain
      // retryable. Once applied, repeated snapshots preserve a user's camera-off choice.
      session.appliedCameraMode = call.kind;
    });
  }

  void _refresh(_AudioSession session) {
    final room = session.room;
    if (!_current(session) || room == null) return;
    final peers = room.remoteParticipants.values;
    final connected = room.connectionState == rtc.ConnectionState.connected;
    bool weakQuality(rtc.ConnectionQuality? quality) =>
        quality == rtc.ConnectionQuality.poor || quality == rtc.ConnectionQuality.lost;
    final weak =
        weakQuality(room.localParticipant?.connectionQuality) ||
        peers.any((participant) => weakQuality(participant.connectionQuality));
    _emit(
      session.callId,
      CallMediaState(
        muted: !(room.localParticipant?.isMicrophoneEnabled() ?? false),
        cameraOn: room.localParticipant?.isCameraEnabled() ?? false,
        remoteCameraOn: peers.any((peer) => peer.isCameraEnabled()),
        remoteMuted: peers.isNotEmpty && peers.every((peer) => !peer.isMicrophoneEnabled()),
        remoteSpeaking: peers.any((peer) => peer.isSpeaking),
        // LiveKit exposes the confirmed speaker preference. Native audio routing
        // continues to prioritize connected headsets; do not invent Bluetooth detection.
        route: rtc.AudioManager.instance.isSpeakerOutputPreferred ? AudioRoute.speaker : AudioRoute.earpiece,
        quality: !connected || peers.isEmpty
            ? CallLinkQuality.reconnecting
            : weak
            ? CallLinkQuality.weak
            : CallLinkQuality.good,
      ),
    );
  }

  Future<void> _heartbeat(_AudioSession session) async {
    if (!_current(session)) return;
    if (session.reporting) return;
    session.reporting = true;
    try {
      final room = session.room;
      final peers = room?.remoteParticipants.values.toList() ?? [];
      final ready =
          room?.connectionState == rtc.ConnectionState.connected &&
          peers.isNotEmpty &&
          peers.every((p) => p.audioTrackPublications.any((t) => t.subscribed && t.track != null));
      final video =
          ready &&
          (room?.localParticipant?.isCameraEnabled() ?? false) &&
          peers.every((p) => p.videoTrackPublications.any((t) => t.subscribed && t.track != null));
      final requestClock = Stopwatch()..start();
      final response = await reportState?.call(session.callId, ready, video);
      if (!_current(session) || response == null) return;
      if (response['status'] == 'ENDED') {
        await disconnect(session.callId);
        return;
      }
      final billing = response['billing'];
      final serverTime = DateTime.tryParse('${response['server_time']}');
      if (billing is Map && serverTime != null) {
        final control = DateTime.tryParse('${billing['control_until']}');
        final funded = DateTime.tryParse('${billing['funded_until']}');
        final deadline = funded != null && control != null && funded.isBefore(control) ? funded : control;
        if (deadline != null) _armDeadline(session, deadline.difference(serverTime) - requestClock.elapsed);
      }
    } on Object {
      // A missing control acknowledgment never grants more funded media time.
    } finally {
      session.reporting = false;
    }
  }

  void _armDeadline(_AudioSession session, Duration budget) {
    session.deadline?.cancel();
    // A one-shot timer enforces the server lease even while a heartbeat hangs.
    // Monotonic elapsed time prevents wall-clock changes from extending media.
    session.deadline = Timer(budget.isNegative ? Duration.zero : budget, () {
      if (_current(session)) unawaited(disconnect(session.callId));
    });
  }

  _AudioSession _require(String callId) {
    final session = _session;
    if (session == null || !_current(session) || session.callId != callId || session.room == null) {
      throw StateError('This audio call is no longer connected.');
    }
    return session;
  }

  Future<void> _control(String callId, Future<void> Function(rtc.Room room) action) async {
    final session = _require(callId);
    final previous = session.controls;
    final done = Completer<void>();
    session.controls = done.future;
    try {
      await previous;
      _checkCurrent(session);
      await session.settled.future;
      _checkCurrent(session);
      await action(session.room!);
      _checkCurrent(session);
      _refresh(session);
    } finally {
      done.complete();
    }
  }

  @override
  Future<void> setMuted(String callId, {required bool muted}) => _control(callId, (room) async {
    final participant = room.localParticipant;
    if (participant == null) throw StateError('The microphone is not connected.');
    await participant.setMicrophoneEnabled(!muted);
  });

  @override
  Future<void> setSpeaker(String callId, {required bool on}) =>
      _control(callId, (_) => rtc.AudioManager.instance.setSpeakerOutputPreferred(on));

  @override
  Future<void> setCamera(String callId, {required bool on}) => _control(callId, (room) async {
    final session = _require(callId);
    if (session.mode != CallKind.video) throw StateError('The server has not authorized camera video.');
    if (on) await _permission(session, AppPermission.camera);
    if (on && !_cameraAllowed(session)) return;
    _checkCurrent(session);
    await room.localParticipant!.setCameraEnabled(on, cameraCaptureOptions: _cameraOptions);
    if (on && !_cameraAllowed(session)) await room.localParticipant!.setCameraEnabled(false);
    _checkCurrent(session);
    session.appliedCameraMode = session.mode;
  });

  @override
  Future<void> flipCamera(String callId) => _control(callId, (room) async {
    final session = _require(callId);
    if (session.mode != CallKind.video) throw StateError('The server has not authorized camera video.');
    final publication = room.localParticipant?.getTrackPublicationBySource(rtc.TrackSource.camera);
    final track = publication?.track;
    if (publication == null || publication.muted || track is! rtc.LocalVideoTrack) {
      throw StateError('Turn the camera on before switching it.');
    }
    final options = track.currentOptions;
    if (options is! rtc.CameraCaptureOptions) throw StateError('The camera is unavailable.');
    await track.setCameraPosition(
      options.cameraPosition == rtc.CameraPosition.front ? rtc.CameraPosition.back : rtc.CameraPosition.front,
    );
    _checkCurrent(session);
  });

  @override
  Widget? remoteVideo(String callId) {
    final session = _session;
    if (session == null || !_current(session) || session.callId != callId || session.mode != CallKind.video) {
      return null;
    }
    for (final peer in session.room?.remoteParticipants.values ?? <rtc.RemoteParticipant>[]) {
      final publication = peer.getTrackPublicationBySource(rtc.TrackSource.camera);
      final track = publication?.track;
      if (publication != null && !publication.muted && track is rtc.RemoteVideoTrack) {
        return rtc.VideoTrackRenderer(track, fit: rtc.VideoViewFit.cover, mirrorMode: rtc.VideoViewMirrorMode.off);
      }
    }
    return null;
  }

  @override
  Widget? localVideo(String callId) {
    final session = _session;
    if (session == null || !_current(session) || session.callId != callId || session.mode != CallKind.video) {
      return null;
    }
    final publication = session.room?.localParticipant?.getTrackPublicationBySource(rtc.TrackSource.camera);
    final track = publication?.track;
    if (publication == null || publication.muted || track is! rtc.LocalVideoTrack) return null;
    return rtc.VideoTrackRenderer(track, fit: rtc.VideoViewFit.cover, mirrorMode: rtc.VideoViewMirrorMode.auto);
  }

  @override
  Future<void> disconnect([String? callId]) {
    final session = _session;
    if (session == null || (callId != null && session.callId != callId)) return _cleanup;
    session.cancelled = true;
    _session = null;
    _emit(session.callId, _idle);
    return _cleanup = _cleanup.then((_) => _closeRoom(session));
  }

  Future<void> _closeRoom(_AudioSession session) => session.closing ??= _closeRoomOnce(session);

  Future<void> _closeRoomOnce(_AudioSession session) async {
    session.heartbeat?.cancel();
    session.deadline?.cancel();
    session.cancelled = true;
    final room = session.room;
    if (room != null && !session.settled.isCompleted) {
      try {
        await room.disconnect();
      } on Object {
        // Connection cancellation can fail while signaling is still starting.
      }
    }
    await session.settled.future;
    await session.controls;
    try {
      await session.events?.dispose();
    } on Object {
      // Releasing the native room must not depend on event-listener teardown.
    }
    if (room == null) return;
    try {
      await room.disconnect();
    } on Object {
      // Always dispose native tracks even if signaling teardown failed.
    } finally {
      try {
        await room.dispose();
      } on Object {
        // The server also reconciles disconnected media; never retain this room.
      }
    }
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    await disconnect();
    await _changes.close();
  }
}

class _AudioSession {
  _AudioSession(this.callId);

  final String callId;
  final settled = Completer<void>();
  rtc.Room? room;
  rtc.EventsListener<rtc.RoomEvent>? events;
  Future<void>? joining;
  Future<void>? closing;
  Future<void> controls = Future.value();
  bool cancelled = false;
  CallKind mode = CallKind.voice;
  CallKind appliedCameraMode = CallKind.voice;
  int version = -1;
  bool paid = false, reporting = false;
  Timer? heartbeat;
  Timer? deadline;
}
