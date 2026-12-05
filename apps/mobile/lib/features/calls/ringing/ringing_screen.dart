import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/calls/data/call_peer_photo.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_controller.dart';
import 'package:dilki_mobile/features/calls/ringing/ringing_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 17 Outbound Ringing. Route params: `mode` (`video` / `voice`) and either `call` (a call that
/// already rings, from 15 Radar) or `host` (a host to ring, from 16 Host Profile). Opens 19
/// (video) or 20 (voice) once connected, 16 from Back to profile, 30 when the balance is short.
/// Cancel Call and Back cancel the ring and leave.
class RingingScreen extends ConsumerStatefulWidget {
  const RingingScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends ConsumerState<RingingScreen> {
  late final RingingArgs _args = (
    callId: _nonEmpty(widget.params['call']),
    hostId: _nonEmpty(widget.params['host']),
    // The route always names the mode; an unknown value reads as video, the default call.
    kind: CallKind.tryParse(widget.params['mode']) ?? CallKind.video,
  );

  static String? _nonEmpty(String? value) => value == null || value.isEmpty ? null : value;

  @override
  void initState() {
    super.initState();
    ref.listenManual(ringingControllerProvider(_args), (prev, next) {
      if (prev?.phase == next.phase) return;
      final call = next.call;
      switch (next.phase) {
        case RingingPhase.connected when call != null:
        case RingingPhase.connecting when call != null && (call.nonBillable || call.paid):
          context.goScreen(
            call.kind == CallKind.video ? '19' : '20',
            params: {'call': call.id, 'mode': call.kind.wire},
          );
        case RingingPhase.insufficientBalance:
          context.goScreen('30', params: {'from': '17', 'host': ?_hostId, 'mode': _args.kind.wire});
        case RingingPhase.cancelled:
          _leave();
        default:
          break;
      }
    });
  }

  String? get _hostId => ref.read(ringingControllerProvider(_args)).call?.peer.id ?? _args.hostId;

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      _backToProfile();
    }
  }

  void _backToProfile() {
    if (ref.read(ringingControllerProvider(_args)).phase == RingingPhase.blocked) {
      context.goScreen('13');
      return;
    }
    final host = _hostId;
    if (host == null) {
      context.goScreen('13');
    } else {
      context.goScreen('16', params: {'id': host});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(ringingControllerProvider(_args));
    final ctrl = ref.read(ringingControllerProvider(_args).notifier);
    final photo = s.call?.peer.photoUrl;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(ctrl.cancel());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: RingingView(
            kind: s.call?.kind ?? _args.kind,
            phase: s.phase,
            call: s.call,
            // Offline only matters before the call is up; a ring in flight keeps its own state.
            offline: !isOnline(ref) && (s.phase == RingingPhase.placing || s.phase.failed),
            photo: callPeerPhotoImage(ref, photo),
            muted: s.muted,
            speaker: s.speaker,
            onMute: ctrl.toggleMute,
            onCancel: () => unawaited(ctrl.cancel()),
            onSpeaker: ctrl.toggleSpeaker,
            showMediaControls: true,
            languageFallback: (s.call?.matchResult ?? widget.params['match_result']) == 'FALLBACK',
            onBackToProfile: _backToProfile,
          ),
        ),
      ),
    );
  }
}
