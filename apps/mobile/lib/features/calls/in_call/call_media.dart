import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the media link is doing.
enum CallLinkQuality { good, weak, reconnecting }

/// Where the call's audio plays.
enum AudioRoute { earpiece, speaker, bluetooth }

/// What the media layer reports during a call. Every field is a fact from the device or the
/// media session, never a guess by the UI.
@immutable
class CallMediaState {
  const CallMediaState({
    this.muted = false,
    this.cameraOn = true,
    this.remoteCameraOn = true,
    this.remoteMuted = false,
    this.route = AudioRoute.earpiece,
    this.quality = CallLinkQuality.good,
    this.ownFaceVisible = true,
    this.remoteFaceVisible = true,
    this.screenRecording = false,
  });

  final bool muted;
  final bool cameraOn;
  final bool remoteCameraOn;
  final bool remoteMuted;
  final AudioRoute route;
  final CallLinkQuality quality;

  /// The face detector sees a face in this user's camera; when false the other side sees a blur.
  final bool ownFaceVisible;

  /// A face is visible in the other side's camera; when false their video is blurred here.
  final bool remoteFaceVisible;
  final bool screenRecording;

  CallMediaState copyWith({
    bool? muted,
    bool? cameraOn,
    bool? remoteCameraOn,
    bool? remoteMuted,
    AudioRoute? route,
    CallLinkQuality? quality,
    bool? ownFaceVisible,
    bool? remoteFaceVisible,
    bool? screenRecording,
  }) => CallMediaState(
    muted: muted ?? this.muted,
    cameraOn: cameraOn ?? this.cameraOn,
    remoteCameraOn: remoteCameraOn ?? this.remoteCameraOn,
    remoteMuted: remoteMuted ?? this.remoteMuted,
    route: route ?? this.route,
    quality: quality ?? this.quality,
    ownFaceVisible: ownFaceVisible ?? this.ownFaceVisible,
    remoteFaceVisible: remoteFaceVisible ?? this.remoteFaceVisible,
    screenRecording: screenRecording ?? this.screenRecording,
  );
}

/// The media session of a call (audio, camera, the remote track, face detection). The RTC
/// implementation is wired in with the media SDK; until then [NoCallMedia] keeps the controls
/// working locally so the screens can be used and tested.
abstract interface class CallMedia {
  /// The current state, then every change.
  Stream<CallMediaState> states(String callId);

  Future<void> setMuted(String callId, {required bool muted});

  Future<void> setCamera(String callId, {required bool on});

  Future<void> flipCamera(String callId);

  /// Turns the loudspeaker on or off (Bluetooth stays when connected).
  Future<void> setSpeaker(String callId, {required bool on});

  /// Drops the video tracks and continues audio only (19 weak connection).
  Future<void> audioOnly(String callId);

  /// The remote video, or null while there is none (the screen shows the peer's photo).
  Widget? remoteVideo(String callId);

  /// This user's camera preview, or null.
  Widget? localVideo(String callId);
}

class NoCallMedia implements CallMedia {
  NoCallMedia();

  var _state = const CallMediaState();
  final _changes = StreamController<CallMediaState>.broadcast();

  void _set(CallMediaState s) {
    _state = s;
    _changes.add(s);
  }

  @override
  Stream<CallMediaState> states(String callId) async* {
    yield _state;
    yield* _changes.stream;
  }

  @override
  Future<void> setMuted(String callId, {required bool muted}) async => _set(_state.copyWith(muted: muted));

  @override
  Future<void> setCamera(String callId, {required bool on}) async => _set(_state.copyWith(cameraOn: on));

  @override
  Future<void> flipCamera(String callId) async {}

  @override
  Future<void> setSpeaker(String callId, {required bool on}) async =>
      _set(_state.copyWith(route: on ? AudioRoute.speaker : AudioRoute.earpiece));

  @override
  Future<void> audioOnly(String callId) async => _set(_state.copyWith(cameraOn: false, quality: CallLinkQuality.good));

  @override
  Widget? remoteVideo(String callId) => null;

  @override
  Widget? localVideo(String callId) => null;

  Future<void> close() => _changes.close();
}

final callMediaProvider = Provider<CallMedia>((ref) {
  final media = NoCallMedia();
  ref.onDispose(media.close);
  return media;
});
