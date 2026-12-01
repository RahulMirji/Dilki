import 'dart:async';

import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/calls/data/call_peer_photo.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_controller.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_countdown.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_view.dart';
import 'package:dilki_mobile/features/calls/platform/call_push.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 18 Incoming Call (host side). Route param: `call` (the id from the `call.incoming` event or
/// push). Accept opens 19 (video) or 20 (voice) with `call` and `mode`; Decline
/// leaves (back, or 24 Dashboard); Auto-Declined offers Back to dashboard (24).
class IncomingScreen extends StatelessWidget {
  const IncomingScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) {
    final callId = params['call'];
    // Without a call id nothing can ring: leave to the dashboard.
    if (callId == null || callId.isEmpty) return const _NoCall();
    return _IncomingCall(key: ValueKey(callId), callId: callId);
  }
}

class _NoCall extends StatefulWidget {
  const _NoCall();

  @override
  State<_NoCall> createState() => _NoCallState();
}

class _NoCallState extends State<_NoCall> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goScreen('24');
    });
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: AppColors.navy);
}

class _IncomingCall extends ConsumerStatefulWidget {
  const _IncomingCall({super.key, required this.callId});

  final String callId;

  @override
  ConsumerState<_IncomingCall> createState() => _IncomingCallState();
}

class _IncomingCallState extends ConsumerState<_IncomingCall> {
  CallPushPresentation? _presentation;
  String get _callId => widget.callId;

  @override
  void initState() {
    super.initState();
    if (ref.read(callPushEnabledProvider)) {
      final platform = ref.read(callPushPlatformProvider);
      if (platform is CallPushPresentation) _presentation = platform as CallPushPresentation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_presentation?.incomingScreen(_callId, visible: true).catchError((Object _) {}));
      });
    }
    ref.listenManual(incomingControllerProvider(_callId), (prev, next) {
      switch (next) {
        case IncomingAccepted(:final call):
          context.goScreen(
            call.kind == CallKind.video ? '19' : '20',
            params: {'call': call.id, 'mode': call.kind.wire},
          );
        case IncomingDeclined() || IncomingGone():
          _leave();
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    unawaited(_presentation?.incomingScreen(_callId, visible: false).catchError((Object _) {}));
    super.dispose();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('24');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(incomingControllerProvider(_callId));
    final ctrl = ref.read(incomingControllerProvider(_callId).notifier);
    final Widget body;
    switch (s) {
      case IncomingLoading() || IncomingGone() || IncomingDeclined() || IncomingAccepted():
        body = const ColoredBox(
          color: AppColors.cream,
          child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 14)),
        );
      case IncomingMissed(:final call):
        body = _view(
          l,
          call,
          missed: true,
          accepting: false,
          failed: false,
          countdown: const SizedBox.shrink(),
          attention: false,
          ctrl: ctrl,
        );
      case IncomingRinging(:final call, :final deadline, :final accepting, :final failed, :final blocked):
        final view = _view(
          l,
          call,
          missed: false,
          accepting: accepting,
          failed: failed,
          countdown: IncomingCountdown(deadline: deadline, total: call.ringTimeout, onLightBackground: true),
          attention: blocked == null,
          ctrl: ctrl,
        );
        body = blocked == null
            ? view
            : Stack(
                fit: StackFit.expand,
                children: [
                  view,
                  ColoredBox(color: AppColors.scrim),
                  PermissionOffDialog(
                    permission: blocked,
                    onOpenSettings: () => unawaited(ctrl.openSettings()),
                    onNotNow: ctrl.dismissPermission,
                  ),
                ],
              );
    }
    return PopScope(
      // The call keeps ringing; a back gesture is not a decision.
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(resizeToAvoidBottomInset: false, backgroundColor: AppColors.cream, body: body),
      ),
    );
  }

  Widget _view(
    AppLocalizations l,
    CallSession call, {
    required bool missed,
    required bool accepting,
    required bool failed,
    required Widget countdown,
    required bool attention,
    required IncomingController ctrl,
  }) {
    final photo = call.peer.photoUrl;
    final badge = call.peer.rechargedBadge;
    return IncomingView(
      call: call,
      photo: callPeerPhotoImage(ref, photo),
      missed: missed,
      accepting: accepting,
      failed: failed,
      attention: attention,
      countdown: countdown,
      recharged: badge == null ? null : l.incomingRecharged(badge),
      onMessage: () => context.pushScreen('27', params: {'peer': call.peer.id}),
      onDecline: () => unawaited(ctrl.decline()),
      onAccept: () => unawaited(ctrl.accept()),
      onBackToDashboard: () => context.goScreen('24'),
    );
  }
}
