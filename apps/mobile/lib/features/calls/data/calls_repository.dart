import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/paid_pricing.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

export 'package:dilki_mobile/features/calls/data/calls_models.dart';

/// Calls (draft contract in `tool/mock_api/modules/calls.md`, `architecture.md` §7). Shared by
/// 17 and 18 (worker ring), 19 and 20 (incall) and the billing screens. Every method throws an
/// [AppFailure]; [ApiFailure.code] carries `CALL_HOST_BUSY`, `CALL_HOST_UNAVAILABLE`,
/// `CALL_INSUFFICIENT_BALANCE`, `CALL_NOT_FOUND` or `CALL_ALREADY_ENDED`.
abstract class CallsRepository {
  /// `POST /calls`: rings [hostId] in [kind]. Answers with the call in `RINGING`.
  Future<CallSession> start({required String hostId, required CallKind kind});

  /// `GET /calls/{id}`: the call as it is now (17 polls this when no realtime event comes).
  Future<CallSession> get(String id);

  /// `POST /calls/{id}/accept`: the callee picks up (18). Answers with the call in `CONNECTING`
  /// or `ACTIVE`, in the call's own kind (a video call is never answered as voice).
  Future<CallSession> accept(String id);

  /// `POST /calls/{id}/decline`: the callee declines (18). [reason] is `DECLINED` by default,
  /// `NO_ANSWER` when 18's countdown ran out.
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined});

  /// `POST /calls/{id}/end`: the caller cancels while ringing (17) or either side hangs up.
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp});

  /// `GET /calls/{id}/summary`: end-of-call summary for user or host (23 Call Ended).
  Future<CallSummary> getSummary(String id);

  /// `POST /calls/{id}/rating`: rate the call counterpart (23 Call Ended).
  Future<void> rate(String id, CallRating rating);

  /// `POST /calls/{id}/upgrade-video`: the caller of a voice call asks the host to switch to
  /// video (20 Request Video). Answers with the request, normally `PENDING` (20.1).
  /// [ApiFailure.code]: `CALL_INSUFFICIENT_BALANCE` (under a minute of video),
  /// `CALL_UPGRADE_COOLDOWN` (with `retryAfter`), `CALL_UPGRADE_LIMIT`, `CALL_NOT_VOICE`.
  Future<VideoUpgrade> requestVideo(String id);

  /// `POST /calls/{id}/upgrade-video/cancel`: the caller withdraws the request (20.1 Cancel).
  Future<void> cancelVideoRequest(String id, {String? upgradeId});

  /// `POST /calls/{id}/upgrade-video/accept`: the host switches to video (18.1 Accept).
  /// Answers with the call, now in video.
  Future<CallSession> acceptVideoRequest(String id, {String? upgradeId});

  /// `POST /calls/{id}/upgrade-video/decline`: the host stays on voice (18.1 Decline). [timedOut]
  /// says 18.1's countdown ran out (`TIMEOUT`) rather than a tap (`DECLINED`).
  Future<void> declineVideoRequest(String id, {bool timedOut = false, String? upgradeId});
}

/// Foreground discovery capability, separate so existing isolated screen fakes stay small.
abstract interface class ActiveCallsRepository {
  Future<CallSession?> active();
}

/// One outbound screen owns one retryable dial attempt. A later screen must not
/// reuse an uncertain key from a call the user already abandoned.
abstract interface class CallAttemptLifecycle {
  Object beginStartAttempt({required String hostId, required CallKind kind});
  void endStartAttempt(Object attempt);
}

/// The realtime call events (`call.incoming`, `call.accepted`, `call.ended`,
/// `moderation.warning`). The production source is the realtime socket (Phase 6); until then
/// [NoCallEvents] delivers nothing and screens fall back to polling [CallsRepository.get].
abstract interface class CallEvents {
  /// Every call event for this user, broadcast.
  Stream<CallEvent> get events;
}

extension CallEventsFor on CallEvents {
  /// The events of one call.
  Stream<CallEvent> of(String callId) => events.where((e) => e.callId == callId);
}

/// A [CallEvents] without a transport: never emits.
class NoCallEvents implements CallEvents {
  const NoCallEvents();

  @override
  Stream<CallEvent> get events => const Stream.empty();
}

/// A [CallEvents] fed by hand: tests, and the push/socket layer once it lands.
class CallEventBus implements CallEvents {
  final _controller = StreamController<CallEvent>.broadcast();

  @override
  Stream<CallEvent> get events => _controller.stream;

  void add(CallEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> close() => _controller.close();
}

class CallsRemote implements CallsRepository, ActiveCallsRepository, CallAttemptLifecycle {
  CallsRemote(
    this._dio, {
    String Function()? idempotencyKey,
    this.localVoice = false,
    this.expectedAccountId,
    this.onSnapshot,
  }) : _key = idempotencyKey ?? (() => const Uuid().v4());

  final Dio _dio;
  final String Function() _key;
  final bool localVoice;
  final String? expectedAccountId;
  final void Function(CallSession)? onSnapshot;
  Options _options({Map<String, dynamic>? headers}) =>
      Options(headers: headers, extra: {if (expectedAccountId != null) 'expectedAccountId': expectedAccountId});
  final _pendingVideo = <String, String>{};
  final _pendingStarts = <String, _StartAttempt>{};

  @override
  Object beginStartAttempt({required String hostId, required CallKind kind}) {
    final attempt = _StartAttempt();
    _pendingStarts['$hostId:${kind.wire}'] = attempt;
    return attempt;
  }

  @override
  void endStartAttempt(Object attempt) => _pendingStarts.removeWhere((_, pending) => identical(pending, attempt));

  @override
  Future<CallSession?> active() => _call(() async {
    final videoAttempts = Map.of(_pendingVideo);
    final res = await _dio.get<Object?>('/calls/active', options: _options());
    final call = Json.of(res.data).objOrNull('call');
    if (call == null) return null;
    final snapshot = CallSession.fromJson(call);
    return _record(snapshot, videoAttempt: videoAttempts[snapshot.id]);
  });

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  static String _path(String id, [String? action]) =>
      '/calls/${Uri.encodeComponent(id)}${action == null ? '' : '/$action'}';

  CallSession _session(Object? data, {String? videoAttempt}) =>
      _record(CallSession.fromJson(Json.of(data).obj('call')), videoAttempt: videoAttempt);

  CallSession _record(CallSession call, {String? videoAttempt}) {
    if (call.ended || (call.upgrade != null && !call.upgrade!.pending)) {
      _releaseVideo(call.id, videoAttempt);
    }
    onSnapshot?.call(call);
    return call;
  }

  void _releaseVideo(String id, String? attempt) {
    if (attempt != null && _pendingVideo[id] == attempt) _pendingVideo.remove(id);
  }

  bool _definitivelyRejected(Object error) {
    final failure = AppFailure.from(error);
    return failure is ApiFailure && failure.status != null && failure.status! >= 400 && failure.status! < 500;
  }

  @override
  Future<CallSession> start({required String hostId, required CallKind kind}) => _call(() async {
    final attempt = '$hostId:${kind.wire}';
    final pending = _pendingStarts.putIfAbsent(attempt, _StartAttempt.new);
    final key = pending.key ??= _key();
    final pricing = localVoice ? await paidPricing(_dio, mode: kind.wire, accountId: expectedAccountId) : null;
    try {
      final res = await _dio.post<Object?>(
        '/calls',
        data: {
          'host_id': hostId,
          'mode': kind.wire,
          if (pricing != null) 'pricing_version': pricing.str('pricing_version'),
        },
        // A retried POST within this outbound attempt must not ring twice.
        options: _options(headers: {'Idempotency-Key': key}),
      );
      final call = _session(res.data);
      endStartAttempt(pending);
      return call;
    } on Object catch (error) {
      if (_definitivelyRejected(error)) endStartAttempt(pending);
      rethrow;
    }
  });

  @override
  Future<CallSession> get(String id) => _call(() async {
    final attempt = _pendingVideo[id];
    final res = await _dio.get<Object?>(_path(id), options: _options());
    return _session(res.data, videoAttempt: attempt);
  });

  @override
  Future<CallSession> accept(String id) => _call(() async {
    final attempt = _pendingVideo[id];
    final res = await _dio.post<Object?>(_path(id, 'accept'), options: _options());
    return _session(res.data, videoAttempt: attempt);
  });

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) => _call(() async {
    await _dio.post<Object?>(_path(id, 'decline'), data: {'reason': reason.wire}, options: _options());
  });

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) => _call(() async {
    final attempt = _pendingVideo[id];
    // BLOCKED is a server decision. Recovery may acknowledge it but cannot invent that reason.
    final requested = reason == CallEndReason.blocked ? CallEndReason.hungUp : reason;
    final res = await _dio.post<Object?>(_path(id, 'end'), data: {'reason': requested.wire}, options: _options());
    return _session(res.data, videoAttempt: attempt);
  });

  @override
  Future<CallSummary> getSummary(String id) => _call(() async {
    if (localVoice) {
      final call = await get(id);
      if (call.paid) {
        final response = await _dio.get<Object?>(_path(id, 'summary'), options: _options());
        return CallSummary.fromJson(Json.of(response.data).obj('summary'));
      }
      if (!call.nonBillable || !call.ended || call.role == null) {
        throw const ContractFailure('Expected an authoritative ended non-billable call');
      }
      return CallSummary(
        callId: call.id,
        role: call.role!,
        counterpart: CallSummaryPeer(name: call.peer.name, photoUrl: call.peer.photoUrl, id: call.peer.id),
        durationSeconds: call.durationSeconds,
        rateable: false,
        nonBillable: true,
        endReason: call.endReason,
        kind: call.kind,
      );
    }
    final res = await _dio.get<Object?>(_path(id, 'summary'), options: _options());
    return CallSummary.fromJson(Json.of(res.data).obj('summary'));
  });

  @override
  Future<void> rate(String id, CallRating rating) => _call(() async {
    await _dio.post<Object?>(_path(id, 'rating'), data: rating.toJson(), options: _options());
  });

  @override
  Future<VideoUpgrade> requestVideo(String id) => _call(() async {
    final attempt = _pendingVideo.putIfAbsent(id, _key);
    try {
      final res = await _dio.post<Object?>(
        _path(id, 'upgrade-video'),
        // A retried POST must not count as a second request (the server allows 3 per call).
        options: _options(headers: {'Idempotency-Key': attempt}),
      );
      final upgrade = VideoUpgrade.fromJson(Json.of(res.data).obj('upgrade'));
      _releaseVideo(id, attempt);
      return upgrade;
    } on Object catch (error) {
      if (_definitivelyRejected(error)) _releaseVideo(id, attempt);
      rethrow;
    }
  });

  @override
  Future<void> cancelVideoRequest(String id, {String? upgradeId}) => _call(() async {
    final attempt = _pendingVideo[id];
    await _dio.post<Object?>(
      _path(id, 'upgrade-video/cancel'),
      data: localVoice ? {'upgrade_id': upgradeId} : null,
      options: _options(),
    );
    _releaseVideo(id, attempt);
  });

  @override
  Future<CallSession> acceptVideoRequest(String id, {String? upgradeId}) => _call(() async {
    final attempt = _pendingVideo[id];
    final res = await _dio.post<Object?>(
      _path(id, 'upgrade-video/accept'),
      data: localVoice ? {'upgrade_id': upgradeId} : null,
      options: _options(),
    );
    return _session(res.data, videoAttempt: attempt);
  });

  @override
  Future<void> declineVideoRequest(String id, {bool timedOut = false, String? upgradeId}) => _call(() async {
    await _dio.post<Object?>(
      _path(id, 'upgrade-video/decline'),
      data: localVoice ? {'upgrade_id': upgradeId} : {'reason': timedOut ? 'TIMEOUT' : 'DECLINED'},
      options: _options(),
    );
  });
}

class _StartAttempt {
  String? key;
}

final callsRepositoryProvider = Provider<CallsRepository>((ref) {
  final tracker = ref.watch(callSessionTrackerProvider.notifier);
  var alive = true;
  ref.onDispose(() => alive = false);
  return CallsRemote(
    ref.watch(dioProvider),
    localVoice: ref.watch(appEnvironmentProvider).voiceCalls,
    expectedAccountId: ref.watch(chatAccountProvider),
    onSnapshot: (call) {
      if (alive && ref.mounted) tracker.record(call);
    },
  );
});

/// Override with the realtime source (or a [CallEventBus] in tests).
final callEventsProvider = Provider<CallEvents>((ref) {
  if (!ref.watch(appEnvironmentProvider).voiceCalls) return const NoCallEvents();
  final bus = CallEventBus();
  ref.onDispose(bus.close);
  return bus;
});

/// A local hang-up/decline stays dismissed through uncertain HTTP responses. Foreground
/// recovery retries the command instead of reopening a call the person already left.
final callDismissalsProvider = Provider<Map<String, CallEndReason>>((ref) => {});
