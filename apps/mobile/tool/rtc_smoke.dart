// Owner-run local RTC probe, built with a separate development application ID.
// This entry point is independent of account, wallet and product call flows.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as rtc;
import 'package:permission_handler/permission_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DILKI_RTC_SMOKE');
  const flavor = String.fromEnvironment('DILKI_FLAVOR');
  if (kReleaseMode || !enabled || flavor != 'dev') {
    runApp(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('RTC check requires an explicit dev build.'))),
      ),
    );
    return;
  }
  await rtc.LiveKitClient.initialize();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: RtcSmokeScreen()));
}

class RtcSmokeScreen extends StatefulWidget {
  const RtcSmokeScreen({super.key});

  @override
  State<RtcSmokeScreen> createState() => _RtcSmokeScreenState();
}

class _RtcSmokeScreenState extends State<RtcSmokeScreen> {
  final _code = TextEditingController();
  final _address = TextEditingController(text: const String.fromEnvironment('DILKI_VOICE_SMOKE_URL'));
  final _http = Dio(
    BaseOptions(connectTimeout: const Duration(seconds: 5), receiveTimeout: const Duration(seconds: 10)),
  );
  rtc.Room? _room;
  bool _busy = false;
  bool _muted = false;
  bool _speaker = true;
  String _message = 'Use a different pairing code on each phone. Both phones must use the same Wi-Fi.';
  String? _identity;
  int _operation = 0;

  @override
  void dispose() {
    _operation++;
    final room = _room;
    _room = null;
    if (room != null) {
      room.removeListener(_refresh);
      unawaited(_disposeRoom(room));
    }
    _http.close(force: true);
    _code.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _disposeRoom(rtc.Room room) async {
    try {
      await room.disconnect();
    } on Object {
      // Disposal must still release the native room after a network failure.
    } finally {
      await room.dispose();
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Uri _server() {
    final uri = Uri.parse(_address.text.trim());
    final bytes = uri.host.split('.').map(int.tryParse).toList();
    final private =
        bytes.length == 4 &&
        bytes.every((v) => v != null && v >= 0 && v <= 255) &&
        (bytes[0] == 10 ||
            bytes[0] == 127 ||
            (bytes[0] == 192 && bytes[1] == 168) ||
            (bytes[0] == 172 && bytes[1]! >= 16 && bytes[1]! <= 31));
    if (uri.scheme != 'http' ||
        !private ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('Use the local private-IP HTTP probe address.');
    }
    return uri;
  }

  Future<void> _join() async {
    if (_busy || _room != null) return;
    final operation = ++_operation;
    setState(() {
      _busy = true;
      _message = 'Requesting microphone access…';
    });
    rtc.Room? pending;
    try {
      final server = _server();
      if (_code.text.trim().isEmpty) throw const FormatException('Enter the pairing code for this phone.');
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        throw const FormatException('Microphone access is required. Allow it in app settings.');
      }
      if (!mounted || operation != _operation) return;
      setState(() {
        _message = 'Getting a scoped test-room token…';
      });
      final response = await _http.post<Object?>(
        server.resolve('/join').toString(),
        options: Options(headers: {'Authorization': 'Bearer ${_code.text.trim()}'}),
      );
      final data = response.data;
      if (data is! Map<String, dynamic> ||
          data['url'] is! String ||
          data['token'] is! String ||
          data['identity'] is! String) {
        throw const FormatException('The probe returned an invalid room response.');
      }
      if (!mounted || operation != _operation) return;
      pending = rtc.Room();
      await pending.connect(data['url'] as String, data['token'] as String);
      await pending.localParticipant?.setMicrophoneEnabled(true);
      await rtc.AudioManager.instance.setSpeakerOutputPreferred(true);
      if (!mounted || operation != _operation) return;
      _room = pending;
      pending.addListener(_refresh);
      pending = null;
      setState(() {
        _identity = data['identity'] as String;
        _muted = false;
        _speaker = true;
        _message =
            'Audio is live. Speak and confirm the other phone can hear you. Use separate rooms or headphones to avoid feedback.';
      });
    } on DioException catch (error) {
      if (mounted) {
        setState(() {
          _message = switch (error.response?.statusCode) {
            401 => 'Pairing code is incorrect.',
            410 => 'This test has ended. Ask Rahul to restart the probe.',
            429 => 'Too many attempts. Wait one minute.',
            _ => 'Cannot reach the probe. Check Wi-Fi, server address and whether the probe is running.',
          };
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _message = error.message;
        });
      }
    } on Object catch (error) {
      // The owner tool needs a useful failure reason, but must not expose join tokens.
      final diagnostic = error
          .toString()
          .split('\n')
          .first
          .replaceAll(RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'), '[redacted]');
      debugPrint('RTC probe join failed: $diagnostic');
      if (mounted) {
        setState(() {
          _message = 'RTC connection failed: $diagnostic';
        });
      }
    } finally {
      if (pending != null) await _disposeRoom(pending);
      if (mounted && operation == _operation) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    final room = _room;
    if (room == null) return;
    ++_operation;
    room.removeListener(_refresh);
    setState(() {
      _room = null;
      _busy = true;
    });
    await _disposeRoom(room);
    if (mounted) {
      setState(() {
        _busy = false;
        _message = 'Disconnected. You can join again while the pairing code is valid.';
      });
    }
  }

  Future<void> _control(Future<void> Function() action) async {
    if (_busy || _room == null) return;
    setState(() {
      _busy = true;
    });
    try {
      await action();
    } on Object {
      if (mounted) {
        setState(() {
          _message = 'The audio control failed. Disconnect and reconnect if needed.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final peers = room?.remoteParticipants.values.toList() ?? <rtc.RemoteParticipant>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Dilki RTC Check')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Local voice network test', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Temporary two-phone room. No account login, purchases or wallet changes.'),
            const SizedBox(height: 20),
            TextField(
              controller: _address,
              enabled: room == null && !_busy,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Probe address'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              enabled: room == null && !_busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Pairing code'),
            ),
            const SizedBox(height: 20),
            Text(_message),
            const SizedBox(height: 12),
            if (_busy) const LinearProgressIndicator(),
            if (room != null) ...[
              Text('You: $_identity'),
              Text('Connection: ${room.connectionState.name}'),
              Text('Other phones: ${peers.length}'),
              for (final peer in peers)
                Text(
                  '${peer.identity}: ${peer.audioTrackPublications.where((track) => track.subscribed).length} subscribed audio track(s)',
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy || room != null ? null : () => unawaited(_join()),
              child: const Text('Join voice test'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _busy || room == null
                  ? null
                  : () => unawaited(
                      _control(() async {
                        final muted = !_muted;
                        await _room?.localParticipant?.setMicrophoneEnabled(!muted);
                        if (mounted) {
                          setState(() {
                            _muted = muted;
                          });
                        }
                      }),
                    ),
              child: Text(_muted ? 'Unmute microphone' : 'Mute microphone'),
            ),
            OutlinedButton(
              onPressed: _busy || room == null
                  ? null
                  : () => unawaited(
                      _control(() async {
                        final speaker = !_speaker;
                        await rtc.AudioManager.instance.setSpeakerOutputPreferred(speaker);
                        if (mounted) {
                          setState(() {
                            _speaker = speaker;
                          });
                        }
                      }),
                    ),
              child: Text(_speaker ? 'Use earpiece' : 'Use loudspeaker'),
            ),
            OutlinedButton(
              onPressed: _busy || room == null ? null : () => unawaited(_leave()),
              child: const Text('Disconnect'),
            ),
          ],
        ),
      ),
    );
  }
}
