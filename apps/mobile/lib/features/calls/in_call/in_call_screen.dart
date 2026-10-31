import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_routes.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';
import 'package:frndu_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:frndu_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:frndu_mobile/features/calls/in_call/video_call_view.dart';
import 'package:frndu_mobile/features/calls/in_call/video_upgrade_widgets.dart';
import 'package:frndu_mobile/features/calls/in_call/voice_call_view.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_controller.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:frndu_mobile/features/calls/moderation/moderation_overlay.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/buttons/link_row.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/center_state.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

/// 19 Video Call and 20 Voice Call (the call's mode picks the view). Route param `call`
/// (required; missing -> Home 13). When the call ends the screen replaces itself with 23.
/// Back does not leave a running call: it asks for End Call like the button.
class InCallScreen extends ConsumerStatefulWidget {
  const InCallScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<InCallScreen> createState() => _InCallScreenState();
}

class _InCallScreenState extends ConsumerState<InCallScreen> {
  late final String? _callId = switch (widget.params['call']) {
    final id? when id.isNotEmpty => id,
    _ => null,
  };
  final _chat = TextEditingController();
  final _messages = <InCallMessage>[];
  bool _sheetOpen = false;
  bool _leaving = false;

  /// 39 is open above the call: an end of the call waits for it, so the report is not lost.
  bool _reporting = false;
  bool _endedWhileReporting = false;

  @override
  void initState() {
    super.initState();
    if (_callId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goScreen('13');
      });
    }
  }

  @override
  void dispose() {
    _chat.dispose();
    super.dispose();
  }

  InCallController get _ctrl => ref.read(inCallControllerProvider(_callId!).notifier);

  void _toEnded() {
    if (_leaving || !mounted) return;
    _leaving = true;
    context.goScreen('23', params: {'call': _callId!});
  }

  Future<void> _openTopUp() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final l = AppLocalizations.of(context);
    await showFrnduSheet<void>(
      context,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final s = ref.watch(lowBalanceControllerProvider);
          final call = ref.watch(inCallControllerProvider(_callId!));
          final minutes = call is InCallLive ? call.billing?.minutesLeft ?? 0 : 0;
          return switch (s) {
            LowBalanceReady(:final bundles, :final purchasing, :final failed) => LowBalanceSheet(
              bundles: bundles,
              minutesLeft: minutes,
              purchasing: purchasing,
              failed: failed,
              onBundle: (b) async {
                final added = await ref.read(lowBalanceControllerProvider.notifier).buy(b);
                if (added == null || !sheetContext.mounted) return;
                Navigator.of(sheetContext).pop();
                if (mounted) _toast(l.lowBalanceAdded('${added.diamonds}'));
              },
              onSeeAll: () {
                Navigator.of(sheetContext).pop();
                unawaited(context.pushScreen('30', params: const {'from': '22'}));
              },
            ),
            LowBalanceUnavailable() => FrnduSheet(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FrnduButton(
                      label: l.storeRetry,
                      onPressed: () => unawaited(ref.read(lowBalanceControllerProvider.notifier).load()),
                    ),
                    LinkRow(
                      label: l.lowBalanceSeeAll,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(context.pushScreen('30', params: const {'from': '22'}));
                      },
                    ),
                  ],
                ),
              ),
            ),
            LowBalanceLoading() => const FrnduSheet(
              child: SizedBox(
                height: 200,
                child: Center(child: FrnduSpinner(color: AppColors.blue)),
              ),
            ),
          };
        },
      ),
    );
    _sheetOpen = false;
  }

  void _toast(String message, {LucideGlyph glyph = LucideGlyph.checkCircle}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: FrnduToast(message: message, glyph: glyph),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  /// 39 above the call. A filed report blocks the person, so the call ends (`POST /calls/{id}/end`)
  /// and the app goes home, as 39's Done does elsewhere. Closed without a report: the call goes
  /// on, or, if it ended meanwhile, 23 opens now.
  Future<void> _report() async {
    if (_reporting) return;
    _reporting = true;
    final filed = await context.pushScreen<bool>('39', params: {'call': _callId!});
    _reporting = false;
    if (!mounted) return;
    if (filed == true) {
      _leaving = true;
      final s = ref.read(inCallControllerProvider(_callId));
      if (s is InCallLive && !s.ended) await _ctrl.end();
      if (mounted) context.goScreen(isApprovedHostOrNull(ref.read(sessionProvider)) ? '24' : '13');
    } else if (_endedWhileReporting) {
      _toEnded();
    }
  }

  Future<void> _openSafety() => showFrnduSheet<void>(
    context,
    builder: (sheetContext) => SafetySheet(
      onReport: () {
        Navigator.of(sheetContext).pop();
        unawaited(_report());
      },
      onTips: () {
        Navigator.of(sheetContext).pop();
        unawaited(context.pushScreen('59'));
      },
    ),
  );

  Future<void> _openChat(String name) => showFrnduSheet<void>(
    context,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheet) => InCallChatDrawer(
        name: name,
        messages: List.unmodifiable(_messages),
        controller: _chat,
        onSend: (text) {
          final t = text.trim();
          if (t.isEmpty) return;
          setSheet(() => _messages.add(InCallMessage(text: t, mine: true)));
          _chat.clear();
        },
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final id = _callId;
    if (id == null) return const ColoredBox(color: AppColors.navy);
    final l = AppLocalizations.of(context);
    final provider = inCallControllerProvider(id);
    final state = ref.watch(provider);
    ref.listen(provider, (prev, next) {
      final notice = next is InCallLive ? next.notice : null;
      if (notice != null && (prev is! InCallLive || !identical(prev.notice, notice))) {
        _onNotice(notice, (next as InCallLive).call.peer.name);
      }
      if (next is InCallLive && next.ended && next.moderation != ModerationLevel.terminated) {
        if (_reporting) {
          _endedWhileReporting = true;
        } else {
          _toEnded();
        }
      }
    });

    final Widget body = switch (state) {
      InCallLoading() => ColoredBox(
        color: AppColors.navy,
        child: Center(
          child: Semantics(
            label: l.inCallLoading,
            liveRegion: true,
            child: const FrnduSpinner(color: AppColors.white),
          ),
        ),
      ),
      InCallFailed() => FrnduBackground(
        child: CenterState(
          glyph: LucideGlyph.cloudOff,
          title: l.inCallLoadFailedTitle,
          body: l.inCallLoadFailedBody,
          actions: [
            FrnduButton(label: l.inCallRetry, onPressed: () => unawaited(_ctrl.load())),
            LinkRow(label: l.inCallLeave, onTap: _toEnded),
          ],
        ),
      ),
      final InCallLive s => _live(s),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: state is InCallLive && state.call.kind == CallKind.voice
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && state is InCallLive && !state.ended) unawaited(_ctrl.end());
        },
        child: Scaffold(resizeToAvoidBottomInset: false, backgroundColor: AppColors.navy, body: body),
      ),
    );
  }

  void _onNotice(InCallNotice notice, String name) {
    final l = AppLocalizations.of(context);
    switch (notice.kind) {
      case InCallNoticeKind.videoNeedsDiamonds:
        unawaited(_openTopUp());
      case InCallNoticeKind.videoDeclined:
        _toast(l.videoDeclinedToast, glyph: LucideGlyph.videoOff);
      case InCallNoticeKind.videoTimedOut:
        _toast(l.videoTimedOutToast(name), glyph: LucideGlyph.videoOff);
      case InCallNoticeKind.videoStarted:
        _toast(l.videoStartedToast, glyph: LucideGlyph.video);
      case InCallNoticeKind.videoCooldown:
        _toast(l.videoCooldownToast, glyph: LucideGlyph.videoOff);
      case InCallNoticeKind.videoLimit:
        _toast(l.videoLimitToast, glyph: LucideGlyph.videoOff);
      case InCallNoticeKind.videoWithdrawn:
        _toast(l.videoWithdrawnToast(name), glyph: LucideGlyph.videoOff);
      case InCallNoticeKind.videoFailed:
        _toast(l.videoFailedToast, glyph: LucideGlyph.cloudOff);
    }
  }

  /// 20 Request Video, or the 20.1 card while the request waits; null for the host and video calls.
  Widget? _upgrade(InCallLive s) {
    if (!s.showsRequestVideo) return null;
    final l = AppLocalizations.of(context);
    final ask = s.videoAsk;
    if (ask != null) {
      return VideoAskCard(
        name: s.call.peer.name,
        videoRate: ask.videoRate,
        deadline: ask.sending ? null : ask.deadline,
        total: InCallController.videoRing,
        onCancel: () => unawaited(_ctrl.cancelVideoRequest()),
      );
    }
    final now = ref.read(clockProvider)();
    final until = s.videoCooldownUntil;
    final wait = until == null ? 0 : (until.difference(now).inMilliseconds / 1000).ceil();
    return RequestVideoPill(
      label: wait > 0 ? l.videoRequestWait(wait) : l.videoRequest,
      onPressed: s.canRequestVideoAt(now) ? () => unawaited(_ctrl.requestVideo()) : null,
    );
  }

  Widget _live(InCallLive s) {
    final peer = s.call.peer;
    final timer = _timer(s.elapsed);
    final billing = s.billing;
    final low = billing?.low ?? false;
    final grace = billing?.graceSeconds;
    final media = ref.read(callMediaProvider);
    final photo = switch (peer.photoUrl) {
      final url? => NetworkImage(url),
      null => null,
    };
    final moderation = s.moderation;
    final view = s.call.kind == CallKind.voice
        ? VoiceCallView(
            name: peer.name,
            verified: peer.verified,
            timer: timer,
            rate: s.call.ratePerMinute,
            media: s.media,
            photo: photo,
            reconnecting: s.media.quality == CallLinkQuality.reconnecting,
            reducedMotion: MediaQuery.disableAnimationsOf(context),
            graceSeconds: grace,
            lowBalance: low,
            ending: s.ending,
            upgrade: _upgrade(s),
            onMute: () => unawaited(_ctrl.toggleMute()),
            onEnd: () => unawaited(_ctrl.end()),
            onSpeaker: () => unawaited(_ctrl.toggleSpeaker()),
            onAddDiamonds: () => unawaited(_openTopUp()),
          )
        : VideoCallView(
            name: peer.name,
            verified: peer.verified,
            timer: timer,
            rate: s.call.ratePerMinute,
            media: s.media,
            remotePhoto: photo,
            remoteAvatar: photo,
            localPhoto: null,
            localInitial: null,
            remoteVideo: media.remoteVideo(s.call.id),
            localVideo: media.localVideo(s.call.id),
            center: switch (s.media.quality) {
              CallLinkQuality.reconnecting => VideoCenter.reconnecting,
              CallLinkQuality.weak when !s.weakDismissed => VideoCenter.weak,
              _ => VideoCenter.none,
            },
            graceSeconds: grace,
            lowBalance: low,
            ending: s.ending,
            onShield: () => unawaited(_openSafety()),
            onMute: () => unawaited(_ctrl.toggleMute()),
            onCamera: () => unawaited(_ctrl.toggleCamera()),
            onEnd: () => unawaited(_ctrl.end()),
            onChat: () => unawaited(_openChat(peer.name)),
            onFlip: () => unawaited(_ctrl.flipCamera()),
            onAddDiamonds: () => unawaited(_openTopUp()),
            onSwitchAudio: () => unawaited(_ctrl.audioOnly()),
            onKeepVideo: _ctrl.keepVideo,
          );
    final offer = s.videoOffer;
    if (moderation == null && offer == null) return view;
    return Stack(
      fit: StackFit.expand,
      children: [
        view,
        if (offer != null && moderation == null)
          VideoOfferModal(
            name: peer.name,
            videoRate: offer.upgrade.videoRatePerMinute,
            netPerMinute: offer.upgrade.hostNetPerMinute,
            deadline: offer.deadline,
            total: InCallController.videoRing,
            answering: offer.answering,
            cameraBlocked: offer.cameraBlocked,
            onAccept: () => unawaited(_ctrl.acceptVideo()),
            onDecline: () => unawaited(_ctrl.declineVideo()),
            onOpenSettings: () => unawaited(_ctrl.openCameraSettings()),
          ),
        if (moderation != null)
          ModerationOverlay(level: moderation, onUnderstand: _ctrl.acknowledgeModeration, onOk: _toEnded),
      ],
    );
  }

  static String _timer(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sec = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$sec' : '$m:$sec';
  }
}
