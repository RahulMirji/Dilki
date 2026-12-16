import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/livekit_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dio/dio.dart';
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
    this.remoteSpeaking = false,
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
  final bool remoteSpeaking;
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
    bool? remoteSpeaking,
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
    remoteSpeaking: remoteSpeaking ?? this.remoteSpeaking,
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

  /// The remote video, or null while there is none (the screen shows the peer's photo).
  Widget? remoteVideo(String callId);

  /// This user's camera preview, or null.
  Widget? localVideo(String callId);
}

/// A provider-owned media connection. Route changes do not end the room.
abstract interface class ManagedCallMedia implements CallMedia {
  Future<void> connect(CallSession call);

  /// With an ID, disconnects only that call; an old response cannot end a newer room.
  Future<void> disconnect([String? callId]);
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
  Widget? remoteVideo(String callId) => null;

  @override
  Widget? localVideo(String callId) => null;

  Future<void> close() => _changes.close();
}

/// Local withdrawal is retained across call routes. A late host acceptance cannot reopen the camera.
final callCameraConsentProvider = Provider<Map<String, bool>>((ref) => {});
final callVideoWithdrawalsProvider = Provider<Map<String, String>>((ref) => {});

final callMediaProvider = Provider<CallMedia>((ref) {
  final environment = ref.watch(appEnvironmentProvider);
  if (environment.voiceCalls && environment.flavor == 'dev') {
    final account = ref.watch(chatAccountProvider);
    final background = ref.watch(androidBackgroundCallsProvider);
    final platform = background ? ref.watch(callPlatformProvider) : null;
    BackgroundCallMedia? lifetime;
    final media = LivekitCallMedia(
      permissions: ref.watch(devicePermissionsProvider),
      reportState: (id, ready, video) async {
        final response = await ref
            .read(dioProvider)
            .post<Object?>(
              '/calls/$id/media-state',
              data: {'ready': ready, 'video_ready': video},
              options: Options(extra: {'expectedAccountId': ?account}),
            );
        final body = response.data;
        if (body is Map && body['call'] is Map) return Map<String, Object?>.from(body['call'] as Map);
        return null;
      },
      canPublishCamera: (id) =>
          ref.read(callCameraConsentProvider)[id] != false &&
          (!background || (lifetime?.cameraVisible ?? BackgroundCallMedia.visible)),
      canConnect: () =>
          ref.read(sessionProvider) != null &&
          (lifetime?.backgroundReady == true ||
              !{
                AppLifecycleState.paused,
                AppLifecycleState.hidden,
                AppLifecycleState.detached,
              }.contains(WidgetsBinding.instance.lifecycleState)),
    );
    ref.listen(sessionProvider, (_, next) {
      if (next == null) unawaited(lifetime?.disconnect() ?? media.disconnect());
    });
    ref.onDispose(media.close);
    if (platform != null) {
      lifetime = BackgroundCallMedia(
        media: media,
        platform: platform,
        permissions: ref.watch(devicePermissionsProvider),
      );
      ref.onDispose(lifetime.close);
      return lifetime;
    }
    return media;
  }
  final media = NoCallMedia();
  ref.onDispose(media.close);
  return media;
});
