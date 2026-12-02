import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

class NativeCallAction {
  const NativeCallAction(this.callId, this.action, {this.muted});

  final String callId;
  final String action;
  final bool? muted;
}

@immutable
class CallWindowState {
  const CallWindowState({this.callId, this.compact = false, this.inPip = false, this.cameraVisible = true});
  final String? callId;
  final bool compact;
  final bool inPip;
  final bool cameraVisible;
}

/// Optional presentation capability. The lifetime owner remains the same call/room.
abstract interface class FloatingCallPlatform {
  ValueListenable<CallWindowState> get window;
  Future<void> mediaState(String callId, {required bool active, required bool video, required bool cameraOn});
  Future<void> screenVisible(String callId, bool visible, {bool allowPip = true});
  Future<bool> minimize(String callId, {required bool video});
}

/// Native lifetime is an acknowledgement, not permission to join another call.
abstract interface class CallPlatform {
  Stream<NativeCallAction> get actions;
  bool readyFor(String callId);
  Future<bool> start(CallSession call);
  Future<void> update(String callId, {required bool muted});
  Future<void> stop([String? callId]);
}

class AndroidCallPlatform implements CallPlatform, FloatingCallPlatform {
  AndroidCallPlatform({required this.labels, MethodChannel? channel})
    : channel = channel ?? const MethodChannel('in.dilki.mobile/calls') {
    this.channel.setMethodCallHandler(_receive);
  }

  final Map<String, String> Function(CallKind kind) labels;
  final MethodChannel channel;
  final _actions = StreamController<NativeCallAction>.broadcast();
  ({String callId, String lease})? _current;
  bool _ready = false;
  bool _closed = false;
  final _window = ValueNotifier(const CallWindowState());
  ({String callId, bool visible, bool allowPip})? _screen;
  ({String callId, bool active, bool video, bool cameraOn})? _media;
  bool? _muted;
  @override
  ValueListenable<CallWindowState> get window => _window;

  @override
  Stream<NativeCallAction> get actions => _actions.stream;

  @override
  bool readyFor(String callId) => !_closed && _ready && _current?.callId == callId;

  Future<void> _receive(MethodCall method) async {
    if (_closed || method.arguments is! Map) return;
    final data = method.arguments as Map;
    final current = _current;
    if (current == null || data['callId'] != current.callId || data['lease'] != current.lease) return;
    if (method.method == 'presentation') {
      if (data['compact'] is! bool || data['pip'] is! bool || data['cameraVisible'] is! bool) return;
      final previous = _window.value;
      if (previous.callId != current.callId ||
          previous.compact != data['compact'] ||
          previous.inPip != data['pip'] ||
          previous.cameraVisible != data['cameraVisible']) {
        _window.value = CallWindowState(
          callId: current.callId,
          compact: data['compact'] as bool,
          inPip: data['pip'] as bool,
          cameraVisible: data['cameraVisible'] as bool,
        );
      }
      return;
    }
    if (method.method != 'action') return;
    final action = data['action'];
    if (action != 'end' && action != 'mute' && action != 'return' && action != 'stopped') return;
    if (action == 'mute' && data['muted'] is! bool) return;
    if (action == 'stopped') {
      _ready = false;
      _window.value = const CallWindowState();
    }
    _actions.add(NativeCallAction(current.callId, action as String, muted: data['muted'] as bool?));
  }

  @override
  Future<bool> start(CallSession call) async {
    if (_closed || call.ended || call.rtc == null || call.status == CallStatus.ringing) return false;
    if (_current?.callId == call.id) return _ready;
    if (_current != null) throw StateError('Another call owns the native lifetime.');
    final current = (callId: call.id, lease: const Uuid().v4());
    _current = current;
    _window.value = CallWindowState(callId: call.id);
    try {
      final ready = await channel
          .invokeMethod<bool>('start', {
            'callId': call.id,
            'lease': current.lease,
            'peerName': call.peer.name,
            'video': call.kind == CallKind.video,
            ...labels(call.kind),
          })
          .timeout(const Duration(seconds: 7));
      if (_closed || _current != current) return false;
      _ready = ready == true;
    } on Object {
      // A failed service retains the existing foreground-only calling path.
      if (_current == current) _ready = false;
    }
    if (_closed || _current != current) return false;
    if (!_ready && _current == current) {
      await stop(call.id);
    }
    return readyFor(call.id);
  }

  @override
  Future<void> update(String callId, {required bool muted}) async {
    final current = _current;
    if (!readyFor(callId) || current == null) return;
    if (_muted == muted) return;
    _muted = muted;
    try {
      await channel.invokeMethod<void>('update', {'callId': callId, 'lease': current.lease, 'muted': muted});
    } on Object {
      // Lifecycle failure is reported separately; a notification refresh cannot end audio.
      if (_current == current) _muted = null;
    }
  }

  @override
  Future<void> stop([String? callId]) async {
    final current = _current;
    if (current == null || (callId != null && current.callId != callId)) return;
    _current = null;
    _ready = false;
    _screen = null;
    _media = null;
    _muted = null;
    _window.value = const CallWindowState();
    try {
      await channel.invokeMethod<void>('stop', {'callId': current.callId, 'lease': current.lease});
    } on Object {
      // The native service also stops when its owning engine/process is gone.
    }
  }

  @override
  Future<void> mediaState(String callId, {required bool active, required bool video, required bool cameraOn}) async {
    final current = _current;
    if (!readyFor(callId) || current == null) return;
    final next = (callId: callId, active: active, video: video, cameraOn: cameraOn);
    if (_media == next) return;
    _media = next;
    try {
      await channel.invokeMethod<void>('mediaState', {
        'callId': callId,
        'lease': current.lease,
        'active': active,
        'video': video,
        'cameraOn': cameraOn,
      });
    } on Object {
      /* A failed presentation update must not interrupt audio. */
      if (_media == next) _media = null;
    }
  }

  @override
  Future<void> screenVisible(String callId, bool visible, {bool allowPip = true}) async {
    final current = _current;
    if (!readyFor(callId) || current == null) return;
    final next = (callId: callId, visible: visible, allowPip: allowPip);
    if (_screen == next) return;
    _screen = next;
    try {
      await channel.invokeMethod<void>('screen', {
        'callId': callId,
        'lease': current.lease,
        'visible': visible,
        'allowPip': allowPip,
      });
    } on Object {
      if (_screen == next) _screen = null;
    }
  }

  @override
  Future<bool> minimize(String callId, {required bool video}) async {
    final current = _current;
    if (!readyFor(callId) || current == null) return false;
    try {
      final accepted = await channel.invokeMethod<bool>('minimize', {
        'callId': callId,
        'lease': current.lease,
        'video': video,
      });
      return accepted == true && _current == current && _ready && !_closed;
    } on Object {
      return false;
    }
  }

  Future<void> close() async {
    _closed = true;
    await stop();
    channel.setMethodCallHandler(null);
    await _actions.close();
    _window.dispose();
  }
}

final androidBackgroundCallsProvider = Provider<bool>((ref) {
  final env = ref.watch(appEnvironmentProvider);
  return env.voiceCalls &&
      env.flavor == 'dev' &&
      env.backgroundCalls &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;
});

final callPlatformProvider = Provider<CallPlatform>((ref) {
  final platform = AndroidCallPlatform(
    labels: (kind) {
      final l = lookupAppLocalizations(ref.read(localeControllerProvider));
      return {
        'callLabel': kind == CallKind.video ? l.callHistoryVideoCall : l.callHistoryVoiceCall,
        'muteLabel': l.inCallMute,
        'unmuteLabel': l.inCallUnmute,
        'endLabel': l.inCallEndCall,
      };
    },
  );
  ref.onDispose(platform.close);
  return platform;
});
