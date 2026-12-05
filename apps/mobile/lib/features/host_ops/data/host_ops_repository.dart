import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_reply.dart';
import 'package:dilki_mobile/features/onboarding/permissions/data/permissions_api.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Host operations: 24 Host Dashboard and 25 Host Call History (UI Phase 3).
// Endpoints: `GET /host/stats`, `GET` and `POST /host/availability`, `GET /host/calls`
// (architecture.md section 7.3). Contract details are drafted in tool/mock_api/modules/host_ops.md.

int? _intOrNull(Json j, String key) => j.raw[key] == null ? null : j.integer(key);

List<Json> _objects(Json j, String key) {
  final v = j.raw[key];
  if (v is! List) throw ContractFailure('"$key" must be a list');
  return [for (final e in v) Json.of(e, '"$key" item')];
}

// ------------------------------------------------------------------ availability

/// The channels a host takes calls on.
enum HostChannel { voice, video, chat }

/// Why the server turned the host Offline by itself (shown once on the next open of 24).
class AutoOfflineNotice {
  const AutoOfflineNotice({required this.missedCalls});

  factory AutoOfflineNotice.fromJson(Json j) {
    final n = j.integer('missed_calls');
    if (n < 1) throw const ContractFailure('"missed_calls" must be positive');
    return AutoOfflineNotice(missedCalls: n);
  }

  final int missedCalls;
}

/// What must be true before the host can go online, as far as the server knows. The device
/// permissions are checked on the device.
class HostRequirements {
  const HostRequirements({
    required this.languages,
    required this.termsAccepted,
    this.languagesConfirmed = true,
    this.missing = const [],
  });

  factory HostRequirements.fromJson(Json j) => HostRequirements(
    languages: j.strings('languages'),
    termsAccepted: j.boolean('terms_accepted'),
    languagesConfirmed: j.boolean('languages_confirmed'),
    missing: j.strings('missing'),
  );

  /// The languages the host speaks, as names in the user's language. Empty: none chosen.
  final List<String> languages;
  final bool termsAccepted;
  final bool languagesConfirmed;
  final List<String> missing;

  bool get complete => languagesConfirmed && languages.isNotEmpty && termsAccepted && missing.isEmpty;
}

/// `GET /host/availability` and the answer of `POST /host/availability`.
class HostAvailability {
  const HostAvailability({
    required this.online,
    required this.onCall,
    required this.voice,
    required this.video,
    required this.chat,
    required this.requirements,
    required this.autoOffline,
    this.ownedByThisDevice = true,
    this.leaseId,
    this.leaseRemaining,
    this.backgroundExpiresAt,
    this.backgroundReason,
  });

  factory HostAvailability.fromJson(Json j, {Duration responseAge = Duration.zero}) {
    final channels = j.obj('channels');
    final expires = j.dateTimeOrNull('expires_at');
    final serverTime = j.dateTimeOrNull('server_time');
    if (serverTime == null || !j.raw.containsKey('expires_at')) {
      throw const ContractFailure('availability needs server time and expiry');
    }
    final online = j.boolean('online');
    if (online && expires == null) throw const ContractFailure('online availability needs expiry');
    return HostAvailability(
      online: online,
      ownedByThisDevice: j.boolean('owned_by_this_device'),
      leaseId: j.str('lease_id'),
      leaseRemaining: expires == null ? null : expires.difference(serverTime) - responseAge,
      backgroundExpiresAt: j.dateTimeOrNull('background_expires_at'),
      backgroundReason: j.strOrNull('background_reason'),
      onCall: j.boolean('on_call'),
      voice: channels.boolean('voice'),
      video: channels.boolean('video'),
      chat: channels.boolean('chat'),
      requirements: HostRequirements.fromJson(j.obj('requirements')),
      autoOffline: j.objOrNull('auto_offline') == null ? null : AutoOfflineNotice.fromJson(j.obj('auto_offline')),
    );
  }

  final bool online;
  final bool ownedByThisDevice;
  final String? leaseId;
  final Duration? leaseRemaining;
  final DateTime? backgroundExpiresAt;
  final String? backgroundReason;

  bool get onlineElsewhere => online && !ownedByThisDevice;
  final bool onCall;
  final bool voice;
  final bool video;
  final bool chat;
  final HostRequirements requirements;
  final AutoOfflineNotice? autoOffline;

  bool channel(HostChannel c) => switch (c) {
    HostChannel.voice => voice,
    HostChannel.video => video,
    HostChannel.chat => chat,
  };

  /// Going online needs Voice or Video.
  bool get canTakeCalls => voice || video;

  HostAvailability withChannel(HostChannel c, bool on) => HostAvailability(
    online: online,
    onCall: onCall,
    voice: c == HostChannel.voice ? on : voice,
    video: c == HostChannel.video ? on : video,
    chat: c == HostChannel.chat ? on : chat,
    requirements: requirements,
    autoOffline: autoOffline,
    ownedByThisDevice: ownedByThisDevice,
    leaseId: leaseId,
    leaseRemaining: leaseRemaining,
    backgroundExpiresAt: backgroundExpiresAt,
    backgroundReason: backgroundReason,
  );

  HostAvailability withOnline(bool value) => HostAvailability(
    online: value,
    onCall: onCall,
    voice: voice,
    video: video,
    chat: chat,
    requirements: requirements,
    autoOffline: autoOffline,
    ownedByThisDevice: ownedByThisDevice,
    leaseId: leaseId,
    leaseRemaining: value ? leaseRemaining : null,
    backgroundExpiresAt: value ? backgroundExpiresAt : null,
    backgroundReason: backgroundReason,
  );
}

/// `GET /host/stats`: today's numbers.
class HostStats {
  const HostStats({
    required this.diamonds,
    this.earningsPaise,
    required this.callsCompleted,
    required this.talkSeconds,
    required this.missedCalls,
    this.available = true,
    bool? activityAvailable,
    bool? earningsAvailable,
  }) : _activityAvailable = activityAvailable ?? available,
       _earningsAvailable = earningsAvailable ?? available;

  factory HostStats.fromJson(Json j) {
    final t = j.obj('today');
    final stats = HostStats(
      available: j.boolean('available'),
      activityAvailable: j.raw['activity_available'] == null ? null : j.boolean('activity_available'),
      earningsAvailable: j.raw['earnings_available'] == null ? null : j.boolean('earnings_available'),
      diamonds: t.integer('diamonds'),
      earningsPaise: t.raw['earnings_paise'] is int ? t.integer('earnings_paise') : null,
      callsCompleted: t.integer('calls_completed'),
      talkSeconds: t.integer('talk_seconds'),
      missedCalls: t.integer('missed_calls'),
    );
    if (stats.diamonds < 0 || stats.callsCompleted < 0 || stats.talkSeconds < 0 || stats.missedCalls < 0) {
      throw const ContractFailure('stats must not be negative');
    }
    return stats;
  }

  final bool available;
  final bool _activityAvailable;
  final bool _earningsAvailable;

  bool get activityAvailable => _activityAvailable;
  bool get earningsAvailable => _earningsAvailable;

  final int diamonds;
  final int? earningsPaise;
  final int callsCompleted;
  final int talkSeconds;
  final int missedCalls;
}

// ------------------------------------------------------------------ call history

enum HostCallKind {
  voice('VOICE'),
  video('VIDEO');

  const HostCallKind(this.wire);
  final String wire;

  static HostCallKind fromWire(String v) =>
      values.firstWhere((k) => k.wire == v, orElse: () => throw ContractFailure('unknown call kind "$v"'));
}

enum HostCallStatus {
  answered('ANSWERED'),
  missed('MISSED'),
  rejected('REJECTED'),
  cancelled('CANCELLED'),
  failed('FAILED'),
  interrupted('INTERRUPTED'),
  unavailable('UNAVAILABLE');

  const HostCallStatus(this.wire);
  final String wire;

  static HostCallStatus fromWire(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('unknown call status "$v"'));
}

/// What the host earned on an answered call.
class HostCallEarnings {
  const HostCallEarnings({
    required this.earned,
    this.currency,
    required this.gross,
    required this.commissionPercent,
    required this.commission,
    required this.net,
  });

  /// The amount the list row shows.
  final int earned;
  final String? currency;
  final int gross;

  /// The commission rate of this call, from the API (never assumed).
  final int commissionPercent;
  final int commission;
  final int net;
}

/// One call of `GET /host/calls`.
class HostCall {
  const HostCall({
    required this.id,
    required this.callerName,
    required this.callerPhotoUrl,
    required this.startedAt,
    required this.kind,
    required this.status,
    required this.durationSeconds,
    required this.earnings,
    this.endReason,
    this.endedAt,
  });

  factory HostCall.fromJson(Json j) {
    final status = HostCallStatus.fromWire(j.str('status'));
    final answered = status == HostCallStatus.answered;
    final connectedAt = j.dateTimeOrNull('connected_at');
    final connected = answered || status == HostCallStatus.interrupted || connectedAt != null;
    final startedAt = DateTime.tryParse(j.str('started_at'));
    if (startedAt == null) throw const ContractFailure('"started_at" must be an ISO 8601 date-time');
    final caller = j.obj('caller');
    final duration = _intOrNull(j, 'duration_seconds');
    final earned = _intOrNull(j, 'earned');
    final earningsAvailable = j.raw['earnings_available'] == null ? null : j.boolean('earnings_available');
    if (connected && duration == null) {
      throw const ContractFailure('a connected call needs "duration_seconds"');
    }
    if (duration != null && duration < 0) {
      throw const ContractFailure('"duration_seconds" must not be negative');
    }
    if (earned == null && (earningsAvailable == true || (answered && earningsAvailable != false))) {
      throw const ContractFailure('available earnings need "earned"');
    }
    return HostCall(
      id: j.str('id'),
      callerName: caller.str('name'),
      callerPhotoUrl: caller.strOrNull('photo_url'),
      startedAt: startedAt.toLocal(),
      kind: HostCallKind.fromWire(j.str('kind')),
      status: status,
      durationSeconds: connected ? duration : null,
      endReason: j.strOrNull('end_reason'),
      endedAt: j.dateTimeOrNull('ended_at'),
      earnings: earned == null || earningsAvailable == false
          ? null
          : HostCallEarnings(
              earned: earned,
              currency: j.strOrNull('earnings_currency'),
              gross: j.strOrNull('earnings_currency') == 'INR' ? 0 : j.integer('gross'),
              commissionPercent: j.strOrNull('earnings_currency') == 'INR' ? 0 : j.integer('commission_percent'),
              commission: j.strOrNull('earnings_currency') == 'INR' ? 0 : j.integer('commission'),
              net: j.strOrNull('earnings_currency') == 'INR' ? earned : j.integer('net'),
            ),
    );
  }

  final String id;
  final String callerName;
  final String? callerPhotoUrl;

  /// In the device's time zone.
  final DateTime startedAt;
  final HostCallKind kind;
  final HostCallStatus status;
  final String? endReason;
  final DateTime? endedAt;

  /// Answered calls only.
  /// Interrupted connected calls also carry their recorded duration.
  /// Other terminal outcomes retain duration when the server confirms a connection.
  final int? durationSeconds;

  /// Answered calls only.
  final HostCallEarnings? earnings;
}

/// What 25 asks for: a status filter, a date range and a cursor.
class HostCallsQuery {
  const HostCallsQuery({this.status, this.from, this.to, this.cursor});

  final HostCallStatus? status;

  /// Calendar days (the time of day is ignored), both inclusive.
  final DateTime? from;
  final DateTime? to;
  final String? cursor;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, String> toQuery() => {
    'status': ?status?.wire,
    'from': ?(from == null ? null : _day(from!)),
    'to': ?(to == null ? null : _day(to!)),
    'cursor': ?cursor,
  };

  /// The same filters for the first page.
  HostCallsQuery firstPage() => HostCallsQuery(status: status, from: from, to: to);

  HostCallsQuery after(String cursor) => HostCallsQuery(status: status, from: from, to: to, cursor: cursor);
}

class HostCallsPage {
  const HostCallsPage({required this.items, required this.nextCursor});

  factory HostCallsPage.fromJson(Json j) => HostCallsPage(
    items: [for (final c in _objects(j, 'items')) HostCall.fromJson(c)],
    nextCursor: j.strOrNull('next_cursor'),
  );

  final List<HostCall> items;

  /// Null on the last page.
  final String? nextCursor;
}

// ------------------------------------------------------------------ repository

abstract interface class HostOpsRepository {
  /// Throws only [AppFailure]s.
  Future<HostAvailability> availability();

  /// Sets the given fields and answers with the state the server now has. A host that is not
  /// ready to go online gets an [ApiFailure] with [notReadyCode].
  Future<HostAvailability> setAvailability({
    bool? online,
    Map<HostChannel, bool> channels = const {},
    String? leaseId,
    bool renew = false,
  });

  Future<HostStats> stats();

  Future<HostCallsPage> calls(HostCallsQuery query);

  /// The last first page the API returned for [query] on this account (25 Offline-Cached), or
  /// null when there is none. Only real responses are ever saved.
  Future<HostCallsPage?> cachedCalls(HostCallsQuery query);

  static const notReadyCode = 'HOST_NOT_READY';
}

/// Saves the body of the last successful first page per filter and account.
class HostCallsCache {
  HostCallsCache(this._prefs);

  final Future<SharedPreferences> Function() _prefs;

  static String _key(String scope, HostCallsQuery q) {
    final parts = q.firstPage().toQuery().entries.map((e) => '${e.key}=${e.value}').join('&');
    return 'dilki.hostcalls.$scope.$parts';
  }

  Future<Object?> read(String scope, HostCallsQuery q) async {
    final saved = (await _prefs()).getString(_key(scope, q));
    if (saved == null) return null;
    try {
      return jsonDecode(saved);
    } on FormatException {
      return null; // A copy this build cannot read counts as no copy.
    }
  }

  Future<void> write(String scope, HostCallsQuery q, Object? body) async {
    await (await _prefs()).setString(_key(scope, q), jsonEncode(body));
  }
}

typedef HostPermissionsSync = Future<void> Function({bool force});

class HostOpsRemote implements HostOpsRepository {
  HostOpsRemote(this._dio, this._cache, this._scope, {this.syncPermissions, this.backgroundAvailability = false});
  final HostPermissionsSync? syncPermissions;
  final bool backgroundAvailability;

  final Dio _dio;
  final HostCallsCache _cache;

  /// The signed-in account (public ID); null while unknown: nothing is cached then.
  final String? Function() _scope;

  @override
  Future<HostAvailability> availability() async {
    try {
      final elapsed = Stopwatch()..start();
      final res = await _dio.get<Object?>('/host/availability');
      return HostAvailability.fromJson(Json.of(res.data), responseAge: elapsed.elapsed);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostAvailability> setAvailability({
    bool? online,
    Map<HostChannel, bool> channels = const {},
    String? leaseId,
    bool renew = false,
  }) async {
    try {
      if (online == true) await syncPermissions?.call(force: !renew);
      final elapsed = Stopwatch()..start();
      final res = await _dio.post<Object?>(
        '/host/availability',
        data: {
          'online': ?online,
          if (online == true && backgroundAvailability) 'background': true,
          'lease_id': ?leaseId,
          if (renew) 'renew': true,
          if (channels.isNotEmpty) 'channels': {for (final e in channels.entries) e.key.name: e.value},
        },
      );
      return HostAvailability.fromJson(Json.of(res.data), responseAge: elapsed.elapsed);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostStats> stats() async {
    try {
      final res = await _dio.get<Object?>('/host/stats');
      return HostStats.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostCallsPage> calls(HostCallsQuery query) async {
    final scope = _scope();
    try {
      final res = await _dio.get<Object?>('/host/calls', queryParameters: query.toQuery());
      if (_scope() != scope) throw const CancelledFailure();
      final page = HostCallsPage.fromJson(Json.of(res.data));
      if (query.cursor == null && scope != null) {
        try {
          await _cache.write(scope, query, res.data);
        } on Object {
          // A copy that cannot be saved only costs the offline view.
        }
      }
      if (_scope() != scope) throw const CancelledFailure();
      return page;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostCallsPage?> cachedCalls(HostCallsQuery query) async {
    final scope = _scope();
    if (scope == null) return null;
    try {
      final body = await _cache.read(scope, query);
      if (_scope() != scope) throw const CancelledFailure();
      return body == null ? null : HostCallsPage.fromJson(Json.of(body));
    } on CancelledFailure {
      rethrow;
    } on AppFailure {
      return null;
    }
  }
}

final hostCallsCacheProvider = Provider<HostCallsCache>((ref) => HostCallsCache(SharedPreferences.getInstance));

/// Recheck OS permissions on renewal, but write only changes or an explicit Online action.
final hostPermissionsSyncProvider = Provider<HostPermissionsSync>((ref) {
  SessionInfo? lastSession;
  Set<AppPermission>? lastGranted;
  return ({bool force = false}) async {
    final permissions = ref.read(devicePermissionsProvider);
    final granted = <AppPermission>{};
    for (final permission in AppPermission.values) {
      if (await permissions.status(permission) == PermissionAnswer.granted) granted.add(permission);
    }
    final sessions = ref.read(sessionReplyProvider);
    final scope = sessions.capture();
    if (!force && scope != null && identical(scope, lastSession) && setEquals(granted, lastGranted)) return;
    final session = await ref.read(permissionsApiProvider).save(granted);
    if (!identical(sessions.capture(), scope)) throw const CancelledFailure();
    sessions.apply({'session': session.raw}, scope);
    lastSession = sessions.capture();
    lastGranted = granted;
  };
});

final hostOpsRepositoryProvider = Provider<HostOpsRepository>((ref) {
  final environment = ref.watch(appEnvironmentProvider);
  return HostOpsRemote(
    ref.watch(dioProvider),
    ref.watch(hostCallsCacheProvider),
    () {
      final shell = ref.read(shellControllerProvider);
      return shell is ShellLoaded ? shell.summary.publicId : null;
    },
    syncPermissions: ref.watch(hostPermissionsSyncProvider),
    backgroundAvailability:
        defaultTargetPlatform == TargetPlatform.android &&
        environment.backgroundCalls &&
        environment.callPush &&
        environment.voiceCalls,
  );
});
