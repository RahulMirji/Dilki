import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/call_peer_photo.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_balance_reminders.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/floating_call_view.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:dilki_mobile/features/calls/in_call/video_call_view.dart';
import 'package:dilki_mobile/features/calls/in_call/video_upgrade_widgets.dart';
import 'package:dilki_mobile/features/calls/in_call/voice_call_view.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_controller.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:dilki_mobile/features/calls/moderation/moderation_overlay.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/chat/conversation/in_call_chat_sheet.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _balanceRemindersProvider = Provider.family<CallBalanceReminders, String>((ref, id) {
  ref.watch(chatAccountProvider);
  return CallBalanceReminders();
});

/// 19 Video Call and 20 Voice Call (the call's mode picks the view). Route param `call`
/// (required; missing -> Home 13). When the call ends the screen replaces itself with 23.
/// Back does not leave a running call: it asks for End Call like the button.
class InCallScreen extends ConsumerStatefulWidget {
  const InCallScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<InCallScreen> createState() => _InCallScreenState();
}

class _InCallScreenState extends ConsumerState<InCallScreen> with WidgetsBindingObserver {
  late final String? _callId = switch (widget.params['call']) {
    final id? when id.isNotEmpty => id,
    _ => null,
  };
  bool _sheetOpen = false;
  bool _leaving = false;
  int? _balanceStage;
  bool _balanceScheduled = false;
  FloatingCallPlatform? _floating;

  /// 39 is open above the call: an end of the call waits for it, so the report is not lost.
  bool _reporting = false;
  bool _endedWhileReporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_callId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goScreen('13');
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final id = _callId;
    if (id != null) unawaited(_floating?.screenVisible(id, false));
    super.dispose();
  }

  InCallController get _ctrl => ref.read(inCallControllerProvider(_callId!).notifier);

  void _toEnded() {
    if (_leaving || !mounted || _walletOpen || ModalRoute.of(context)?.isCurrent == false) return;
    // Keep terminal UI out of a pinned/background activity, even when room teardown
    // is slow. Resume opens the summary after the native window has gone away.
    final window = _floating?.window.value;
    if (window?.compact == true ||
        window?.inPip == true ||
        {
          AppLifecycleState.inactive,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.detached,
        }.contains(WidgetsBinding.instance.lifecycleState)) {
      return;
    }
    _leaving = true;
    context.goScreen('23', params: {'call': _callId!});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted && state == AppLifecycleState.resumed && _callId != null) {
      final call = ref.read(inCallControllerProvider(_callId));
      if (call is InCallLive && call.ended && !_reporting && call.moderation != ModerationLevel.terminated) {
        // Request a frame: post-frame callbacks alone do not wake an idle/hidden UI.
        setState(() {});
      }
    }
  }

  bool _walletOpen = false;
  Future<void> _openWallet(String screen, Map<String, String> params) async {
    if (_walletOpen) return;
    _walletOpen = true;
    try {
      await context.pushScreen(screen, params: params);
    } finally {
      _walletOpen = false;
      if (mounted) {
        final call = ref.read(inCallControllerProvider(_callId!));
        if (call is InCallLive && call.ended) _toEnded();
      }
    }
  }

  Future<void> _openTopUp() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final l = AppLocalizations.of(context);
    await showDilkiSheet<void>(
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
                if (mounted) {
                  unawaited(_openWallet('48', {'order': added.orderId, 'celebrate': '1'}));
                }
              },
              onSeeAll: () {
                Navigator.of(sheetContext).pop();
                unawaited(_openWallet('30', const {'from': '22'}));
              },
            ),
            LowBalanceUnavailable() => DilkiSheet(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DilkiButton(
                      label: l.storeRetry,
                      onPressed: () => unawaited(ref.read(lowBalanceControllerProvider.notifier).load()),
                    ),
                    LinkRow(
                      label: l.lowBalanceSeeAll,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_openWallet('30', const {'from': '22'}));
                      },
                    ),
                  ],
                ),
              ),
            ),
            LowBalanceLoading() => const DilkiSheet(
              child: SizedBox(
                height: 200,
                child: Center(child: DilkiSpinner(color: AppColors.blue)),
              ),
            ),
          };
        },
      ),
    );
    _sheetOpen = false;
    if (mounted && !_walletOpen) {
      final call = ref.read(inCallControllerProvider(_callId!));
      if (call is InCallLive && call.ended) _toEnded();
    }
  }

  void _toast(String message, {LucideGlyph glyph = LucideGlyph.checkCircle}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: glyph),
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

  Future<void> _openSafety() => showDilkiSheet<void>(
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

  Future<void> _openChat() async {
    if (_sheetOpen || _callId == null) return;
    final state = ref.read(inCallControllerProvider(_callId));
    if (state is! InCallLive || state.ended || state.ending) return;
    setState(() => _sheetOpen = true);
    try {
      await showDilkiSheet<void>(
        context,
        builder: (_) => InCallChatSheet(
          peerId: state.call.peer.id,
          name: state.call.peer.name,
          viewerIsHost: state.call.role == CallRole.host,
        ),
      );
    } finally {
      if (mounted) setState(() => _sheetOpen = false);
    }
  }

  Future<void> _minimizePreview() async {
    final state = ref.read(inCallControllerProvider(_callId!));
    final floating = _floating;
    final l = AppLocalizations.of(context);
    final media = ref.read(callMediaProvider);
    if (state is! InCallLive ||
        state.ended ||
        state.ending ||
        state.call.status != CallStatus.active ||
        floating == null ||
        media is! BackgroundCallMedia ||
        !media.readyFor(state.call.id)) {
      _toast(l.inCallBackgroundUnavailable);
      return;
    }
    final accepted = await floating.minimize(state.call.id, video: state.call.kind == CallKind.video);
    if (mounted && !accepted) _toast(l.callFloatingUnavailable);
  }

  Future<void> _openReactions() => showDilkiSheet<void>(context, builder: (_) => const CallReactionsSheet());

  @override
  Widget build(BuildContext context) {
    final id = _callId;
    if (id == null) return const DilkiBackground(child: SizedBox.expand());
    final l = AppLocalizations.of(context);
    final provider = inCallControllerProvider(id);
    final state = ref.watch(provider);
    final platform = ref.watch(androidBackgroundCallsProvider) ? ref.watch(callPlatformProvider) : null;
    final FloatingCallPlatform? floating = platform is FloatingCallPlatform ? platform as FloatingCallPlatform : null;
    _floating = floating;
    final screenVisible =
        state is InCallLive && !state.ended && !state.ending && !_reporting && TickerMode.valuesOf(context).enabled;
    // Non-opaque sheets leave video visible. An opaque route turns off its
    // underlying TickerMode. Separately disarm PiP while a modal owns the controls.
    final allowPip = !_sheetOpen && ModalRoute.of(context)?.isCurrent == true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(floating?.screenVisible(id, screenVisible, allowPip: allowPip));
    });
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

    Widget layout(CallWindowState? window) {
      final compact = window?.callId == id && window!.compact;
      if (state is InCallLive) _scheduleBalanceWarning(state, compact || window?.inPip == true);
      if (state is InCallLive && state.ended && !_reporting && state.moderation != ModerationLevel.terminated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _toEnded();
        });
      }
      final Widget body = compact && state is InCallLive && state.ended
          ? const ColoredBox(key: Key('call-terminal-compact'), color: AppColors.navy)
          : compact && state is InCallLive
          ? FloatingCallView(
              name: state.call.peer.name,
              remoteVideo: ref.read(callMediaProvider).remoteVideo(id),
              localVideo: state.media.cameraOn ? ref.read(callMediaProvider).localVideo(id) : null,
              photo: callPeerPhotoImage(ref, state.call.peer.photoUrl),
            )
          : switch (state) {
              InCallLoading() => DilkiBackground(
                child: Center(
                  child: Semantics(
                    label: l.inCallLoading,
                    liveRegion: true,
                    child: const DilkiSpinner(color: AppColors.blue),
                  ),
                ),
              ),
              InCallFailed(:final failure) => DilkiBackground(
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: FailureStateCard(
                        title: l.inCallLoadFailedTitle,
                        failure: failure,
                        online: isOnline(ref),
                        onRetry: () => unawaited(_ctrl.load()),
                        retryLabel: l.inCallRetry,
                        onBack: () {
                          unawaited(_ctrl.end());
                          _toEnded();
                        },
                        backLabel: l.inCallLeave,
                      ),
                    ),
                  ),
                ),
              ),
              final InCallLive s => _live(s),
            };

      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: state is InCallLive && state.call.kind == CallKind.video
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _balanceStage != null) {
              setState(() => _balanceStage = null);
              return;
            }
            if (!didPop && state is InCallLive && !state.ended) unawaited(_ctrl.end());
          },
          child: Scaffold(resizeToAvoidBottomInset: false, backgroundColor: AppColors.cream, body: body),
        ),
      );
    }

    return floating == null
        ? layout(null)
        : ValueListenableBuilder<CallWindowState>(
            valueListenable: floating.window,
            builder: (_, window, _) => layout(window),
          );
  }

  void _scheduleBalanceWarning(InCallLive call, bool compact) {
    if (_balanceScheduled ||
        compact ||
        _sheetOpen ||
        _walletOpen ||
        _reporting ||
        ModalRoute.of(context)?.isCurrent == false ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.inactive ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.hidden ||
        call.ended ||
        call.ending ||
        !call.call.paid ||
        call.hostSide ||
        call.media.quality == CallLinkQuality.reconnecting ||
        call.call.status != CallStatus.active ||
        call.moderation != null ||
        call.videoOffer != null) {
      return;
    }
    final seconds = call.billing?.secondsLeft;
    if (seconds == null || seconds <= 0) return;
    _balanceScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _balanceScheduled = false;
      if (!mounted || _callId == null || ModalRoute.of(context)?.isCurrent == false) return;
      final current = ref.read(inCallControllerProvider(_callId));
      if (current is! InCallLive ||
          current.ended ||
          current.ending ||
          !current.call.paid ||
          current.hostSide ||
          current.media.quality == CallLinkQuality.reconnecting ||
          current.call.status != CallStatus.active ||
          current.moderation != null ||
          current.videoOffer != null ||
          _sheetOpen ||
          _walletOpen ||
          _reporting ||
          !BackgroundCallMedia.visible ||
          _floating?.window.value.compact == true ||
          _floating?.window.value.inPip == true) {
        return;
      }
      final remaining = current.billing?.secondsLeft;
      if (remaining == null || remaining <= 0) return;
      final stage = ref.read(_balanceRemindersProvider(_callId)).next(remaining);
      if (stage != null) {
        setState(() => _balanceStage = stage);
      } else if (_balanceStage != null && remaining > _balanceStage!) {
        setState(() => _balanceStage = null);
      }
    });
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
      case InCallNoticeKind.backgroundUnavailable:
        _toast(l.inCallBackgroundUnavailable, glyph: LucideGlyph.cloudOff);
    }
  }

  /// The pending request sits above the dock; its video action stays in the dock.
  Widget? _upgrade(InCallLive s) {
    if (!s.showsRequestVideo) return null;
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
    return null;
  }

  Widget _live(InCallLive s) {
    final peer = s.call.peer;
    final timer = _timer(s.elapsed);
    final billing = s.billing;
    final low = billing?.low ?? false;
    final grace = billing?.graceSeconds;
    final media = ref.read(callMediaProvider);
    final photo = callPeerPhotoImage(ref, peer.photoUrl);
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
            connecting: s.call.status == CallStatus.connecting,
            nonBillable: s.call.nonBillable,
            reducedMotion: MediaQuery.disableAnimationsOf(context),
            graceSeconds: grace,
            lowBalance: low,
            ending: s.ending,
            upgrade: _upgrade(s),
            onVideo: s.canRequestVideoAt(ref.read(clockProvider)()) ? () => unawaited(_ctrl.requestVideo()) : null,
            onMore: () => unawaited(_openSafety()),
            onMinimize: _minimizePreview,
            onChat: () => unawaited(_openChat()),
            onEmojis: () => unawaited(_openReactions()),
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
            onMinimize: _minimizePreview,
            onMute: () => unawaited(_ctrl.toggleMute()),
            onCamera: () => unawaited(_ctrl.toggleCamera()),
            onSpeaker: () => unawaited(_ctrl.toggleSpeaker()),
            onEnd: () => unawaited(_ctrl.end()),
            onChat: () => unawaited(_openChat()),
            onFlip: () => unawaited(_ctrl.flipCamera()),
            onAddDiamonds: () => unawaited(_openTopUp()),
            onDismissWeak: _ctrl.keepVideo,
          );
    final offer = s.videoOffer;
    final seconds = s.billing?.secondsLeft;
    final balanceWarning =
        _balanceStage != null &&
        seconds != null &&
        seconds > 0 &&
        seconds <= _balanceStage! &&
        !s.ended &&
        !s.ending &&
        s.call.paid &&
        s.media.quality != CallLinkQuality.reconnecting &&
        !s.hostSide;
    if (moderation == null && offer == null && !balanceWarning) return view;
    return Stack(
      fit: StackFit.expand,
      children: [
        view,
        if (balanceWarning && moderation == null && offer == null) ...[
          ModalBarrier(
            color: AppColors.scrim,
            dismissible: true,
            onDismiss: () => setState(() => _balanceStage = null),
          ),
          DilkiDialog(
            key: const Key('call-balance-reminder'),
            title: AppLocalizations.of(context).callBalanceWarningTitle,
            body: seconds >= 60
                ? AppLocalizations.of(context).callBalanceWarningMinutes(seconds ~/ 60, seconds % 60)
                : AppLocalizations.of(context).callBalanceWarningSeconds(seconds),
            icon: LucideGlyph.gem,
            actions: [
              DilkiButton(
                label: AppLocalizations.of(context).callBalanceAddNow,
                onPressed: () {
                  setState(() => _balanceStage = null);
                  unawaited(_openTopUp());
                },
              ),
              DilkiButton(
                label: AppLocalizations.of(context).paymentCompactContinueCall,
                kind: DilkiButtonKind.ghost,
                onPressed: () => setState(() => _balanceStage = null),
              ),
            ],
          ),
        ],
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
