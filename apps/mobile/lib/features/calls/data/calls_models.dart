import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// Video or voice. The wire value is the lower-case name (`video`, `voice`), the same value
/// 15 Radar and 16 Host Profile pass to 17 in the `mode` route param.
enum CallKind {
  video,
  voice;

  String get wire => name;

  /// [CallKind] of a `mode` route param or wire value; null when absent or unknown.
  static CallKind? tryParse(String? value) => switch (value?.toLowerCase()) {
    'video' => CallKind.video,
    'voice' || 'audio' => CallKind.voice,
    _ => null,
  };

  static CallKind parse(Object? value, String field) {
    final kind = value is String ? tryParse(value) : null;
    if (kind == null) throw ContractFailure('$field must be "video" or "voice"');
    return kind;
  }
}

/// Where a call is (`GET /calls/{id}`, the `call.*` events).
enum CallStatus {
  /// The caller's side is ringing the host (17 Ringing-Video / Ringing-Voice).
  ringing,

  /// The host picked up; media is being set up (17 Connecting, 18 Accepting).
  connecting,

  /// Media is up and billing runs (19, 20).
  active,

  /// The call is over; [CallSession.endReason] says why.
  ended;

  static CallStatus parse(Object? value) => switch (value) {
    'RINGING' => CallStatus.ringing,
    'CONNECTING' || 'ACCEPTED' => CallStatus.connecting,
    'ACTIVE' => CallStatus.active,
    'ENDED' => CallStatus.ended,
    _ => throw ContractFailure('"status" must be RINGING, CONNECTING, ACTIVE or ENDED, got $value'),
  };
}

/// Why a call ended. Unknown server values map to [other] so a new reason never breaks the app.
enum CallEndReason {
  /// The caller cancelled while ringing.
  cancelled,

  /// The host declined (or the callee, on 18).
  declined,

  /// Nobody answered in time (17 Host-Unavailable, 18 Auto-Declined).
  noAnswer,

  /// The host was on another call (17 Host-Busy).
  busy,

  /// The host went offline or is unavailable (17 Host-Unavailable).
  unavailable,

  /// The connection dropped before or during the call (17 Connection-Dropped).
  dropped,

  /// One side hung up normally.
  hungUp,

  /// The balance ran out (billing).
  balanceExhausted,

  /// Moderation ended the call (38 Call-Terminated).
  moderation,

  /// A participant blocked the other; this call cannot be resumed after unblock.
  blocked,
  other;

  static CallEndReason parse(Object? value) => switch (value) {
    'CANCELLED' => CallEndReason.cancelled,
    'DECLINED' => CallEndReason.declined,
    'NO_ANSWER' || 'TIMEOUT' => CallEndReason.noAnswer,
    'BUSY' => CallEndReason.busy,
    'UNAVAILABLE' || 'OFFLINE' => CallEndReason.unavailable,
    'DROPPED' || 'NETWORK' => CallEndReason.dropped,
    'HUNG_UP' || 'COMPLETED' => CallEndReason.hungUp,
    'BALANCE_EXHAUSTED' => CallEndReason.balanceExhausted,
    'MODERATION' => CallEndReason.moderation,
    'BLOCKED' => CallEndReason.blocked,
    _ => CallEndReason.other,
  };

  String get wire => switch (this) {
    CallEndReason.cancelled => 'CANCELLED',
    CallEndReason.declined => 'DECLINED',
    CallEndReason.noAnswer => 'NO_ANSWER',
    CallEndReason.busy => 'BUSY',
    CallEndReason.unavailable => 'UNAVAILABLE',
    CallEndReason.dropped => 'DROPPED',
    CallEndReason.hungUp => 'HUNG_UP',
    CallEndReason.balanceExhausted => 'BALANCE_EXHAUSTED',
    CallEndReason.moderation => 'MODERATION',
    CallEndReason.blocked => 'BLOCKED',
    CallEndReason.other => 'OTHER',
  };
}

/// The other person of a call as 17, 18, 19 and 20 show them.
class CallPeer {
  const CallPeer({
    required this.id,
    required this.name,
    this.photoUrl,
    this.verified = false,
    this.rating,
    this.reviewCount,
    this.languages = const [],
    this.rechargedBadge,
  });

  final String id;
  final String name;
  final String? photoUrl;

  /// The Blue badge-check next to the name (hosts).
  final bool verified;

  /// Average rating and review count ("4.8 (120)" on 17); null hides them.
  final double? rating;
  final int? reviewCount;

  /// Language labels ("Hindi · English" on 17), already localized by the server.
  final List<String> languages;

  /// The caller's recharge tier on 18 ("Recharged 5,000+"): the threshold in Diamonds, or null.
  final int? rechargedBadge;

  factory CallPeer.fromJson(Json j) {
    final langs = j.raw['languages'];
    if (langs != null && langs is! List) throw const ContractFailure('"languages" must be a list');
    final rating = j.raw['rating'];
    final reviews = j.raw['review_count'];
    final badge = j.raw['recharged_badge'];
    return CallPeer(
      id: j.str('id'),
      name: j.str('name'),
      photoUrl: j.raw['photo_url'] is String ? j.raw['photo_url'] as String : null,
      verified: j.raw['verified'] == true,
      rating: rating is num ? rating.toDouble() : null,
      reviewCount: reviews is int ? reviews : null,
      languages: [
        for (final l in (langs as List?) ?? const <Object?>[])
          if (l is String && l.isNotEmpty) l,
      ],
      rechargedBadge: badge is int && badge > 0 ? badge : null,
    );
  }
}

/// Where a request to switch a voice call to video is (20.1, 18.1). Unknown server values are
/// [declined]: the call never turns to video without an explicit [accepted].
enum VideoUpgradeStatus {
  /// Waiting for the host (20.1 on the user's side, 18.1 on the host's).
  pending,

  /// The host accepted; the call is (or is about to be) a video call.
  accepted,

  /// The host declined, their Video Mode is off, or their camera is not allowed.
  declined,

  /// Nobody answered within the ring time.
  timedOut,

  /// The user cancelled the request.
  cancelled;

  static VideoUpgradeStatus parse(Object? value) => switch (value) {
    'PENDING' => VideoUpgradeStatus.pending,
    'ACCEPTED' => VideoUpgradeStatus.accepted,
    'TIMEOUT' => VideoUpgradeStatus.timedOut,
    'CANCELLED' => VideoUpgradeStatus.cancelled,
    _ => VideoUpgradeStatus.declined,
  };
}

/// A request to switch a voice call to video (`upgrade` of a call, `POST /calls/{id}/upgrade-video`).
class VideoUpgrade {
  const VideoUpgrade({
    required this.id,
    required this.status,
    required this.videoRatePerMinute,
    this.expiresIn,
    this.hostNetPerMinute,
    this.requestsLeft,
  });

  final String id;
  final VideoUpgradeStatus status;

  /// Diamonds per minute once the call is video ("Video: 80/min").
  final int? videoRatePerMinute;

  /// Time left to answer, as of the response (the 15 s ring); set while [VideoUpgradeStatus.pending].
  final Duration? expiresIn;

  /// The host's estimated net earnings per minute of video (host side only; absent hides it).
  final int? hostNetPerMinute;

  /// Requests the user has left on this call (the server allows 3); null when unknown.
  final int? requestsLeft;

  bool get pending => status == VideoUpgradeStatus.pending;

  /// This request with another [status] (a local answer: Cancel, Decline, a timeout).
  VideoUpgrade withStatus(VideoUpgradeStatus status) => VideoUpgrade(
    id: id,
    status: status,
    videoRatePerMinute: videoRatePerMinute,
    hostNetPerMinute: hostNetPerMinute,
    requestsLeft: requestsLeft,
  );

  factory VideoUpgrade.fromJson(Json j) {
    final status = VideoUpgradeStatus.parse(j.raw['status']);
    final net = j.raw['host_net_per_minute'];
    final left = j.raw['requests_left'];
    final expires = status == VideoUpgradeStatus.pending ? j.integer('expires_in_s') : null;
    if (expires != null && expires < 0) throw const ContractFailure('"expires_in_s" must not be negative');
    return VideoUpgrade(
      id: j.str('id'),
      status: status,
      videoRatePerMinute: j.raw['video_rate_per_minute'] == null ? null : j.integer('video_rate_per_minute'),
      expiresIn: expires == null ? null : Duration(seconds: expires),
      hostNetPerMinute: net is int && net >= 0 ? net : null,
      requestsLeft: left is int && left >= 0 ? left : null,
    );
  }
}

/// A call (`POST /calls`, `GET /calls/{id}`, the accept/decline/end answers).
class CallRtcCredentials {
  const CallRtcCredentials({required this.url, required this.token, required this.identity, required this.room});
  final String url;
  final String token;
  final String identity;
  final String room;
  factory CallRtcCredentials.fromJson(Json j) =>
      CallRtcCredentials(url: j.str('url'), token: j.str('token'), identity: j.str('identity'), room: j.str('room'));
}

class CallSession {
  const CallSession({
    required this.id,
    required this.kind,
    required this.status,
    required this.peer,
    required this.ringTimeout,
    this.ratePerMinute,
    this.videoRatePerMinute,
    this.upgrade,
    this.endReason,
    this.startedAt,
    this.role,
    this.nonBillable = false,
    this.videoAllowed = false,
    this.rtc,
    this.version = 0,
    this.ringExpiresAt,
    this.serverTime,
    this.endedAt,
    this.durationSeconds = 0,
    this.quickMatchAttemptId,
    this.matchResult,
    this.paid = false,
    this.billing,
  });

  final String id;
  final CallKind kind;
  final CallStatus status;
  final CallPeer peer;
  final CallRole? role;
  final bool nonBillable;
  final bool videoAllowed;
  final CallRtcCredentials? rtc;
  final int version;
  final DateTime? ringExpiresAt;
  final DateTime? serverTime;
  final DateTime? endedAt;
  final int durationSeconds;
  final String? quickMatchAttemptId;
  final String? matchResult;
  final bool paid;
  final Json? billing;

  /// Diamonds per minute, charged from pickup ("80/min, charged from pickup."); null for the
  /// host's side, which earns rather than pays.
  final int? ratePerMinute;

  /// Set on the caller's side of a voice call that may ask to switch to video: the video rate
  /// per minute. Absent hides 20's Request Video (the host's side, video calls).
  final int? videoRatePerMinute;

  /// The latest request to switch this voice call to video, or null when there was none.
  final VideoUpgrade? upgrade;

  /// The caller of a voice call can ask for video (20 Request Video).
  bool get canRequestVideo => kind == CallKind.voice && (videoRatePerMinute != null || (nonBillable && videoAllowed));

  /// How long it rings before the server gives up (18's "30 s left to answer").
  final Duration ringTimeout;

  /// Set when [status] is [CallStatus.ended].
  final CallEndReason? endReason;

  /// When the server observed both microphone tracks; null before connection.
  final DateTime? startedAt;

  bool get ended => status == CallStatus.ended;

  /// The call switched to video by an accepted request, before the server's copy is read again.
  CallSession asVideo() => CallSession(
    id: id,
    kind: CallKind.video,
    status: status,
    peer: peer,
    ringTimeout: ringTimeout,
    ratePerMinute: ratePerMinute == null ? null : videoRatePerMinute ?? ratePerMinute,
    endReason: endReason,
    startedAt: startedAt,
    role: role,
    nonBillable: nonBillable,
    videoAllowed: videoAllowed,
    rtc: rtc,
    version: version,
    ringExpiresAt: ringExpiresAt,
    serverTime: serverTime,
    endedAt: endedAt,
    durationSeconds: durationSeconds,
    quickMatchAttemptId: quickMatchAttemptId,
    matchResult: matchResult,
    paid: paid,
    billing: billing,
  );

  factory CallSession.fromJson(Json j) {
    final rate = j.raw['rate_per_minute'];
    final timeout = j.integer('ring_timeout_s');
    if (timeout <= 0) throw const ContractFailure('"ring_timeout_s" must be a positive integer');
    final started = j.raw['started_at'];
    final status = CallStatus.parse(j.raw['status']);
    final videoRate = j.raw['video_rate_per_minute'];
    final upgrade = j.objOrNull('upgrade');
    final credentials = j.objOrNull('rtc');
    DateTime? optionalDate(String key) {
      final value = j.raw[key];
      if (value == null) return null;
      final date = value is String ? DateTime.tryParse(value) : null;
      if (date == null) throw ContractFailure('Invalid call timestamp: $key');
      return date;
    }

    return CallSession(
      id: j.str('id'),
      kind: CallKind.parse(j.raw['mode'], '"mode"'),
      status: status,
      peer: CallPeer.fromJson(j.obj('peer')),
      ratePerMinute: rate is int && rate >= 0 ? rate : null,
      videoRatePerMinute: videoRate is int && videoRate >= 0 ? videoRate : null,
      upgrade: upgrade == null ? null : VideoUpgrade.fromJson(upgrade),
      ringTimeout: Duration(seconds: timeout),
      endReason: status == CallStatus.ended ? CallEndReason.parse(j.raw['end_reason']) : null,
      startedAt: started is String ? DateTime.tryParse(started) : null,
      role: j.raw['role'] is String ? CallRole.parse(j.str('role')) : null,
      nonBillable: j.raw['billing_mode'] == 'NON_BILLABLE',
      videoAllowed: j.raw['can_request_video'] == true,
      rtc: credentials == null ? null : CallRtcCredentials.fromJson(credentials),
      version: j.raw['version'] is int ? j.integer('version') : 0,
      ringExpiresAt: optionalDate('ring_expires_at'),
      serverTime: optionalDate('server_time'),
      endedAt: optionalDate('ended_at'),
      durationSeconds: j.raw['duration_seconds'] is int ? j.integer('duration_seconds') : 0,
      quickMatchAttemptId: j.raw['quick_match_attempt_id'] is String ? j.str('quick_match_attempt_id') : null,
      matchResult: j.raw['match_result'] is String ? j.str('match_result') : null,
      paid: j.raw['billing_mode'] == 'PAID_TEST',
      billing: j.objOrNull('billing'),
    );
  }
}

/// A moderation event of a running call (`moderation.warning`).
enum ModerationLevel {
  /// First warning: "Potential policy violation detected" (38 First-Warning).
  warning,

  /// The user's own camera was flagged; their video is hidden (38 Own-Camera-Flagged).
  ownCameraFlagged,

  /// The call was ended by moderation (38 Call-Terminated).
  terminated;

  static ModerationLevel parse(Object? value) => switch (value) {
    'WARNING' => ModerationLevel.warning,
    'OWN_CAMERA_FLAGGED' => ModerationLevel.ownCameraFlagged,
    'TERMINATED' => ModerationLevel.terminated,
    _ => throw ContractFailure('"level" must be WARNING, OWN_CAMERA_FLAGGED or TERMINATED, got $value'),
  };
}

/// The realtime events of calls. Delivered by a [CallEvents] source.
sealed class CallEvent {
  const CallEvent(this.callId);

  final String callId;

  /// Parses one event envelope `{"type": "...", "call_id": "...", ...}`; null for a type this
  /// app does not know (ignored, never an error).
  static CallEvent? fromJson(Json j) {
    final type = j.raw['type'];
    final id = j.str('call_id');
    return switch (type) {
      'call.incoming' => CallIncoming(CallSession.fromJson(j.obj('call'))),
      'call.accepted' => CallAccepted(id),
      'call.ended' => CallEnded(id, CallEndReason.parse(j.raw['reason'])),
      'moderation.warning' => ModerationWarning(id, ModerationLevel.parse(j.raw['level'])),
      'call.billing' => CallBilling(
        id,
        balance: j.integer('balance'),
        minutesLeft: j.integer('minutes_left'),
        graceSeconds: j.raw['grace_seconds'] == null ? null : j.integer('grace_seconds'),
      ),
      'call.upgrade_request' ||
      'call.upgrade_answered' => CallUpgradeChanged(id, VideoUpgrade.fromJson(j.obj('upgrade'))),
      _ => null,
    };
  }
}

/// A request to switch the voice call to video was made (`call.upgrade_request`, to the host:
/// 18.1) or answered (`call.upgrade_answered`, to the user: 20.1 closes).
class CallUpgradeChanged extends CallEvent {
  const CallUpgradeChanged(super.callId, this.upgrade);

  final VideoUpgrade upgrade;
}

/// Someone is calling this user (opens 18).
class CallIncoming extends CallEvent {
  CallIncoming(this.call) : super(call.id);

  final CallSession call;
}

/// The callee picked up (17 Connecting, then 19 or 20).
class CallAccepted extends CallEvent {
  const CallAccepted(super.callId);
}

/// The call ended for [reason].
class CallEnded extends CallEvent {
  const CallEnded(super.callId, this.reason);

  final CallEndReason reason;
}

/// Moderation flagged the running call (38).
class ModerationWarning extends CallEvent {
  const ModerationWarning(super.callId, this.level);

  final ModerationLevel level;
}

/// The caller's balance during a call (`call.billing`, sent when it changes and every minute).
class CallBilling extends CallEvent {
  const CallBilling(
    super.callId, {
    required this.balance,
    required this.minutesLeft,
    this.graceSeconds,
    this.secondsLeft,
  });

  final int balance;

  /// Whole minutes left at the current rate (22's "about 1 minute left").
  final int minutesLeft;

  /// Set once the balance is 0: seconds before the server ends the call (19/20 countdown).
  final int? graceSeconds;
  final int? secondsLeft;

  /// The low-balance banner shows from 2 minutes left.
  bool get low => graceSeconds != null || minutesLeft <= 2;
}

/// Who reads a call summary (`GET /v1/calls/:id/summary`).
enum CallRole {
  user,
  host;

  static CallRole parse(String value) => switch (value) {
    'USER' => CallRole.user,
    'HOST' => CallRole.host,
    _ => throw ContractFailure('"role" must be USER or HOST, got $value'),
  };
}

/// The compliments a user can add to a rating.
enum CallTag {
  friendly('FRIENDLY'),
  greatVoice('GREAT_VOICE'),
  polite('POLITE');

  const CallTag(this.wire);

  final String wire;
}

/// The other side of the call.
class CallSummaryPeer {
  const CallSummaryPeer({required this.name, this.photoUrl, this.id});

  factory CallSummaryPeer.fromJson(Json j) =>
      CallSummaryPeer(name: j.str('name'), photoUrl: j.strOrNull('photo_url'), id: j.strOrNull('id'));

  final String name;
  final String? id;
  final String? photoUrl;
}

/// What the host earned from the call (host summaries only).
class HostEarnings {
  const HostEarnings({
    required this.grossDiamonds,
    required this.commissionPercent,
    required this.commissionDiamonds,
    required this.netDiamonds,
  });

  final int grossDiamonds;
  final int commissionPercent;

  /// The commission taken, as a positive number.
  final int commissionDiamonds;
  final int netDiamonds;
}

/// End-of-call summary (23 Call Ended).
class CallSummary {
  const CallSummary({
    required this.callId,
    required this.role,
    required this.counterpart,
    required this.durationSeconds,
    required this.rateable,
    this.diamondsSpent,
    this.hostEarnings,
    this.nonBillable = false,
    this.kind = CallKind.voice,
    this.endReason,
    this.subunitsPerDiamond = 1,
    this.earningsPaise,
  });

  /// User summaries need `diamonds_spent`; host summaries need the four earnings fields.
  factory CallSummary.fromJson(Json j) {
    final role = CallRole.parse(j.str('role'));
    return CallSummary(
      callId: j.str('call_id'),
      role: role,
      counterpart: CallSummaryPeer.fromJson(j.obj('counterpart')),
      durationSeconds: j.integer('duration_seconds'),
      rateable: j.boolean('rateable'),
      diamondsSpent: role == CallRole.user ? j.integer('diamonds_spent') : null,
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
      earningsPaise: j.raw['earnings_paise'] is int ? j.integer('earnings_paise') : null,
      nonBillable: j.raw['billing_mode'] == 'NON_BILLABLE',
      kind: CallKind.tryParse(j.strOrNull('kind')) ?? CallKind.voice,
      endReason: CallEndReason.parse(j.raw['end_reason']),
      hostEarnings: role == CallRole.host && j.raw['earnings_paise'] == null
          ? HostEarnings(
              grossDiamonds: j.integer('gross_diamonds'),
              commissionPercent: j.integer('commission_percent'),
              commissionDiamonds: j.integer('commission_diamonds').abs(),
              netDiamonds: j.integer('net_diamonds'),
            )
          : null,
    );
  }

  final String callId;
  final CallRole role;
  final CallSummaryPeer counterpart;
  final int durationSeconds;

  /// False for calls under 30 s: no rating UI.
  final bool rateable;
  final int? diamondsSpent;
  final HostEarnings? hostEarnings;
  final bool nonBillable;
  final CallKind kind;
  final CallEndReason? endReason;
  final int subunitsPerDiamond;
  final int? earningsPaise;
}

/// Body of `POST /v1/calls/:id/rating`.
class CallRating {
  const CallRating({
    required this.stars,
    this.tags = const {},
    this.comment = '',
    this.addFriend = false,
    this.addFavorite = false,
  });

  final int stars;
  final Set<CallTag> tags;
  final String comment;
  final bool addFriend;
  final bool addFavorite;

  Map<String, Object?> toJson() => {
    'stars': stars,
    'tags': [
      for (final t in CallTag.values)
        if (tags.contains(t)) t.wire,
    ],
    if (comment.trim().isNotEmpty) 'comment': comment.trim(),
    'add_friend': addFriend,
    'add_favorite': addFavorite,
  };
}
