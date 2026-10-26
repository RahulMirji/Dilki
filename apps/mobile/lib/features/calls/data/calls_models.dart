import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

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

/// A call (`POST /calls`, `GET /calls/{id}`, the accept/decline/end answers).
class CallSession {
  const CallSession({
    required this.id,
    required this.kind,
    required this.status,
    required this.peer,
    required this.ringTimeout,
    this.ratePerMinute,
    this.endReason,
    this.startedAt,
  });

  final String id;
  final CallKind kind;
  final CallStatus status;
  final CallPeer peer;

  /// Diamonds per minute, charged from pickup ("80/min, charged from pickup."); null for the
  /// host's side, which earns rather than pays.
  final int? ratePerMinute;

  /// How long it rings before the server gives up (18's "30 s left to answer").
  final Duration ringTimeout;

  /// Set when [status] is [CallStatus.ended].
  final CallEndReason? endReason;

  /// When media went up (billing starts); null before.
  final DateTime? startedAt;

  bool get ended => status == CallStatus.ended;

  factory CallSession.fromJson(Json j) {
    final rate = j.raw['rate_per_minute'];
    final timeout = j.integer('ring_timeout_s');
    if (timeout <= 0) throw const ContractFailure('"ring_timeout_s" must be a positive integer');
    final started = j.raw['started_at'];
    final status = CallStatus.parse(j.raw['status']);
    return CallSession(
      id: j.str('id'),
      kind: CallKind.parse(j.raw['mode'], '"mode"'),
      status: status,
      peer: CallPeer.fromJson(j.obj('peer')),
      ratePerMinute: rate is int && rate >= 0 ? rate : null,
      ringTimeout: Duration(seconds: timeout),
      endReason: status == CallStatus.ended ? CallEndReason.parse(j.raw['end_reason']) : null,
      startedAt: started is String ? DateTime.tryParse(started) : null,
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
      _ => null,
    };
  }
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
