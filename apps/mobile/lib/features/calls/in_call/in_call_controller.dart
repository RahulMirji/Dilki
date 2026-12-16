import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class InCallState {
  const InCallState();
}

class InCallLoading extends InCallState {
  const InCallLoading();
}

class InCallFailed extends InCallState {
  const InCallFailed(this.failure);

  final AppFailure failure;
}

/// The caller's request to switch the voice call to video, while it waits (20.1).
class VideoAsk {
  const VideoAsk({required this.videoRate, this.upgrade, this.deadline});

  /// Diamonds per minute of video ("Video: 80/min").
  final int? videoRate;

  /// The server's request; null while `POST /calls/{id}/upgrade-video` is in flight.
  final VideoUpgrade? upgrade;

  /// When the host's 15 s to answer run out.
  final DateTime? deadline;

  bool get sending => upgrade == null;
}

/// The caller asked the host to switch to video (18.1), until the host answers.
class VideoOffer {
  const VideoOffer({required this.upgrade, required this.deadline, this.answering = false, this.cameraBlocked = false});

  final VideoUpgrade upgrade;

  /// When the 15 s to answer run out (an unanswered offer is declined).
  final DateTime deadline;

  /// Accept is checking the camera or waiting for the server.
  final bool answering;

  /// Accept found the camera not allowed: 18.1 asks for it in the system settings.
  final bool cameraBlocked;

  VideoOffer copyWith({bool? answering, bool? cameraBlocked}) => VideoOffer(
    upgrade: upgrade,
    deadline: deadline,
    answering: answering ?? this.answering,
    cameraBlocked: cameraBlocked ?? this.cameraBlocked,
  );
}

/// Something the call screen says once (a toast, or 22 for [videoNeedsDiamonds]).
enum InCallNoticeKind {
  /// The host declined (or their Video Mode is off): "Host prefers voice only".
  videoDeclined,

  /// The host did not answer in time.
  videoTimedOut,

  /// The call is a video call now (accepted).
  videoStarted,

  /// The balance is under a minute of video: 22 opens instead of the request.
  videoNeedsDiamonds,

  /// Asked too soon after a decline.
  videoCooldown,

  /// All 3 requests of the call are used.
  videoLimit,

  /// The caller cancelled before the host answered (host side).
  videoWithdrawn,

  /// A request or an answer could not be sent.
  videoFailed,

  /// The Android service could not start; the call requires a visible app.
  backgroundUnavailable,
}

/// One [InCallNoticeKind]; a new object every time, so the same kind twice shows twice.
class InCallNotice {
  InCallNotice(this.kind);

  final InCallNoticeKind kind;
}

class InCallLive extends InCallState {
  const InCallLive({
    required this.call,
    required this.elapsed,
    this.media = const CallMediaState(),
    this.billing,
    this.moderation,
    this.ending = false,
    this.ended = false,
    this.weakDismissed = false,
    this.videoAsk,
    this.videoOffer,
    this.videoCooldownUntil,
    this.videoRequestsLeft,
    this.notice,
  });

  final CallSession call;

  /// Time since media went up (the call timer).
  final Duration elapsed;
  final CallMediaState media;

  /// The latest `call.billing`; null until the first one (the banner stays hidden).
  final CallBilling? billing;

  /// A moderation warning shown over the call (38), until the user acknowledges it.
  final ModerationLevel? moderation;
  final bool ending;

  /// The call is over (hung up here, by the other side, or by the server): the screen opens 23.
  final bool ended;

  /// "Keep video" on the weak-connection card hides it until the link recovers.
  final bool weakDismissed;

  /// The caller's request for video while it waits (20.1).
  final VideoAsk? videoAsk;

  /// The caller's request for video on the host's side (18.1).
  final VideoOffer? videoOffer;

  /// After a decline or a timeout, Request Video waits until then (60 s).
  final DateTime? videoCooldownUntil;

  /// Requests left on this call, once the server said; 0 hides nothing but disables the button.
  final int? videoRequestsLeft;

  /// The latest one-off message for the screen.
  final InCallNotice? notice;

  /// This side earns rather than pays: the host (`rate_per_minute` is absent for hosts).
  bool get hostSide => call.role == CallRole.host || (call.role == null && call.ratePerMinute == null);

  /// 20 shows Request Video: the caller of a running voice call.
  bool get showsRequestVideo => !ended && call.canRequestVideo && !hostSide;

  /// Request Video can be tapped at [now]: no request waiting, no cooldown, requests left.
  bool canRequestVideoAt(DateTime now) {
    final until = videoCooldownUntil;
    return showsRequestVideo &&
        !ending &&
        videoAsk == null &&
        videoRequestsLeft != 0 &&
        (until == null || !now.isBefore(until));
  }

  InCallLive copyWith({
    CallSession? call,
    Duration? elapsed,
    CallMediaState? media,
    CallBilling? billing,
    bool clearBilling = false,
    ModerationLevel? Function()? moderation,
    bool? ending,
    bool? ended,
    bool? weakDismissed,
    VideoAsk? Function()? videoAsk,
    VideoOffer? Function()? videoOffer,
    DateTime? videoCooldownUntil,
    int? videoRequestsLeft,
    InCallNotice? notice,
  }) => InCallLive(
    call: call ?? this.call,
    elapsed: elapsed ?? this.elapsed,
    media: media ?? this.media,
    billing: clearBilling ? null : billing ?? this.billing,
    moderation: moderation == null ? this.moderation : moderation(),
    ending: ending ?? this.ending,
    ended: ended ?? this.ended,
    weakDismissed: weakDismissed ?? this.weakDismissed,
    videoAsk: videoAsk == null ? this.videoAsk : videoAsk(),
    videoOffer: videoOffer == null ? this.videoOffer : videoOffer(),
    videoCooldownUntil: videoCooldownUntil ?? this.videoCooldownUntil,
    videoRequestsLeft: videoRequestsLeft ?? this.videoRequestsLeft,
    notice: notice ?? this.notice,
  );
}

/// How often a voice call reads `GET /calls/{id}` for video requests and their answers, until
/// the realtime socket delivers `call.upgrade_request` / `call.upgrade_answered` (Phase 6).
final videoUpgradePollProvider = Provider<Duration>((ref) => const Duration(seconds: 2));

/// 19 Video Call and 20 Voice Call: the running call, its timer, the media controls, billing
/// and moderation events, hanging up, and switching a voice call to video (20.1 on the caller's
/// side, 18.1 on the host's).
class InCallController extends Notifier<InCallState> {
  InCallController(this.callId);

  final String callId;

  /// The host's 15 s to answer a request, when the server does not say.
  static const videoRing = Duration(seconds: 15);

  /// Request Video waits this long after a decline or a timeout.
  static const videoCooldown = Duration(seconds: 60);

  /// The caller gives up on an answer this long after the host's time ran out.
  static const _answerGrace = Duration(seconds: 3);

  Timer? _tick;
  Timer? _poll;
  bool _polling = false;
  bool _videoSyncFailed = false;
  void Function()? _releaseLifetime;
  int _loadGeneration = 0;
  CallSession? _joiningCall;
  int? _fundedSeconds;
  final _fundedClock = Stopwatch();

  /// Requests this host answered here: a poll that still shows one pending does not reopen 18.1.
  final _answered = <String>{};
  StreamSubscription<CallEvent>? _events;
  StreamSubscription<CallMediaState>? _media;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  CallMedia get _mediaSession => ref.read(callMediaProvider);

  @override
  InCallState build() {
    ref.onDispose(_stop);
    unawaited(Future.microtask(load));
    return const InCallLoading();
  }

  void _stop() {
    _tick?.cancel();
    _tick = null;
    _poll?.cancel();
    _poll = null;
    unawaited(_events?.cancel());
    unawaited(_media?.cancel());
    _events = null;
    _media = null;
    _releaseLifetime?.call();
    _releaseLifetime = null;
  }

  DateTime _now() => ref.read(clockProvider)();

  Future<void> load() async {
    _stop();
    final generation = ++_loadGeneration;
    state = const InCallLoading();
    try {
      final call = await _repo.get(callId);
      if (!ref.mounted || generation != _loadGeneration) return;
      if (call.ended) {
        if (call.nonBillable || call.paid) {
          ref.read(callDismissalsProvider)[callId] = call.endReason ?? CallEndReason.other;
        }
        await _disconnectMedia();
        state = InCallLive(call: call, elapsed: Duration.zero, ended: true);
        return;
      }
      _joiningCall = call;
      await _connectMedia(call);
      if (!ref.mounted || generation != _loadGeneration) return;
      final media = _mediaSession;
      state = InCallLive(
        call: call,
        elapsed: _elapsed(call),
        billing: _billingFor(call),
        notice: media is BackgroundCallMedia && !media.readyFor(call.id)
            ? InCallNotice(InCallNoticeKind.backgroundUnavailable)
            : null,
      );
      final upgrade = call.upgrade;
      if (upgrade != null && upgrade.pending && call.kind == CallKind.voice) {
        final live = state as InCallLive;
        if (live.hostSide) {
          _applyOffer(live, upgrade);
        } else {
          state = live.copyWith(
            videoAsk: () => VideoAsk(
              videoRate: upgrade.videoRatePerMinute,
              upgrade: upgrade,
              deadline: _now().add(upgrade.expiresIn ?? videoRing),
            ),
            videoRequestsLeft: upgrade.requestsLeft,
          );
        }
      }
      _follow();
    } on Object catch (e) {
      if (!ref.mounted || generation != _loadGeneration) return;
      await _disconnectMedia();
      _stop();
      // A peer can hang up while native permission/signaling work is in flight. Recover
      // that authoritative terminal state rather than presenting a failed connection.
      if (ref.mounted && _mediaSession is ManagedCallMedia) {
        try {
          final latest = await _repo.get(callId);
          if (!ref.mounted) return;
          if (latest.ended) {
            ref.read(callDismissalsProvider)[callId] = latest.endReason ?? CallEndReason.other;
            state = InCallLive(
              call: latest,
              elapsed: Duration(seconds: latest.durationSeconds),
              ended: true,
            );
            return;
          }
        } on Object {
          /* The normal retry view handles unavailable recovery. */
        }
      }
      // A failed local join is retryable while the server's connection deadline
      // remains open. Explicit leave/background and authoritative end still dismiss it.
      if (ref.mounted) state = InCallFailed(AppFailure.from(e));
    }
  }

  Future<void> _connectMedia(CallSession call) async {
    final media = _mediaSession;
    if (media is ManagedCallMedia && (call.nonBillable || call.paid) && call.rtc != null && !call.ended) {
      if (ref.read(callDismissalsProvider).containsKey(call.id)) {
        throw const ApiFailure(status: 409, code: 'CALL_ALREADY_ENDED');
      }
      if (media is BackgroundCallMedia && _releaseLifetime == null) {
        _releaseLifetime = ref.keepAlive().close;
      }
      await media.connect(call);
      if (!ref.mounted) await media.disconnect(callId);
    }
  }

  Future<void> _disconnectMedia() async {
    if (!ref.mounted) return;
    final media = _mediaSession;
    if (media is ManagedCallMedia) await media.disconnect(callId);
  }

  Duration _elapsed(CallSession call) {
    final started = call.startedAt;
    if (started == null) return Duration.zero;
    final d = _now().difference(started);
    return d.isNegative ? Duration.zero : d;
  }

  void _follow() {
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = state;
      if (!ref.mounted || s is! InCallLive || s.ended) return;
      final seconds = _fundedSeconds;
      final remaining = seconds == null ? null : (seconds - _fundedClock.elapsed.inSeconds).clamp(0, seconds);
      final billing = s.billing;
      state = s.copyWith(
        elapsed: _elapsed(s.call),
        billing: billing == null || remaining == null
            ? null
            : CallBilling(
                callId,
                balance: billing.balance,
                minutesLeft: remaining ~/ 60,
                secondsLeft: remaining,
                graceSeconds: remaining <= 60 ? remaining : null,
              ),
      );
      _checkVideoDeadlines();
    });
    _poll = Timer.periodic(ref.read(videoUpgradePollProvider), (_) => unawaited(_pollCall()));
    _events = ref.read(callEventsProvider).of(callId).listen(_onEvent);
    _media = _mediaSession.states(callId).listen((m) {
      final s = state;
      if (!ref.mounted || s is! InCallLive) return;
      final recovered = m.quality == CallLinkQuality.good;
      state = s.copyWith(media: m, weakDismissed: recovered ? false : s.weakDismissed);
    });
  }

  void _onEvent(CallEvent event) {
    final s = state;
    if (!ref.mounted || s is! InCallLive || s.ended) return;
    switch (event) {
      case CallBilling():
        state = s.copyWith(billing: event);
      case ModerationWarning(:final level):
        if (level == ModerationLevel.terminated) {
          unawaited(_disconnectMedia());
          _stop();
          state = s.copyWith(moderation: () => level, ended: true);
        } else {
          state = s.copyWith(moderation: () => level);
        }
      case CallEnded(:final reason):
        if (s.call.nonBillable || s.call.paid) ref.read(callDismissalsProvider)[callId] = reason;
        unawaited(_disconnectMedia());
        _stop();
        state = s.copyWith(ended: true);
      case CallUpgradeChanged(:final upgrade):
        _applyUpgrade(upgrade);
      case CallIncoming() || CallAccepted():
        break;
    }
  }

  // ---- Switching a voice call to video ---------------------------------------------------

  /// A voice call reads itself while someone waits for an answer: the caller for the host's
  /// (20.1), the host for a request (18.1).
  Future<void> _pollCall() async {
    final s = state;
    if (_polling || !ref.mounted || s is! InCallLive || s.ended) return;
    if (!s.call.nonBillable && !s.call.paid && !s.hostSide && !(s.videoAsk?.upgrade?.pending ?? false)) return;
    _polling = true;
    try {
      final call = await _repo.get(callId);
      if (!ref.mounted) return;
      final current = state;
      if (current is! InCallLive || current.ending || current.ended) return;
      if (call.version < current.call.version) return;
      var withdrawn = ref.read(callVideoWithdrawalsProvider)[callId];
      // An uncertain request response may hide a committed server request. Withdraw it
      // after recovery instead of treating a later acceptance as renewed camera consent.
      if (call.upgrade?.pending == true &&
          current.videoAsk == null &&
          !current.hostSide &&
          ref.read(callCameraConsentProvider)[callId] == false) {
        withdrawn = call.upgrade!.id;
        ref.read(callVideoWithdrawalsProvider)[callId] = withdrawn;
      }
      if (call.upgrade?.pending == true && call.upgrade!.id == withdrawn) {
        try {
          await _repo.cancelVideoRequest(callId, upgradeId: withdrawn);
        } on Object {
          /* Retry the exact request next poll. */
        }
      }
      _applyCall(call);
      if (call.ended) return;
      await _synchronizeMedia(call);
    } on Object catch (_) {
      // A missed poll changes nothing: the next one, or the deadline, decides.
    } finally {
      _polling = false;
    }
  }

  /// Camera hardware/permission failure cannot roll back a committed server mode.
  /// Keep audio and authoritative state, expose the failure, and retry on the next poll.
  Future<void> _synchronizeMedia(CallSession call) async {
    try {
      await _connectMedia(call);
      _videoSyncFailed = false;
    } on Object {
      if (!ref.mounted) return;
      final current = state;
      if (!_videoSyncFailed &&
          current is InCallLive &&
          !current.ended &&
          !current.ending &&
          call.kind == CallKind.video &&
          current.call.kind == CallKind.video) {
        state = current.copyWith(notice: InCallNotice(InCallNoticeKind.videoFailed));
      }
      _videoSyncFailed = true;
    }
  }

  void _applyCall(CallSession call) {
    final s = state;
    if (s is! InCallLive || s.ended || s.ending || call.version < s.call.version) return;
    if (call.ended) {
      if (call.nonBillable || call.paid) {
        ref.read(callDismissalsProvider)[callId] = call.endReason ?? CallEndReason.other;
      }
      unawaited(_disconnectMedia());
      _stop();
      state = s.copyWith(
        call: call,
        ended: true,
        elapsed: Duration(seconds: call.durationSeconds),
      );
      return;
    }
    if (call.kind == CallKind.video && s.call.kind == CallKind.voice) {
      _toVideo(call);
      return;
    }
    final upgrade = call.upgrade;
    if (upgrade != null) _applyUpgrade(upgrade);
    if ((call.nonBillable || call.paid) && state is InCallLive) {
      final billing = _billingFor(call);
      state = (state as InCallLive).copyWith(
        call: call,
        elapsed: _elapsed(call),
        billing: billing,
        clearBilling: billing == null,
      );
    }
  }

  CallBilling? _billingFor(CallSession call) {
    final billing = call.billing;
    if (billing == null || call.role == CallRole.host) {
      _fundedSeconds = null;
      _fundedClock.stop();
      return null;
    }
    final seconds = billing.integer('seconds_left');
    _fundedSeconds = seconds;
    _fundedClock.reset();
    if (call.status == CallStatus.active) {
      _fundedClock.start();
    } else {
      _fundedClock.stop();
    }
    return CallBilling(
      call.id,
      balance: billing.integer('spendable_subunits'),
      minutesLeft: seconds ~/ 60,
      secondsLeft: seconds,
      graceSeconds: seconds <= 60 ? seconds : null,
    );
  }

  void _applyUpgrade(VideoUpgrade u) {
    final s = state;
    if (s is! InCallLive || s.ended) return;
    if (s.hostSide) {
      _applyOffer(s, u);
    } else {
      _applyAsk(s, u);
    }
  }

  /// The call is video now; 20.1 and 18.1 close.
  void _toVideo(CallSession call) {
    final s = state;
    if (s is! InCallLive) return;
    state = s.copyWith(
      call: call,
      billing: _billingFor(call),
      clearBilling: call.paid && _billingFor(call) == null,
      videoAsk: () => null,
      videoOffer: () => null,
      notice: s.hostSide ? null : InCallNotice(InCallNoticeKind.videoStarted),
    );
  }

  void _applyAsk(InCallLive s, VideoUpgrade u) {
    final ask = s.videoAsk;
    // Only the request this screen is waiting for (a late answer to a cancelled one is ignored).
    if (ask == null || (ask.upgrade != null && ask.upgrade!.id != u.id)) return;
    final left = u.requestsLeft;
    switch (u.status) {
      case VideoUpgradeStatus.pending:
        state = s.copyWith(
          videoAsk: () => VideoAsk(
            videoRate: u.videoRatePerMinute,
            upgrade: u,
            deadline: ask.deadline ?? _now().add(u.expiresIn ?? videoRing),
          ),
          videoRequestsLeft: left,
        );
      case VideoUpgradeStatus.accepted:
        if (s.call.nonBillable || s.call.paid) {
          unawaited(_pollCall());
        } else {
          _toVideo(s.call.asVideo());
        }
      case VideoUpgradeStatus.declined || VideoUpgradeStatus.timedOut:
        ref.read(callCameraConsentProvider)[callId] = false;
        ref.read(callVideoWithdrawalsProvider)[callId] = u.id;
        state = s.copyWith(
          videoAsk: () => null,
          videoCooldownUntil: _now().add(videoCooldown),
          videoRequestsLeft: left,
          notice: InCallNotice(
            u.status == VideoUpgradeStatus.declined ? InCallNoticeKind.videoDeclined : InCallNoticeKind.videoTimedOut,
          ),
        );
      case VideoUpgradeStatus.cancelled:
        ref.read(callCameraConsentProvider)[callId] = false;
        state = s.copyWith(videoAsk: () => null, videoRequestsLeft: left);
    }
  }

  void _applyOffer(InCallLive s, VideoUpgrade u) {
    if (_answered.contains(u.id)) return;
    final offer = s.videoOffer;
    if (u.pending) {
      if (offer?.upgrade.id == u.id) return;
      state = s.copyWith(
        videoOffer: () => VideoOffer(upgrade: u, deadline: _now().add(u.expiresIn ?? videoRing)),
      );
    } else if (offer?.upgrade.id == u.id) {
      _answered.add(u.id);
      state = s.copyWith(
        videoOffer: () => null,
        notice: u.status == VideoUpgradeStatus.cancelled ? InCallNotice(InCallNoticeKind.videoWithdrawn) : null,
      );
    }
  }

  /// Once a second: the host's offer is declined when its time runs out (also while 18.1 asks
  /// for the camera); the caller stops waiting a little after the host's time ran out.
  void _checkVideoDeadlines() {
    final s = state;
    if (s is! InCallLive || s.ended) return;
    final now = _now();
    final offer = s.videoOffer;
    if (offer != null && !offer.answering && !now.isBefore(offer.deadline)) {
      unawaited(declineVideo(timedOut: true));
    }
    final ask = s.videoAsk;
    final deadline = ask?.deadline;
    final upgrade = ask?.upgrade;
    if (upgrade != null && deadline != null && now.isAfter(deadline.add(_answerGrace))) {
      _applyAsk(s, upgrade.withStatus(VideoUpgradeStatus.timedOut));
    }
  }

  /// 20 Request Video: asks the host to switch to video (20.1). Under a minute of video in the
  /// balance, 22 opens instead. Voice billing goes on until the host accepts.
  Future<void> requestVideo() async {
    final s = state;
    if (s is! InCallLive || !s.canRequestVideoAt(_now())) return;
    final rate = s.call.videoRatePerMinute;
    final balance = s.billing?.balance;
    final denomination = s.call.paid ? s.call.billing?.integer('subunits_per_diamond') : 1;
    // Current paid snapshots supply the minimum funded connected interval.
    final quotedMinimum = s.call.billing?.raw['video_minimum_subunits'] is int
        ? s.call.billing!.integer('video_minimum_subunits')
        : null;
    final available = balance == null
        ? null
        : balance + (s.call.paid ? s.call.billing?.integer('reserved_subunits') ?? 0 : 0);
    if (!s.call.nonBillable &&
        (s.call.paid
            ? rate == null ||
                  denomination == null ||
                  available == null ||
                  available < (quotedMinimum ?? rate * denomination)
            : rate != null && balance != null && balance < rate)) {
      state = s.copyWith(notice: InCallNotice(InCallNoticeKind.videoNeedsDiamonds));
      return;
    }
    if (s.call.nonBillable || s.call.paid) {
      final camera = ref.read(cameraPermissionProvider);
      try {
        var access = await camera.status();
        if (access == CameraAccess.denied) access = await camera.request();
        if (!ref.mounted) return;
        final current = state;
        if (current is! InCallLive || current.ended || current.ending || !current.canRequestVideoAt(_now())) return;
        if (access != CameraAccess.granted) {
          state = current.copyWith(notice: InCallNotice(InCallNoticeKind.videoFailed));
          return;
        }
      } on Object {
        if (ref.mounted) _requestFailed(null);
        return;
      }
    }
    ref.read(callCameraConsentProvider)[callId] = true;
    ref.read(callVideoWithdrawalsProvider).remove(callId);
    state = s.copyWith(videoAsk: () => VideoAsk(videoRate: rate));
    try {
      final u = await _repo.requestVideo(callId);
      if (!ref.mounted) return;
      final now = state;
      if (now is! InCallLive || now.ended) return;
      if (now.videoAsk == null) {
        // Cancelled while the request was on its way: withdraw it on the server too.
        if (u.pending) {
          ref.read(callVideoWithdrawalsProvider)[callId] = u.id;
          ref.read(callCameraConsentProvider)[callId] = false;
          unawaited(_repo.cancelVideoRequest(callId, upgradeId: u.id).then<void>((_) {}, onError: (Object _) {}));
        }
        return;
      }
      _applyAsk(now, u);
    } on ApiFailure catch (e) {
      if (ref.mounted) _requestFailed(e);
    } on AppFailure catch (_) {
      if (ref.mounted) _requestFailed(null);
    }
  }

  void _requestFailed(ApiFailure? e) {
    final s = state;
    if (s is! InCallLive) return;
    final code = e?.code;
    ref.read(callCameraConsentProvider)[callId] = false;
    state = s.copyWith(
      videoAsk: () => null,
      videoCooldownUntil: code == 'CALL_UPGRADE_COOLDOWN' ? _now().add(e?.retryAfter ?? videoCooldown) : null,
      videoRequestsLeft: code == 'CALL_UPGRADE_LIMIT' ? 0 : null,
      notice: InCallNotice(switch (code) {
        'CALL_INSUFFICIENT_BALANCE' => InCallNoticeKind.videoNeedsDiamonds,
        'CALL_UPGRADE_COOLDOWN' => InCallNoticeKind.videoCooldown,
        'CALL_UPGRADE_LIMIT' => InCallNoticeKind.videoLimit,
        _ => InCallNoticeKind.videoFailed,
      }),
    );
  }

  /// 20.1 Cancel request: 20.1 closes at once (and the host's 18.1 with it).
  Future<void> cancelVideoRequest() async {
    final s = state;
    if (s is! InCallLive || s.videoAsk == null) return;
    ref.read(callCameraConsentProvider)[callId] = false;
    final upgradeId = s.videoAsk!.upgrade?.id;
    if (upgradeId != null) ref.read(callVideoWithdrawalsProvider)[callId] = upgradeId;
    unawaited(_mediaSession.setCamera(callId, on: false).catchError((Object _) {}));
    final sent = s.videoAsk!.upgrade != null;
    state = s.copyWith(videoAsk: () => null);
    // Not sent yet: requestVideo withdraws it when the answer comes.
    if (!sent) return;
    try {
      await _repo.cancelVideoRequest(callId, upgradeId: s.videoAsk!.upgrade?.id);
    } on Object catch (_) {
      // The host's 15 s run out on the server either way; the caller is no longer waiting.
    }
  }

  /// 18.1 Accept: the camera must be allowed (asked now when it still may be), then the call
  /// switches to video. A camera that is not allowed shows 18.1's settings prompt instead.
  Future<void> acceptVideo() async {
    final s = state;
    final offer = s is InCallLive ? s.videoOffer : null;
    if (s is! InCallLive || offer == null || offer.answering) return;
    state = s.copyWith(videoOffer: () => offer.copyWith(answering: true));
    final camera = ref.read(cameraPermissionProvider);
    var access = CameraAccess.denied;
    try {
      access = await camera.status();
      if (access == CameraAccess.denied) access = await camera.request();
    } on Object catch (_) {
      access = CameraAccess.blocked;
    }
    if (!ref.mounted || !_offerIs(offer)) return;
    if (access != CameraAccess.granted) {
      _setOffer(offer.copyWith(answering: false, cameraBlocked: true));
      return;
    }
    _answered.add(offer.upgrade.id);
    ref.read(callCameraConsentProvider)[callId] = true;
    try {
      final call = await _repo.acceptVideoRequest(callId, upgradeId: offer.upgrade.id);
      if (!ref.mounted) return;
      if (call.ended) {
        _applyCall(call);
        return;
      }
      if (!_offerIs(offer)) return;
      _toVideo(call.kind == CallKind.video ? call : call.asVideo());
      await _synchronizeMedia(call);
    } on ApiFailure catch (e) {
      if (!ref.mounted) return;
      final now = state;
      if (now is! InCallLive) return;
      // Cancelled or expired meanwhile: 18.1 closes. Anything else: try again or decline.
      if (e.code == 'CALL_UPGRADE_GONE' || e.code == 'CALL_ALREADY_ENDED') {
        state = now.copyWith(videoOffer: () => null, notice: InCallNotice(InCallNoticeKind.videoWithdrawn));
      } else {
        _answered.remove(offer.upgrade.id);
        state = now.copyWith(
          videoOffer: () => offer.copyWith(answering: false),
          notice: InCallNotice(InCallNoticeKind.videoFailed),
        );
      }
    } on Object catch (_) {
      if (!ref.mounted) return;
      _answered.remove(offer.upgrade.id);
      final now = state;
      if (now is InCallLive) {
        state = now.copyWith(
          videoOffer: () => offer.copyWith(answering: false),
          notice: InCallNotice(InCallNoticeKind.videoFailed),
        );
        unawaited(_pollCall());
      }
    }
  }

  /// 18.1 Decline (or its countdown ran out, [timedOut]): the call stays voice. 18.1 closes at
  /// once; the caller hears "Host prefers voice only".
  Future<void> declineVideo({bool timedOut = false}) async {
    final s = state;
    final offer = s is InCallLive ? s.videoOffer : null;
    if (s is! InCallLive || offer == null) return;
    _answered.add(offer.upgrade.id);
    state = s.copyWith(videoOffer: () => null);
    try {
      await _repo.declineVideoRequest(callId, timedOut: timedOut, upgradeId: offer.upgrade.id);
    } on Object catch (_) {
      // Unanswered requests expire on the server after 15 s, which is a decline too.
    }
  }

  /// 18.1's camera prompt: this app's page in the system settings.
  Future<void> openCameraSettings() async {
    try {
      await ref.read(cameraPermissionProvider).openSettings();
    } on Object catch (_) {
      // Nothing to do: 18.1 stays and its countdown declines.
    }
  }

  bool _offerIs(VideoOffer offer) {
    final s = state;
    return s is InCallLive && !s.ended && s.videoOffer?.upgrade.id == offer.upgrade.id;
  }

  void _setOffer(VideoOffer offer) {
    final s = state;
    if (s is InCallLive) state = s.copyWith(videoOffer: () => offer);
  }

  void acknowledgeModeration() {
    final s = state;
    if (s is InCallLive && s.moderation != ModerationLevel.terminated) state = s.copyWith(moderation: () => null);
  }

  void keepVideo() {
    final s = state;
    if (s is InCallLive) state = s.copyWith(weakDismissed: true);
  }

  Future<void> toggleMute() => _withLive((s) => _mediaSession.setMuted(callId, muted: !s.media.muted));

  Future<void> toggleCamera() => _withLive((s) {
    final on = !s.media.cameraOn;
    ref.read(callCameraConsentProvider)[callId] = on;
    return _mediaSession.setCamera(callId, on: on);
  });

  Future<void> flipCamera() => _withLive((_) => _mediaSession.flipCamera(callId));

  Future<void> toggleSpeaker() =>
      _withLive((s) => _mediaSession.setSpeaker(callId, on: s.media.route != AudioRoute.speaker));

  Future<void> _withLive(Future<void> Function(InCallLive s) run) async {
    final s = state;
    if (s is! InCallLive || s.ended || s.ending) return;
    try {
      await run(s);
    } on Object catch (_) {
      // The media layer reports the real state through its stream; nothing to undo here.
    }
  }

  /// Hangs up. The call counts as ended even when the request fails: the server ends calls
  /// whose media is gone, and the user must never be stuck in a call they left.
  Future<void> end({CallEndReason reason = CallEndReason.hungUp}) async {
    final current = state;
    final s = current is InCallLoading && _joiningCall != null
        ? InCallLive(call: _joiningCall!, elapsed: Duration.zero)
        : current;
    final repository = _repo;
    if (s is InCallFailed) {
      _loadGeneration++;
      ref.read(callDismissalsProvider)[callId] = CallEndReason.dropped;
      await _disconnectMedia();
      try {
        await repository.end(callId, reason: CallEndReason.dropped);
      } on Object {
        // The server's connection deadline remains the fallback for a failed leave.
      }
      _stop();
      return;
    }
    if (s is! InCallLive || s.ending || s.ended) return;
    _loadGeneration++;
    state = s.copyWith(ending: true);
    if (s.call.nonBillable || s.call.paid) ref.read(callDismissalsProvider)[callId] = reason;
    await _disconnectMedia();
    try {
      await repository.end(callId, reason: reason);
    } on Object catch (_) {
      // Ended locally either way (see above).
    }
    _stop();
    if (ref.mounted) state = s.copyWith(ending: false, ended: true);
  }
}

final inCallControllerProvider = NotifierProvider.autoDispose.family<InCallController, InCallState, String>(
  InCallController.new,
);
