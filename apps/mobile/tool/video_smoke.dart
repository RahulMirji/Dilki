// Owner-run native media proof. Scoped synthetic-room credentials are supplied
// through an ignored defines file; this does not create product accounts or calls.
import 'dart:async';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/livekit_call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/video_call_view.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

const _url = String.fromEnvironment('DILKI_VIDEO_SMOKE_URL');
const _token = String.fromEnvironment('DILKI_VIDEO_SMOKE_TOKEN');
const _room = String.fromEnvironment('DILKI_VIDEO_SMOKE_ROOM');
const _identity = String.fromEnvironment('DILKI_VIDEO_SMOKE_IDENTITY');
const _callId = 'native-video-smoke';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DILKI_RTC_SMOKE');
  const flavor = String.fromEnvironment('DILKI_FLAVOR');
  final uri = Uri.tryParse(_url);
  final configured =
      uri != null &&
      {'ws', 'wss'}.contains(uri.scheme) &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      _token.isNotEmpty &&
      _room.isNotEmpty &&
      _identity.isNotEmpty;
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: kReleaseMode || !enabled || flavor != 'dev' || !configured
          ? const Scaffold(body: Center(child: Text('Video proof requires an explicit configured dev build.')))
          : const _VideoSmoke(),
    ),
  );
}

class _VideoSmoke extends StatefulWidget {
  const _VideoSmoke();

  @override
  State<_VideoSmoke> createState() => _VideoSmokeState();
}

class _VideoSmokeState extends State<_VideoSmoke> with WidgetsBindingObserver {
  late final LivekitCallMedia _media;
  StreamSubscription<CallMediaState>? _subscription;
  final _stopped = Completer<void>();
  var _state = const CallMediaState(cameraOn: false, remoteCameraOn: false, muted: true);
  var _status = 'VIDEO_SMOKE starting';
  var _active = true;
  var _disposed = false;
  var _finished = false;
  var _weakDismissed = false;
  var _cameraConsent = true;
  Future<void>? _shutdown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _media = LivekitCallMedia(
      permissions: const SystemPermissions(),
      canPublishCamera: (_) => _cameraConsent,
      canConnect: () => mounted && _active && !_disposed && !_stopped.isCompleted,
    );
    _subscription = _media.states(_callId).listen((state) {
      if (mounted && !_disposed) setState(() => _state = state);
    });
    unawaited(Future.microtask(_run));
  }

  CallSession _snapshot(CallKind kind) => CallSession(
    id: _callId,
    kind: kind,
    status: CallStatus.active,
    role: CallRole.user,
    nonBillable: true,
    version: kind == CallKind.voice ? 1 : 2,
    peer: const CallPeer(id: 'synthetic-peer', name: 'Local video peer'),
    ringTimeout: const Duration(seconds: 30),
    rtc: const CallRtcCredentials(url: _url, token: _token, identity: _identity, room: _room),
  );

  void _checkRunning() {
    if (!mounted || _disposed || !_active || _stopped.isCompleted) {
      throw StateError('Native media proof stopped.');
    }
  }

  void _report(String status) {
    // Report fixed milestones only. Native exception messages may contain URLs
    // or credentials and must never be included in this tool's logs or UI.
    debugPrint('VIDEO_SMOKE $status');
    if (mounted && !_disposed) setState(() => _status = 'VIDEO_SMOKE $status');
  }

  Future<void> _pause(Duration duration) async {
    await Future.any([Future<void>.delayed(duration), _stopped.future]);
    _checkRunning();
  }

  Future<void> _until(bool Function() condition, {Duration limit = const Duration(seconds: 25)}) async {
    final deadline = DateTime.now().add(limit);
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) throw TimeoutException('Native media milestone timed out.');
      await _pause(const Duration(milliseconds: 150));
    }
    _checkRunning();
  }

  Future<void> _run() async {
    try {
      await _media.connect(_snapshot(CallKind.voice));
      _checkRunning();
      _report('joined_voice');
      // The owner observes the microphone publication, then updates this
      // participant's server-side camera grant before the same-room switch.
      await _pause(const Duration(seconds: 12));
      _cameraConsent = false;
      await _media.connect(_snapshot(CallKind.video));
      await _pause(const Duration(seconds: 1));
      await _media.connect(_snapshot(CallKind.video));
      if (_state.cameraOn || _media.localVideo(_callId) != null) throw StateError('Withdrawal reopened camera.');
      _report('withdrawal_prevented_camera');
      _cameraConsent = true;
      await _media.setCamera(_callId, on: true);
      await _until(
        () =>
            _state.cameraOn &&
            _state.remoteCameraOn &&
            _media.localVideo(_callId) != null &&
            _media.remoteVideo(_callId) != null,
      );
      _report('joined_video local=true remote=true');
      await _pause(const Duration(seconds: 5));

      await _media.setCamera(_callId, on: false);
      await _until(() => !_state.cameraOn);
      await _media.connect(_snapshot(CallKind.video));
      await _pause(const Duration(seconds: 1));
      if (_state.cameraOn || _media.localVideo(_callId) != null) {
        throw StateError('A repeated snapshot reopened the camera.');
      }
      _report('camera_off_preserved');

      await _media.setCamera(_callId, on: true);
      await _until(() => _state.cameraOn && _media.localVideo(_callId) != null);
      await _media.flipCamera(_callId);
      _checkRunning();
      _report('camera_on_and_flipped');
      await _pause(const Duration(seconds: 5));

      await _media.disconnect(_callId);
      await _until(() => !_state.cameraOn && _state.muted);
      if (_media.localVideo(_callId) != null || _media.remoteVideo(_callId) != null) {
        throw StateError('Media renderer remained after disconnect.');
      }
      _finished = true;
      _report('PASS');
    } on Object catch (error) {
      if (!_disposed && !_stopped.isCompleted) {
        _finished = true;
        _report('FAIL ${error.runtimeType}');
      }
      await _stopMedia();
    }
  }

  Future<void> _stopMedia() => _shutdown ??= _shutdownOnce();

  Future<void> _shutdownOnce() async {
    if (!_stopped.isCompleted) _stopped.complete();
    await _media.disconnect();
    await _media.close();
  }

  Future<void> _control(Future<void> Function() action) async {
    if (_finished || !_active) return;
    try {
      await action();
    } on Object catch (error) {
      _report('control_failed ${error.runtimeType}');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden || state == AppLifecycleState.detached) {
      _active = false;
      _finished = true;
      _report('STOPPED lifecycle');
      unawaited(_stopMedia());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _active = false;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    unawaited(_stopMedia());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        VideoCallView(
          name: 'Local video peer',
          verified: false,
          timer: 'Native media proof',
          rate: null,
          media: _state,
          remotePhoto: null,
          remoteAvatar: null,
          localPhoto: null,
          localInitial: 'M',
          remoteVideo: _media.remoteVideo(_callId),
          localVideo: _media.localVideo(_callId),
          center: _state.quality == CallLinkQuality.reconnecting
              ? VideoCenter.reconnecting
              : _state.quality == CallLinkQuality.weak && !_weakDismissed
              ? VideoCenter.weak
              : VideoCenter.none,
          onMute: () => unawaited(_control(() => _media.setMuted(_callId, muted: !_state.muted))),
          onCamera: () => unawaited(_control(() => _media.setCamera(_callId, on: !_state.cameraOn))),
          onSpeaker: () =>
              unawaited(_control(() => _media.setSpeaker(_callId, on: _state.route != AudioRoute.speaker))),
          onEnd: () {
            _finished = true;
            _report('STOPPED owner');
            unawaited(_stopMedia());
          },
          onFlip: () => unawaited(_control(() => _media.flipCamera(_callId))),
          onShield: () {},
          onChat: () {},
          onAddDiamonds: () {},
          onDismissWeak: () => setState(() => _weakDismissed = true),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 148, left: 16, right: 16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(_status, style: const TextStyle(color: AppColors.navy, fontSize: 12)),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
