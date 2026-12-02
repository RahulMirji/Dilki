import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_screen.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/history/history_controller.dart';
import 'package:dilki_mobile/features/host_ops/history/history_screen.dart';
import 'package:dilki_mobile/features/host_ops/history/history_view.dart';
import 'package:dilki_mobile/features/onboarding/permissions/data/permissions_api.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ------------------------------------------------------------------ fixtures

Map<String, Object?> _availabilityJson({
  bool online = false,
  bool onCall = false,
  bool voice = true,
  bool video = true,
  bool chat = false,
  List<String> languages = const ['Hindi', 'English'],
  bool terms = true,
  Object? autoOffline,
}) => {
  'owned_by_this_device': true,
  'lease_id': '00000000-0000-4000-8000-000000000001',
  'expires_at': online ? '2026-11-28T00:00:45Z' : null,
  'server_time': '2026-11-28T00:00:00Z',
  'online': online,
  'on_call': onCall,
  'channels': {'voice': voice, 'video': video, 'chat': chat},
  'requirements': {
    'languages': languages,
    'terms_accepted': terms,
    'languages_confirmed': languages.isNotEmpty,
    'missing': <String>[],
  },
  'auto_offline': autoOffline,
};

const _statsJson = <String, Object?>{
  'available': true,
  'today': {'diamonds': 480, 'calls_completed': 12, 'talk_seconds': 4800, 'missed_calls': 1},
};

Map<String, Object?> _answeredJson({String id = 'c1', String name = 'Rohan_K', int earned = 360}) => {
  'id': id,
  'caller': {'name': name, 'photo_url': null},
  'started_at': '2026-10-09T10:42:00Z',
  'kind': 'VIDEO',
  'status': 'ANSWERED',
  'duration_seconds': 750,
  'earned': earned,
  'gross': earned,
  'commission_percent': 30,
  'commission': 108,
  'net': 252,
};

Map<String, Object?> _missedJson({String id = 'c2'}) => {
  'id': id,
  'caller': {'name': 'Arjun.S', 'photo_url': null},
  'started_at': '2026-10-09T08:02:00Z',
  'kind': 'VOICE',
  'status': 'MISSED',
};

Map<String, Object?> _pageJson(List<Map<String, Object?>> items, {String? next}) => {
  'items': items,
  'next_cursor': next,
};

Map<String, Object?> _nonBillableCallJson({String status = 'ANSWERED', String id = 'c1'}) => {
  ..._answeredJson(id: id),
  'status': status,
  'end_reason': status == 'INTERRUPTED' ? 'DROPPED' : 'HUNG_UP',
  'earnings_available': false,
  'earned': null,
  'gross': null,
  'commission_percent': null,
  'commission': null,
  'net': null,
};

HostAvailability _availability({
  bool online = false,
  bool onCall = false,
  bool voice = true,
  bool video = true,
  bool chat = false,
  List<String> languages = const ['Hindi', 'English'],
  bool terms = true,
}) => HostAvailability.fromJson(
  Json.of(
    _availabilityJson(
      online: online,
      onCall: onCall,
      voice: voice,
      video: video,
      chat: chat,
      languages: languages,
      terms: terms,
    ),
  ),
);

final _stats = HostStats.fromJson(Json.of(_statsJson));
HostCallsPage _page(List<Map<String, Object?>> items, {String? next}) =>
    HostCallsPage.fromJson(Json.of(_pageJson(items, next: next)));

// ------------------------------------------------------------------ fakes

/// A Dio adapter that records each request and answers with the next prepared response.
class _Server implements HttpClientAdapter {
  final answers = <(int, Object?)>[];
  final requests = <RequestOptions>[];
  Future<void> Function()? beforeResponse;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await beforeResponse?.call();
    final (status, body) = answers.removeAt(0);
    if (status == 0) throw DioException.connectionError(requestOptions: options, reason: 'offline');
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeRepo implements HostOpsRepository {
  Future<HostAvailability> Function() onAvailability = () async => _availability();
  Future<HostAvailability> Function({bool? online, Map<HostChannel, bool> channels}) onSet =
      ({online, channels = const {}}) async => _availability(online: online ?? false);
  Future<HostStats> Function() onStats = () async => _stats;
  Future<HostCallsPage> Function(HostCallsQuery q) onCalls = (_) async => _page([_answeredJson()]);
  Future<HostCallsPage?> Function(HostCallsQuery q) onCached = (_) async => null;
  final queries = <HostCallsQuery>[];
  final sets = <({bool? online, Map<HostChannel, bool> channels, String? leaseId, bool renew})>[];

  @override
  Future<HostAvailability> availability() => onAvailability();

  @override
  Future<HostAvailability> setAvailability({
    bool? online,
    Map<HostChannel, bool> channels = const {},
    String? leaseId,
    bool renew = false,
  }) {
    sets.add((online: online, channels: channels, leaseId: leaseId, renew: renew));
    return onSet(online: online, channels: channels);
  }

  @override
  Future<HostStats> stats() => onStats();

  @override
  Future<HostCallsPage> calls(HostCallsQuery query) {
    queries.add(query);
    return onCalls(query);
  }

  @override
  Future<HostCallsPage?> cachedCalls(HostCallsQuery query) => onCached(query);
}

class _FakePermissions implements DevicePermissions {
  _FakePermissions(this.answers);

  final Map<AppPermission, PermissionAnswer> answers;
  var settingsOpened = 0;

  @override
  Future<PermissionAnswer> status(AppPermission permission) async => answers[permission]!;

  @override
  Future<PermissionAnswer> request(AppPermission permission) async => answers[permission]!;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class _PermissionsApi extends PermissionsApi {
  _PermissionsApi() : super(Dio());
  int writes = 0;
  @override
  Future<SessionInfo> save(Set<AppPermission> granted) async {
    writes++;
    return SessionInfo.fromJson(
      Json.of({
        'status': 'ACTIVE',
        'role': 'HOST',
        'onboarding_step': 'DONE',
        'legal_acceptance_required': false,
        'strike_pending': false,
      }),
    );
  }
}

final _allGranted = {for (final p in AppPermission.values) p: PermissionAnswer.granted};

ProviderContainer _container(_FakeRepo repo, {_FakePermissions? permissions}) {
  final c = ProviderContainer(
    overrides: [
      hostOpsRepositoryProvider.overrideWithValue(repo),
      hostPermissionsSyncProvider.overrideWithValue(({bool force = false}) async {}),
      devicePermissionsProvider.overrideWithValue(permissions ?? _FakePermissions(_allGranted)),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ],
    retry: (_, _) => null,
  );
  addTearDown(c.dispose);
  return c;
}

DashboardLoaded _loaded(ProviderContainer c) => c.read(dashboardControllerProvider) as DashboardLoaded;

Future<DashboardController> _dashboard(ProviderContainer c) async {
  c.listen(dashboardControllerProvider, (_, _) {});
  await pumpEventQueue();
  return c.read(dashboardControllerProvider.notifier);
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  testWidgets('online host heartbeats survive tab navigation and stop on background or sign-out', (tester) async {
    final repo = _FakeRepo();
    final container = ProviderContainer(
      overrides: [
        hostOpsRepositoryProvider.overrideWithValue(repo),
        devicePermissionsProvider.overrideWithValue(_FakePermissions(_allGranted)),
      ],
    );
    try {
      container
          .read(sessionProvider.notifier)
          .set(
            const SessionInfo(
              status: AccountStatus.active,
              role: UserRole.host,
              onboardingStep: OnboardingStep.done,
              legalAcceptanceRequired: false,
              strikePending: false,
              hostStage: HostOnboardingStage.active,
            ),
          );
      final subscription = container.listen(dashboardControllerProvider, (_, _) {});
      await tester.pump();
      final controller = container.read(dashboardControllerProvider.notifier);
      expect(await controller.setMaster(true), MasterResult.done);
      subscription.close();
      await tester.pump();
      await tester.pump(DashboardController.heartbeatEvery);
      expect(repo.sets, hasLength(2));
      controller.setActive(false);
      await tester.pump(const Duration(seconds: 30));
      expect(repo.sets, hasLength(2));
      container.read(sessionProvider.notifier).clear();
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(repo.sets, hasLength(2));
    } finally {
      container.dispose();
      await tester.pump();
    }
  });

  // ---------------------------------------------------------------- models
  group('HostAvailability', () {
    test('parses the contract', () {
      final a = HostAvailability.fromJson(Json.of(_availabilityJson(online: true, autoOffline: {'missed_calls': 3})));
      expect(a.online, isTrue);
      expect(a.voice, isTrue);
      expect(a.chat, isFalse);
      expect(a.requirements.languages, ['Hindi', 'English']);
      expect(a.requirements.complete, isTrue);
      expect(a.autoOffline!.missedCalls, 3);
      expect(a.canTakeCalls, isTrue);
    });

    test('parses a thirty-minute background deadline and preserves it across channel changes', () {
      final body = _availabilityJson(online: true)
        ..['expires_at'] = '2026-11-28T00:30:00Z'
        ..['background_expires_at'] = '2026-11-28T00:30:00Z'
        ..['background_reason'] = null;
      final availability = HostAvailability.fromJson(Json.of(body), responseAge: const Duration(seconds: 2));
      expect(availability.leaseRemaining, const Duration(minutes: 29, seconds: 58));
      expect(availability.backgroundExpiresAt, DateTime.utc(2026, 11, 28, 0, 30));
      expect(availability.backgroundReason, isNull);
      expect(availability.withChannel(HostChannel.video, false).backgroundExpiresAt, availability.backgroundExpiresAt);
      expect(availability.withOnline(false).backgroundExpiresAt, isNull);
      expect(availability.withOnline(false).leaseRemaining, isNull);
    });

    test('a missing push route remains distinct from expired availability', () {
      for (final reason in ['PUSH_UNAVAILABLE', 'EXPIRED']) {
        final body = _availabilityJson()
          ..['background_expires_at'] = null
          ..['background_reason'] = reason;
        final availability = HostAvailability.fromJson(Json.of(body));
        expect(availability.backgroundReason, reason);
        expect(availability.backgroundExpiresAt, isNull);
        expect(availability.online, isFalse);
      }
    });

    test('no voice and no video cannot take calls; chat alone does not count', () {
      expect(_availability(voice: false, video: false, chat: true).canTakeCalls, isFalse);
      expect(_availability(voice: false).canTakeCalls, isTrue);
    });

    test('requirements are not complete without a language or the terms', () {
      expect(_availability(languages: const []).requirements.complete, isFalse);
      expect(_availability(terms: false).requirements.complete, isFalse);
    });

    test('withChannel changes one channel only', () {
      final a = _availability().withChannel(HostChannel.chat, true);
      expect([a.voice, a.video, a.chat], [true, true, true]);
    });

    for (final key in ['online', 'on_call', 'channels', 'requirements']) {
      test('missing $key is a ContractFailure', () {
        final j = _availabilityJson()..remove(key);
        expect(() => HostAvailability.fromJson(Json.of(j)), throwsA(isA<ContractFailure>()));
      });
    }
    test('auto_offline may be absent', () {
      final j = _availabilityJson()..remove('auto_offline');
      expect(HostAvailability.fromJson(Json.of(j)).autoOffline, isNull);
    });
    test('a channel missing from channels is a ContractFailure', () {
      final j = _availabilityJson();
      (j['channels']! as Map).remove('chat');
      expect(() => HostAvailability.fromJson(Json.of(j)), throwsA(isA<ContractFailure>()));
    });
    test('auto_offline with no missed calls is a ContractFailure', () {
      expect(
        () => HostAvailability.fromJson(Json.of(_availabilityJson(autoOffline: {'missed_calls': 0}))),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  group('HostStats', () {
    test('parses the contract', () {
      expect(_stats.diamonds, 480);
      expect(_stats.talkSeconds, 4800);
    });
    test('activity can be measured while legacy availability and earnings remain unavailable', () {
      final stats = HostStats.fromJson(
        Json.of({..._statsJson, 'available': false, 'activity_available': true, 'earnings_available': false}),
      );
      expect(stats.available, isFalse);
      expect(stats.activityAvailable, isTrue);
      expect(stats.earningsAvailable, isFalse);
      expect(stats.callsCompleted, 12);
      expect(stats.talkSeconds, 4800);
      expect(stats.missedCalls, 1);
    });

    for (final key in ['diamonds', 'calls_completed', 'talk_seconds', 'missed_calls']) {
      test('missing $key is a ContractFailure', () {
        final today = Map<String, Object?>.of((_statsJson['today']! as Map).cast<String, Object?>())..remove(key);
        expect(() => HostStats.fromJson(Json.of({'today': today})), throwsA(isA<ContractFailure>()));
      });
    }
    test('a negative number is a ContractFailure', () {
      expect(
        () => HostStats.fromJson(
          Json.of({
            'today': {'diamonds': -1, 'calls_completed': 0, 'talk_seconds': 0, 'missed_calls': 0},
          }),
        ),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  group('HostCall', () {
    test('an answered call has duration and earnings', () {
      final c = HostCall.fromJson(Json.of(_answeredJson()));
      expect(c.status, HostCallStatus.answered);
      expect(c.kind, HostCallKind.video);
      expect(c.durationSeconds, 750);
      expect(c.earnings!.commissionPercent, 30);
      expect(c.earnings!.net, 252);
    });
    test('an explicitly non-billable answered call retains duration with no earnings', () {
      final call = HostCall.fromJson(Json.of(_nonBillableCallJson()));
      expect(call.status, HostCallStatus.answered);
      expect(call.durationSeconds, 750);
      expect(call.endReason, 'HUNG_UP');
      expect(call.earnings, isNull);
    });

    test('persisted failure outcomes parse and use distinct display labels', () {
      final outcomes = {
        'CANCELLED': (HostCallStatus.cancelled, en.callHistoryCancelled),
        'FAILED': (HostCallStatus.failed, en.callHistoryFailed),
        'INTERRUPTED': (HostCallStatus.interrupted, en.callHistoryInterrupted),
        'UNAVAILABLE': (HostCallStatus.unavailable, en.callHistoryUnavailable),
      };
      for (final entry in outcomes.entries) {
        final call = HostCall.fromJson(Json.of(_nonBillableCallJson(status: entry.key)));
        expect(call.status, entry.value.$1);
        expect(hostCallStatusLabel(en, call.status), entry.value.$2);
        expect(call.durationSeconds, entry.key == 'INTERRUPTED' ? 750 : null);
        expect(call.earnings, isNull);
      }
    });

    test('an unavailable call retains recorded connected duration without earnings', () {
      final body = _nonBillableCallJson(status: 'UNAVAILABLE')
        ..['connected_at'] = '2026-10-09T10:42:00Z'
        ..['ended_at'] = '2026-10-09T10:42:42Z'
        ..['duration_seconds'] = 42
        ..['end_reason'] = 'UNAVAILABLE';
      final call = HostCall.fromJson(Json.of(body));
      expect(call.status, HostCallStatus.unavailable);
      expect(call.durationSeconds, 42);
      expect(call.endReason, 'UNAVAILABLE');
      expect(call.earnings, isNull);
    });

    test('a missed call has no duration and no earnings', () {
      final c = HostCall.fromJson(Json.of(_missedJson()));
      expect(c.durationSeconds, isNull);
      expect(c.earnings, isNull);
    });
    for (final key in ['id', 'caller', 'started_at', 'kind', 'status']) {
      test('missing $key is a ContractFailure', () {
        final j = _answeredJson()..remove(key);
        expect(() => HostCall.fromJson(Json.of(j)), throwsA(isA<ContractFailure>()));
      });
    }
    for (final key in ['duration_seconds', 'earned', 'gross', 'commission_percent', 'commission', 'net']) {
      test('an answered call without $key is a ContractFailure', () {
        final j = _answeredJson()..remove(key);
        expect(() => HostCall.fromJson(Json.of(j)), throwsA(isA<ContractFailure>()));
      });
    }
    test('an unknown status or kind is a ContractFailure', () {
      expect(() => HostCall.fromJson(Json.of(_answeredJson()..['status'] = 'LOST')), throwsA(isA<ContractFailure>()));
      expect(() => HostCall.fromJson(Json.of(_answeredJson()..['kind'] = 'FAX')), throwsA(isA<ContractFailure>()));
    });
    test('started_at that is not a date is a ContractFailure', () {
      expect(
        () => HostCall.fromJson(Json.of(_answeredJson()..['started_at'] = 'soon')),
        throwsA(isA<ContractFailure>()),
      );
    });
    test('a page needs items; next_cursor may be null', () {
      expect(() => HostCallsPage.fromJson(Json.of({'next_cursor': null})), throwsA(isA<ContractFailure>()));
      expect(HostCallsPage.fromJson(Json.of({'items': <Object?>[], 'next_cursor': null})).nextCursor, isNull);
    });
  });

  group('HostCallsQuery', () {
    test('writes only what is set, dates as YYYY-MM-DD', () {
      expect(const HostCallsQuery().toQuery(), isEmpty);
      final q = HostCallsQuery(
        status: HostCallStatus.missed,
        from: DateTime(2026, 10, 2, 23),
        to: DateTime(2026, 1, 9),
        cursor: 'c',
      );
      expect(q.toQuery(), {'status': 'MISSED', 'from': '2026-10-02', 'to': '2026-01-09', 'cursor': 'c'});
    });
    test('firstPage drops the cursor, after keeps the filters', () {
      final q = HostCallsQuery(status: HostCallStatus.answered, cursor: 'x');
      expect(q.firstPage().toQuery(), {'status': 'ANSWERED'});
      expect(q.firstPage().after('y').toQuery(), {'status': 'ANSWERED', 'cursor': 'y'});
    });
  });

  test('permission sync skips unchanged renewals but persists revocations and explicit Online checks', () async {
    final permissions = _FakePermissions({..._allGranted});
    final api = _PermissionsApi();
    final c = ProviderContainer(
      overrides: [
        devicePermissionsProvider.overrideWithValue(permissions),
        permissionsApiProvider.overrideWithValue(api),
      ],
    );
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).set(_activeHost);
    final sync = c.read(hostPermissionsSyncProvider);
    await sync(force: true);
    await sync();
    await sync();
    expect(api.writes, 1);
    permissions.answers[AppPermission.microphone] = PermissionAnswer.denied;
    await sync();
    expect(api.writes, 2);
    await sync(force: true);
    expect(api.writes, 3);
  });

  // ---------------------------------------------------------------- repository
  group('HostOpsRemote', () {
    late _Server server;
    late HostOpsRemote repo;
    String? scope;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      server = _Server();
      scope = '4821930';
      repo = HostOpsRemote(
        Dio(BaseOptions(baseUrl: 'http://mock.test/v1'))..httpClientAdapter = server,
        HostCallsCache(SharedPreferences.getInstance),
        () => scope,
      );
    });

    test('availability reads GET /host/availability', () async {
      server.answers.add((200, _availabilityJson(online: true)));
      expect((await repo.availability()).online, isTrue);
      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.path, '/host/availability');
    });

    test('setAvailability posts only what is set', () async {
      server.answers
        ..add((200, _availabilityJson(online: true)))
        ..add((200, _availabilityJson(chat: true)));
      await repo.setAvailability(online: true);
      expect(server.requests.last.data, {'online': true});
      await repo.setAvailability(channels: {HostChannel.chat: true});
      expect(server.requests.last.data, {
        'channels': {'chat': true},
      });
    });

    test('background opt-in accompanies Online and renewal, never Offline or channel-only writes', () async {
      final remote = HostOpsRemote(
        Dio(BaseOptions(baseUrl: 'http://mock.test/v1'))..httpClientAdapter = server,
        HostCallsCache(SharedPreferences.getInstance),
        () => scope,
        backgroundAvailability: true,
      );
      server.answers.addAll(List.generate(4, (_) => (200, _availabilityJson(online: true))));
      await remote.setAvailability(online: true);
      await remote.setAvailability(online: true, leaseId: 'lease', renew: true);
      await remote.setAvailability(online: false, leaseId: 'lease');
      await remote.setAvailability(channels: {HostChannel.video: false});
      expect(server.requests.map((request) => request.data).toList(), [
        {'online': true, 'background': true},
        {'online': true, 'background': true, 'lease_id': 'lease', 'renew': true},
        {'online': false, 'lease_id': 'lease'},
        {
          'channels': {'video': false},
        },
      ]);
    });

    test('heartbeat posts the lease token and explicit renewal without changing channels', () async {
      server.answers.add((200, _availabilityJson(online: true)));
      await repo.setAvailability(online: true, leaseId: '00000000-0000-4000-8000-000000000001', renew: true);
      expect(server.requests.single.data, {
        'online': true,
        'lease_id': '00000000-0000-4000-8000-000000000001',
        'renew': true,
      });
    });

    test('heartbeats request cached permission checks and channel toggles skip permission sync', () async {
      final forces = <bool>[];
      final remote = HostOpsRemote(
        Dio(BaseOptions(baseUrl: 'http://mock.test/v1'))..httpClientAdapter = server,
        HostCallsCache(SharedPreferences.getInstance),
        () => scope,
        syncPermissions: ({bool force = false}) async => forces.add(force),
      );
      server.answers.addAll(List.generate(3, (_) => (200, _availabilityJson(online: true))));
      await remote.setAvailability(online: true);
      await remote.setAvailability(online: true, leaseId: 'lease', renew: true);
      await remote.setAvailability(channels: {HostChannel.video: false});
      expect(forces, [true, false]);
    });

    test('HOST_NOT_READY comes out as an ApiFailure with the code', () async {
      server.answers.add((
        409,
        {
          'error': {'code': 'HOST_NOT_READY', 'message': 'no'},
        },
      ));
      await expectLater(
        repo.setAvailability(online: true),
        throwsA(isA<ApiFailure>().having((e) => e.code, 'code', HostOpsRepository.notReadyCode)),
      );
    });

    test('a body that breaks the contract is a ContractFailure', () async {
      server.answers
        ..add((200, _availabilityJson()..remove('requirements')))
        ..add((200, {'today': <String, Object?>{}}));
      await expectLater(repo.availability(), throwsA(isA<ContractFailure>()));
      await expectLater(repo.stats(), throwsA(isA<ContractFailure>()));
    });

    test('a lost connection is a NetworkFailure', () async {
      server.answers.add((0, null));
      await expectLater(repo.stats(), throwsA(isA<NetworkFailure>()));
    });

    test('calls sends the filters and the cursor', () async {
      server.answers.add((200, _pageJson([_answeredJson()], next: 'n1')));
      final page = await repo.calls(
        HostCallsQuery(status: HostCallStatus.answered, from: DateTime(2026, 10, 2), cursor: 'c0'),
      );
      expect(server.requests.single.queryParameters, {'status': 'ANSWERED', 'from': '2026-10-02', 'cursor': 'c0'});
      expect(page.nextCursor, 'n1');
    });

    test('the first page is saved for the account and filter; later pages are not', () async {
      server.answers
        ..add((200, _pageJson([_answeredJson()], next: 'n1')))
        ..add((200, _pageJson([_missedJson()])))
        ..add((200, _pageJson([_missedJson(id: 'm9')])));
      await repo.calls(const HostCallsQuery());
      await repo.calls(const HostCallsQuery().after('n1'));
      await repo.calls(const HostCallsQuery(status: HostCallStatus.missed));
      final all = await repo.cachedCalls(const HostCallsQuery());
      expect(all!.items.single.id, 'c1');
      expect(all.nextCursor, 'n1');
      final missed = await repo.cachedCalls(const HostCallsQuery(status: HostCallStatus.missed));
      expect(missed!.items.single.id, 'm9');
      expect(await repo.cachedCalls(const HostCallsQuery(status: HostCallStatus.rejected)), isNull);
    });

    test('an account switch cancels a delayed history response before it can return or enter another cache', () async {
      final requested = Completer<void>();
      final release = Completer<void>();
      server.beforeResponse = () async {
        requested.complete();
        await release.future;
      };
      server.answers.add((200, _pageJson([_answeredJson(id: 'account-a-call')])));
      final pending = repo.calls(const HostCallsQuery());
      final cancelled = expectLater(pending, throwsA(isA<CancelledFailure>()));
      await requested.future;
      scope = '999';
      release.complete();
      await cancelled;
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
      scope = '4821930';
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
    });

    test('a cached history read cannot finish into a different account after storage waits', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('dilki.hostcalls.4821930.', jsonEncode(_pageJson([_answeredJson(id: 'account-a-call')])));
      final reading = Completer<void>();
      final release = Completer<void>();
      final remote = HostOpsRemote(
        Dio(BaseOptions(baseUrl: 'http://mock.test/v1'))..httpClientAdapter = server,
        HostCallsCache(() async {
          reading.complete();
          await release.future;
          return prefs;
        }),
        () => scope,
      );
      final pending = remote.cachedCalls(const HostCallsQuery());
      final cancelled = expectLater(pending, throwsA(isA<CancelledFailure>()));
      await reading.future;
      scope = '999';
      release.complete();
      await cancelled;
    });

    test('another account sees no saved copy', () async {
      server.answers.add((200, _pageJson([_answeredJson()])));
      await repo.calls(const HostCallsQuery());
      scope = '999';
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
    });

    test('nothing is saved while the account is unknown, and a failed call saves nothing', () async {
      scope = null;
      server.answers.add((200, _pageJson([_answeredJson()])));
      await repo.calls(const HostCallsQuery());
      scope = '4821930';
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
      server.answers.add((500, null));
      await expectLater(repo.calls(const HostCallsQuery()), throwsA(isA<AppFailure>()));
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
    });

    test('a saved copy that cannot be read counts as none', () async {
      SharedPreferences.setMockInitialValues({'dilki.hostcalls.4821930.': 'not json'});
      expect(await repo.cachedCalls(const HostCallsQuery()), isNull);
    });
  });

  // ---------------------------------------------------------------- dashboard controller
  group('DashboardController', () {
    late _FakeRepo repo;
    late ProviderContainer c;
    setUp(() {
      repo = _FakeRepo();
      c = _container(repo);
    });

    test('loading, then loaded with the permissions', () async {
      c.listen(dashboardControllerProvider, (_, _) {});
      expect(c.read(dashboardControllerProvider), isA<DashboardLoading>());
      await pumpEventQueue();
      final s = _loaded(c);
      expect(s.stats!.diamonds, 480);
      expect(s.permissionsDone, isTrue);
      expect(s.readyToGoOnline, isTrue);
    });

    test('a failed first load is the error state; Try again loads', () async {
      var fail = true;
      repo.onAvailability = () async => fail ? throw const NetworkFailure() : _availability();
      final ctrl = await _dashboard(c);
      expect(c.read(dashboardControllerProvider), isA<DashboardFailed>());
      fail = false;
      await ctrl.load();
      expect(c.read(dashboardControllerProvider), isA<DashboardLoaded>());
    });

    test('a failed reload keeps the loaded dashboard', () async {
      final ctrl = await _dashboard(c);
      repo.onStats = () async => throw const NetworkFailure();
      await ctrl.refresh();
      expect(c.read(dashboardControllerProvider), isA<DashboardLoaded>());
    });

    test('the auto offline notice is kept until the host goes online', () async {
      var first = true;
      repo.onAvailability = () async {
        final j = _availabilityJson(autoOffline: first ? {'missed_calls': 3} : null);
        first = false;
        return HostAvailability.fromJson(Json.of(j));
      };
      repo.onSet = ({online, channels = const {}}) async => _availability(online: true);
      final ctrl = await _dashboard(c);
      expect(_loaded(c).notice!.missedCalls, 3);
      await ctrl.refresh();
      expect(_loaded(c).notice!.missedCalls, 3);
      await ctrl.setMaster(true);
      expect(_loaded(c).notice, isNull);
    });

    test('going online posts online and shows the server state', () async {
      repo.onSet = ({online, channels = const {}}) async => _availability(online: true);
      final ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(true), MasterResult.done);
      expect(repo.sets.single.online, isTrue);
      expect(_loaded(c).availability.online, isTrue);
      expect(_loaded(c).saving, isFalse);
    });

    test('going offline posts online false', () async {
      repo.onAvailability = () async => _availability(online: true);
      repo.onSet = ({online, channels = const {}}) async => _availability();
      final ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(false), MasterResult.done);
      expect(repo.sets.single.online, isFalse);
      expect(_loaded(c).availability.online, isFalse);
    });

    test('going online with a permission missing is blocked without a request', () async {
      final perms = _FakePermissions({..._allGranted, AppPermission.microphone: PermissionAnswer.denied});
      final ctrl = await _dashboard(_container(repo, permissions: perms));
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(repo.sets, isEmpty);
    });

    test('going online without a language or the terms is blocked without a request', () async {
      repo.onAvailability = () async => _availability(languages: const []);
      final ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(repo.sets, isEmpty);
    });

    test('HOST_NOT_READY from the server is blocked, the switch goes back and the object is read again', () async {
      var reads = 0;
      repo.onAvailability = () async {
        reads++;
        return _availability();
      };
      repo.onSet = ({online, channels = const {}}) async =>
          throw const ApiFailure(status: 409, code: HostOpsRepository.notReadyCode);
      final ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(_loaded(c).availability.online, isFalse);
      expect(_loaded(c).saveFailed, isFalse);
      expect(reads, 2);
    });

    test('a failed change goes back and says so; the banner can be cleared', () async {
      repo.onSet = ({online, channels = const {}}) async => throw const NetworkFailure();
      final ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(true), MasterResult.failed);
      expect(_loaded(c).availability.online, isFalse);
      expect(_loaded(c).saveFailed, isTrue);
      expect(_loaded(c).saving, isFalse);
      ctrl.clearSaveFailed();
      expect(_loaded(c).saveFailed, isFalse);
    });

    test('the master switch does nothing during a call, with Voice and Video off, or when unchanged', () async {
      repo.onAvailability = () async => _availability(online: true, onCall: true);
      var ctrl = await _dashboard(c);
      expect(await ctrl.setMaster(false), MasterResult.done);
      expect(repo.sets, isEmpty);

      repo.onAvailability = () async => _availability(voice: false, video: false);
      ctrl = await _dashboard(_container(repo));
      expect(await ctrl.setMaster(true), MasterResult.done);
      expect(repo.sets, isEmpty);

      repo.onAvailability = () async => _availability();
      ctrl = await _dashboard(_container(repo));
      expect(await ctrl.setMaster(false), MasterResult.done);
      expect(repo.sets, isEmpty);
    });

    test('a channel change is applied at once and kept when the server agrees', () async {
      final answer = Completer<HostAvailability>();
      repo.onSet = ({online, channels = const {}}) => answer.future;
      final ctrl = await _dashboard(c);
      final done = ctrl.setChannel(HostChannel.chat, true);
      expect(_loaded(c).availability.chat, isTrue);
      expect(_loaded(c).saving, isTrue);
      answer.complete(_availability(chat: true));
      await done;
      expect(_loaded(c).availability.chat, isTrue);
      expect(_loaded(c).saving, isFalse);
      expect(repo.sets.single.channels, {HostChannel.chat: true});
    });

    test('a failed channel change goes back', () async {
      repo.onSet = ({online, channels = const {}}) async => throw const NetworkFailure();
      final ctrl = await _dashboard(c);
      await ctrl.setChannel(HostChannel.chat, true);
      expect(_loaded(c).availability.chat, isFalse);
      expect(_loaded(c).saveFailed, isTrue);
    });

    test('a second change waits while one is on its way; an unchanged channel sends nothing', () async {
      final answer = Completer<HostAvailability>();
      repo.onSet = ({online, channels = const {}}) => answer.future;
      final ctrl = await _dashboard(c);
      final first = ctrl.setChannel(HostChannel.chat, true);
      await ctrl.setChannel(HostChannel.video, false);
      await ctrl.setChannel(HostChannel.voice, true);
      answer.complete(_availability(chat: true));
      await first;
      expect(repo.sets, hasLength(1));
      expect(_loaded(c).availability.video, isTrue);
    });

    test('requestPermissions asks for the missing ones and answers the first blocked', () async {
      final perms = _FakePermissions({
        AppPermission.camera: PermissionAnswer.granted,
        AppPermission.microphone: PermissionAnswer.blocked,
        AppPermission.notifications: PermissionAnswer.denied,
      });
      final container = _container(repo, permissions: perms);
      final ctrl = await _dashboard(container);
      expect(await ctrl.requestPermissions(), AppPermission.microphone);
      expect(_loaded(container).permissionsDone, isFalse);
    });

    test('requestPermissions answers null when all are granted; openSettings re-reads', () async {
      final perms = _FakePermissions({..._allGranted, AppPermission.camera: PermissionAnswer.blocked});
      final container = _container(repo, permissions: perms);
      final ctrl = await _dashboard(container);
      expect(_loaded(container).granted, isNot(contains(AppPermission.camera)));
      perms.answers[AppPermission.camera] = PermissionAnswer.granted;
      await ctrl.openSettings();
      expect(perms.settingsOpened, 1);
      expect(_loaded(container).permissionsDone, isTrue);
      expect(await ctrl.requestPermissions(), isNull);
    });
  });

  // ---------------------------------------------------------------- history controller
  group('HistoryController', () {
    late _FakeRepo repo;
    late ProviderContainer c;
    setUp(() {
      repo = _FakeRepo();
      c = _container(repo);
    });

    Future<HistoryController> started() async {
      c.listen(historyControllerProvider, (_, _) {});
      await pumpEventQueue();
      return c.read(historyControllerProvider.notifier);
    }

    HistoryLoaded body() => c.read(historyControllerProvider).body as HistoryLoaded;

    test('loading, then the first page', () async {
      repo.onCalls = (_) async => _page([_answeredJson(), _missedJson()], next: 'n1');
      c.listen(historyControllerProvider, (_, _) {});
      expect(c.read(historyControllerProvider).body, isA<HistoryLoading>());
      await pumpEventQueue();
      expect(body().items, hasLength(2));
      expect(body().nextCursor, 'n1');
      expect(body().cached, isFalse);
    });

    test('a failed first load is the error state; Try again loads', () async {
      var fail = true;
      repo.onCalls = (_) async =>
          fail ? throw const ApiFailure(status: 500, code: 'SERVER_ERROR') : _page([_answeredJson()]);
      final ctrl = await started();
      expect(c.read(historyControllerProvider).body, isA<HistoryFailed>());
      fail = false;
      await ctrl.load();
      expect(body().items, hasLength(1));
    });

    test('offline shows the saved copy, marked as cached, and loadMore does nothing on it', () async {
      repo.onCalls = (_) async => throw const NetworkFailure();
      repo.onCached = (_) async => _page([_answeredJson()], next: 'n1');
      final ctrl = await started();
      expect(body().cached, isTrue);
      await ctrl.loadMore();
      expect(repo.queries, hasLength(1));
    });

    test('offline without a saved copy is the error state', () async {
      repo.onCalls = (_) async => throw const NetworkFailure();
      await started();
      expect(c.read(historyControllerProvider).body, isA<HistoryFailed>());
    });

    test('a server error never shows the saved copy', () async {
      repo.onCalls = (_) async => throw const ApiFailure(status: 500, code: 'SERVER_ERROR');
      repo.onCached = (_) async => _page([_answeredJson()]);
      await started();
      expect(c.read(historyControllerProvider).body, isA<HistoryFailed>());
    });

    test('loadMore appends the next page with the same filters and stops on the last page', () async {
      repo.onCalls = (q) async => q.cursor == null ? _page([_answeredJson()], next: 'n1') : _page([_missedJson()]);
      final ctrl = await started();
      await ctrl.setStatus(null);
      await ctrl.loadMore();
      expect(body().items.map((e) => e.id), ['c1', 'c2']);
      expect(body().nextCursor, isNull);
      expect(repo.queries.last.cursor, 'n1');
      await ctrl.loadMore();
      expect(repo.queries.where((q) => q.cursor != null), hasLength(1));
    });

    test('a failed page keeps the list and offers a retry', () async {
      var fail = true;
      repo.onCalls = (q) async {
        if (q.cursor == null) return _page([_answeredJson()], next: 'n1');
        if (fail) throw const NetworkFailure();
        return _page([_missedJson()]);
      };
      final ctrl = await started();
      await ctrl.loadMore();
      expect(body().items, hasLength(1));
      expect(body().pageFailed, isTrue);
      expect(body().loadingMore, isFalse);
      fail = false;
      await ctrl.loadMore();
      expect(body().items, hasLength(2));
      expect(body().pageFailed, isFalse);
    });

    test('rapid loadMore calls fetch the page once', () async {
      final gate = Completer<HostCallsPage>();
      repo.onCalls = (q) => q.cursor == null ? Future.value(_page([_answeredJson()], next: 'n1')) : gate.future;
      final ctrl = await started();
      final a = ctrl.loadMore();
      final b = ctrl.loadMore();
      expect(body().loadingMore, isTrue);
      gate.complete(_page([_missedJson()]));
      await Future.wait([a, b]);
      expect(repo.queries.where((q) => q.cursor == 'n1'), hasLength(1));
      expect(body().items, hasLength(2));
    });

    test('a filter shows Loading and loads page one of that filter', () async {
      repo.onCalls = (q) async => _page(q.status == null ? [_answeredJson(), _missedJson()] : [_missedJson()]);
      final ctrl = await started();
      final done = ctrl.setStatus(HostCallStatus.missed);
      expect(c.read(historyControllerProvider).body, isA<HistoryLoading>());
      await done;
      expect(repo.queries.last.status, HostCallStatus.missed);
      expect(repo.queries.last.cursor, isNull);
      expect(body().items, hasLength(1));
      expect(c.read(historyControllerProvider).filtered, isTrue);
    });

    test('the dates are sent with the status, and reset clears all of it', () async {
      final ctrl = await started();
      await ctrl.setStatus(HostCallStatus.rejected);
      await ctrl.setDates(from: DateTime(2026, 10, 2), to: DateTime(2026, 10, 9));
      expect(repo.queries.last.toQuery(), {'status': 'REJECTED', 'from': '2026-10-02', 'to': '2026-10-09'});
      await ctrl.resetFilters();
      expect(repo.queries.last.toQuery(), isEmpty);
      expect(c.read(historyControllerProvider).filtered, isFalse);
    });

    test('choosing the chip that is already chosen sends nothing', () async {
      final ctrl = await started();
      await ctrl.setStatus(null);
      expect(repo.queries, hasLength(1));
    });

    test('an answer of a filter that was replaced is dropped', () async {
      final slow = Completer<HostCallsPage>();
      repo.onCalls = (q) => q.status == HostCallStatus.missed ? slow.future : Future.value(_page([_answeredJson()]));
      final ctrl = await started();
      final missed = ctrl.setStatus(HostCallStatus.missed);
      await ctrl.setStatus(HostCallStatus.answered);
      slow.complete(_page([_missedJson()]));
      await missed;
      expect(c.read(historyControllerProvider).filters.status, HostCallStatus.answered);
      expect(body().items.single.id, 'c1');
    });

    test('a failed pull to refresh keeps the list', () async {
      var fail = false;
      repo.onCalls = (_) async =>
          fail ? throw const ApiFailure(status: 500, code: 'SERVER_ERROR') : _page([_answeredJson()]);
      final ctrl = await started();
      fail = true;
      await ctrl.refresh();
      expect(body().items, hasLength(1));
    });

    test('no calls is an empty list, not an error', () async {
      repo.onCalls = (_) async => _page([]);
      await started();
      expect(body().items, isEmpty);
    });
  });

  // ---------------------------------------------------------------- screens
  group('screens', () {
    late _FakeRepo repo;

    Future<ProviderContainer> pumpScreen(
      WidgetTester t,
      String id, {
      bool online = true,
      _FakePermissions? perms,
    }) async {
      t.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final shellRepo = _ShellRepo();
      final c = ProviderContainer(
        overrides: [
          hostOpsRepositoryProvider.overrideWithValue(repo),
          hostPermissionsSyncProvider.overrideWithValue(({bool force = false}) async {}),
          devicePermissionsProvider.overrideWithValue(perms ?? _FakePermissions(_allGranted)),
          shellRepositoryProvider.overrideWithValue(shellRepo),
          onlineProvider.overrideWith((ref) => Stream.value(online)),
          clockProvider.overrideWithValue(() => DateTime(2026, 10, 9, 12)),
        ],
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      final router = GoRouter(
        initialLocation: '/screen/$id',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (context, state) => switch (state.pathParameters['id']!) {
              '24' => const DashboardScreen(),
              '25' => const HistoryScreen(),
              final other => Text('screen $other ${state.uri.queryParameters}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pumpAndSettle();
      return c;
    }

    setUp(() {
      repo = _FakeRepo();
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('24 shows the greeting, the numbers and the switches', (t) async {
      await pumpScreen(t, '24');
      expect(find.text(en.dashGreeting('Priya')), findsOneWidget);
      expect(find.text(en.dashOfflineTitle), findsOneWidget);
      expect(find.text('480'), findsOneWidget);
      expect(find.text('1h 20m'), findsOneWidget);
    });

    testWidgets('24 measured activity displays while unknown earnings stay unavailable', (t) async {
      repo.onStats = () async => HostStats.fromJson(
        Json.of({
          'available': false,
          'activity_available': true,
          'earnings_available': false,
          'today': {'diamonds': 0, 'calls_completed': 7, 'talk_seconds': 4800, 'missed_calls': 2},
        }),
      );
      await pumpScreen(t, '24');
      expect(find.text('7'), findsOneWidget);
      expect(find.text('1h 20m'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text(en.dashMetricUnavailable), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('24 going online with everything in place switches to Online', (t) async {
      repo.onSet = ({online, channels = const {}}) async => _availability(online: true);
      await pumpScreen(t, '24');
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      expect(find.text(en.dashOnlineTitle), findsOneWidget);
    });

    testWidgets('24 sends one light haptic after Online confirmation; failed saves and heartbeats stay silent', (
      t,
    ) async {
      final haptics = <Object?>[];
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      var live = false;
      var fail = false;
      repo.onAvailability = () async => _availability(online: live);
      repo.onSet = ({online, channels = const {}}) async {
        if (fail) throw const NetworkFailure();
        live = online ?? live;
        return _availability(online: live);
      };
      await pumpScreen(t, '24');
      expect(haptics, isEmpty);
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      expect(find.text(en.dashOnlineTitle), findsOneWidget);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      await t.pump(DashboardController.heartbeatEvery);
      await t.pumpAndSettle();
      expect(haptics, hasLength(1));
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      expect(find.text(en.dashOfflineTitle), findsOneWidget);
      expect(haptics, hasLength(1));
      fail = true;
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      expect(find.text(en.dashOfflineTitle), findsOneWidget);
      expect(haptics, hasLength(1));
    });

    testWidgets('24 going online without the terms opens the sheet; Fix on terms opens 11A', (t) async {
      repo.onAvailability = () async => _availability(terms: false);
      await pumpScreen(t, '24');
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      expect(find.text(en.dashBeforeTitle), findsOneWidget);
      await t.tap(find.bySemanticsLabel(en.dashFixSemantics(en.dashTermsLabel)));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 11A'), findsOneWidget);
    });

    testWidgets('24 Fix on permissions asks, and a blocked one opens the permission dialog', (t) async {
      final perms = _FakePermissions({..._allGranted, AppPermission.microphone: PermissionAnswer.blocked});
      await pumpScreen(t, '24', perms: perms);
      await t.tap(find.bySemanticsLabel(en.dashMasterSwitch));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(en.dashFixSemantics(en.dashPermissionsLabel)));
      await t.pumpAndSettle();
      expect(find.text(lookupAppLocalizations(const Locale('en')).permissionsMicrophoneOffTitle), findsOneWidget);
    });

    testWidgets('24 error state has Try again', (t) async {
      var fail = true;
      repo.onAvailability = () async => fail ? throw const NetworkFailure() : _availability();
      await pumpScreen(t, '24');
      expect(find.text(en.dashErrorTitle), findsOneWidget);
      fail = false;
      await t.tap(find.text(en.dashRetry));
      await t.pumpAndSettle();
      expect(find.text(en.dashErrorTitle), findsNothing);
      expect(find.text('480'), findsOneWidget);
    });

    testWidgets('24 keeps the offline banner without health or shortcut cards', (t) async {
      await pumpScreen(t, '24', online: false);
      expect(find.text(en.offlineBanner), findsOneWidget);
      expect(find.text(en.dashReconnectingTitle), findsOneWidget);
      expect(find.text(en.dashHealthTitle), findsNothing);
      expect(find.text(en.dashHealthAttention), findsNothing);
      expect(find.text(en.dashLinkCallHistory), findsNothing);
      expect(find.descendant(of: find.byType(DashboardView), matching: find.text(en.dashLinkEarnings)), findsNothing);
      expect(find.text(en.dashProfilePreview), findsNothing);
    });

    testWidgets('24 unavailable metrics show placeholders without shortcut cards', (t) async {
      repo.onStats = () async =>
          const HostStats(diamonds: 0, callsCompleted: 0, talkSeconds: 0, missedCalls: 0, available: false);
      await pumpScreen(t, '24');
      expect(find.text(en.dashMetricUnavailable), findsNWidgets(4));
      expect(find.text(en.dashMetricsUnavailableBody), findsNothing);
      expect(find.text('0'), findsNothing);
      expect(find.text(en.dashHealthTitle), findsNothing);
      expect(find.text(en.dashLinkCallHistory), findsNothing);
      expect(find.descendant(of: find.byType(DashboardView), matching: find.text(en.dashLinkEarnings)), findsNothing);
      expect(find.text(en.dashProfilePreview), findsNothing);
      expect(repo.queries, isEmpty);
    });

    testWidgets('25 lists calls under Today and Yesterday-style headers and opens the detail sheet', (t) async {
      await pumpScreen(t, '25');
      expect(find.text('Rohan_K'), findsOneWidget);
      expect(find.text('+360'), findsOneWidget);
      await t.tap(find.text('Rohan_K'));
      await t.pumpAndSettle();
      expect(find.text(en.callHistoryCommission(30)), findsOneWidget);
      expect(find.text(en.callHistoryCommissionValue('108')), findsOneWidget);
      expect(find.text('252'), findsOneWidget);
    });

    testWidgets('25 non-billable completed calls open details with unavailable earnings', (t) async {
      repo.onCalls = (_) async => _page([_nonBillableCallJson()]);
      await pumpScreen(t, '25');
      expect(find.text(en.callHistoryCompleted), findsNWidgets(2));
      expect(find.text('+0'), findsNothing);
      await t.tap(find.text('Rohan_K'));
      await t.pumpAndSettle();
      expect(find.text(en.callHistoryNet), findsOneWidget);
      expect(find.text(en.dashMetricUnavailable), findsOneWidget);
      expect(find.text(en.callHistoryCompleted), findsWidgets);
      expect(t.takeException(), isNull);
    });

    for (final outcome in [
      ('CANCELLED', en.callHistoryCancelled),
      ('FAILED', en.callHistoryFailed),
      ('INTERRUPTED', en.callHistoryInterrupted),
      ('UNAVAILABLE', en.callHistoryUnavailable),
    ]) {
      testWidgets('25 ${outcome.$1} retains its own result label in the list', (t) async {
        repo.onCalls = (_) async => _page([_nonBillableCallJson(status: outcome.$1)]);
        await pumpScreen(t, '25');
        expect(find.text(outcome.$2), findsNWidgets(2));
        expect(find.text('Rohan_K'), findsOneWidget);
        expect(find.text('+0'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('25 a filter chip loads that status', (t) async {
      await pumpScreen(t, '25');
      await t.tap(find.text(en.callHistoryUnanswered));
      await t.pumpAndSettle();
      expect(repo.queries.last.status, HostCallStatus.missed);
    });

    testWidgets('25 empty with a filter offers Reset filters', (t) async {
      repo.onCalls = (q) async => _page(q.status == null ? [_answeredJson()] : []);
      await pumpScreen(t, '25');
      // The chip row scrolls sideways; the test font is wider than the real one.
      await t.ensureVisible(find.text(en.callHistoryDeclined));
      await t.tap(find.text(en.callHistoryDeclined));
      await t.pumpAndSettle();
      expect(find.text(en.callHistoryEmptyFilteredTitle), findsOneWidget);
      await t.tap(find.text(en.callHistoryResetFilters));
      await t.pumpAndSettle();
      expect(repo.queries.last.status, isNull);
      expect(find.text('Rohan_K'), findsOneWidget);
    });

    testWidgets('25 empty without a filter links to the dashboard', (t) async {
      repo.onCalls = (_) async => _page([]);
      await pumpScreen(t, '25');
      expect(find.text(en.callHistoryEmptyTitle), findsOneWidget);
      await t.tap(find.text(en.callHistoryEmptyLink));
      await t.pumpAndSettle();
      expect(find.text(en.dashGreeting('Priya')), findsOneWidget);
    });

    testWidgets('25 offline with a saved copy shows the banner', (t) async {
      repo.onCalls = (_) async => throw const NetworkFailure();
      repo.onCached = (_) async => _page([_answeredJson()]);
      await pumpScreen(t, '25', online: false);
      expect(find.text(en.callHistoryOfflineCached), findsOneWidget);
      expect(find.text('Rohan_K'), findsOneWidget);
    });

    testWidgets('25 error state has Try again', (t) async {
      var fail = true;
      repo.onCalls = (_) async =>
          fail ? throw const ApiFailure(status: 500, code: 'SERVER_ERROR') : _page([_answeredJson()]);
      await pumpScreen(t, '25');
      expect(find.text(en.callHistoryErrorTitle), findsOneWidget);
      fail = false;
      await t.tap(find.text(en.callHistoryRetry));
      await t.pumpAndSettle();
      expect(find.text('Rohan_K'), findsOneWidget);
    });

    testWidgets('25 the date sheet applies a quick range as dates', (t) async {
      await pumpScreen(t, '25');
      await t.tap(find.bySemanticsLabel(en.callHistoryDates));
      await t.pumpAndSettle();
      await t.tap(find.text(en.callHistoryQuick7));
      await t.pumpAndSettle();
      await t.tap(find.text(en.callHistoryApply));
      await t.pumpAndSettle();
      expect(repo.queries.last.toQuery(), {'from': '2026-10-02', 'to': '2026-10-09'});
    });
  });

  group('dashboard reliability', () {
    test('stats failure leaves availability usable', () async {
      final repo = _FakeRepo()..onStats = () async => throw const NetworkFailure();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      expect(_loaded(c).statsFailed, isTrue);
      expect(_loaded(c).stats, isNull);
      expect(await ctrl.setMaster(true), MasterResult.done);
      expect(_loaded(c).availability.online, isTrue);
    });

    test('rapid Online taps serialize permission checks and send one write', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      await Future.wait([ctrl.setMaster(true), ctrl.setMaster(true)]);
      expect(repo.sets, hasLength(1));
      expect(repo.sets.single.leaseId, isNotNull);
    });

    test('server missing requirements survive an unavailable reconciliation read', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      repo.onSet = ({online, channels = const {}}) async => throw const ApiFailure(
        status: 409,
        code: HostOpsRepository.notReadyCode,
        details: {
          'missing': ['TERMS'],
        },
      );
      repo.onAvailability = () async => throw const NetworkFailure();
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(_loaded(c).rejectedRequirements, {'TERMS'});
      expect(_loaded(c).readyToGoOnline, isFalse);
    });

    test('server rejection details survive a successful reconciliation and permission repair', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      repo.onSet = ({online, channels = const {}}) async => throw const ApiFailure(
        status: 409,
        code: HostOpsRepository.notReadyCode,
        details: {
          'missing': ['PERMISSIONS', 'LANGUAGES', 'TERMS'],
        },
      );
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(_loaded(c).missingRequirements, {'PERMISSIONS', 'LANGUAGES', 'TERMS'});
      expect(_loaded(c).permissionsDone, isFalse);
      expect(_loaded(c).readyToGoOnline, isFalse);
      await ctrl.requestPermissions();
      expect(_loaded(c).readyToGoOnline, isTrue);
    });

    test('server missing permissions block readiness before a write', () async {
      final body = _availabilityJson();
      (body['requirements'] as Map)['missing'] = ['PERMISSIONS'];
      final repo = _FakeRepo()..onAvailability = () async => HostAvailability.fromJson(Json.of(body));
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      expect(_loaded(c).permissionsDone, isFalse);
      expect(await ctrl.setMaster(true), MasterResult.blocked);
      expect(repo.sets, isEmpty);
    });

    test('another device winning Online is a failed mutation rather than success', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      repo.onSet = ({online, channels = const {}}) async =>
          throw const ApiFailure(status: 409, code: 'HOST_ONLINE_ON_ANOTHER_DEVICE');
      repo.onAvailability = () async =>
          HostAvailability.fromJson(Json.of(_availabilityJson(online: true)..['owned_by_this_device'] = false));
      expect(await ctrl.setMaster(true), MasterResult.failed);
      expect(_loaded(c).saveErrorCode, 'HOST_ONLINE_ON_ANOTHER_DEVICE');
      expect(_loaded(c).availability.ownedByThisDevice, isFalse);
    });

    testWidgets('an in-flight heartbeat leaves controls available and cannot overwrite Offline', (t) async {
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true);
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      final subscription = c.listen(dashboardControllerProvider, (_, _) {});
      await t.pump();
      final heartbeat = Completer<HostAvailability>();
      repo.onSet = ({online, channels = const {}}) => heartbeat.future;
      await t.pump(DashboardController.heartbeatEvery);
      expect(_loaded(c).saving, isFalse);
      repo.onSet = ({online, channels = const {}}) async => _availability(online: false);
      expect(await c.read(dashboardControllerProvider.notifier).setMaster(false), MasterResult.done);
      expect(repo.sets, hasLength(2));
      heartbeat.complete(_availability(online: true));
      await t.pump();
      expect(_loaded(c).availability.online, isFalse);
      subscription.close();
      c.dispose();
      await t.pump();
    });

    testWidgets('resume reconciles while a previous heartbeat is still pending', (t) async {
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true);
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      final subscription = c.listen(dashboardControllerProvider, (_, _) {});
      await t.pump();
      final heartbeat = Completer<HostAvailability>();
      repo.onSet = ({online, channels = const {}}) => heartbeat.future;
      await t.pump(DashboardController.heartbeatEvery);
      final ctrl = c.read(dashboardControllerProvider.notifier);
      ctrl.setActive(false);
      var reads = 0;
      repo.onAvailability = () async {
        reads++;
        return _availability(online: true);
      };
      ctrl.setActive(true);
      await t.pump();
      expect(reads, 1);
      repo.onSet = ({online, channels = const {}}) async => _availability(online: true);
      heartbeat.complete(_availability(online: true));
      await t.pump();
      expect(repo.sets, hasLength(2));
      subscription.close();
      c.dispose();
      await t.pump();
    });

    test('a committed save with a lost response is reconciled', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      repo.onSet = ({online, channels = const {}}) async {
        repo.onAvailability = () async => _availability(online: true);
        throw const NetworkFailure(timedOut: true);
      };
      expect(await ctrl.setMaster(true), MasterResult.done);
      expect(_loaded(c).availability.online, isTrue);
      expect(_loaded(c).saveFailed, isFalse);
      expect(_loaded(c).connectionUncertain, isFalse);
    });

    test('failed reconciliation exposes uncertainty without claiming offline success', () async {
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true);
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      repo.onSet = ({online, channels = const {}}) async => throw const NetworkFailure();
      repo.onAvailability = () async => throw const NetworkFailure();
      expect(await ctrl.setMaster(false), MasterResult.failed);
      expect(_loaded(c).availability.online, isTrue);
      expect(_loaded(c).connectionUncertain, isTrue);
    });

    test('a refresh started before a write cannot overwrite the confirmed result', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      final old = Completer<HostAvailability>();
      repo.onAvailability = () => old.future;
      final refresh = ctrl.refresh();
      repo.onSet = ({online, channels = const {}}) async => _availability(online: true);
      expect(await ctrl.setMaster(true), MasterResult.done);
      old.complete(_availability());
      await refresh;
      expect(_loaded(c).availability.online, isTrue);
    });

    test('the final live Voice or Video channel cannot be disabled', () async {
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true, video: false);
      final c = _container(repo);
      final ctrl = await _dashboard(c);
      await ctrl.setChannel(HostChannel.voice, false);
      expect(repo.sets, isEmpty);
      expect(_loaded(c).saveErrorCode, 'HOST_CHANNEL_REQUIRED');
      expect(_loaded(c).availability.voice, isTrue);
    });

    testWidgets('another device owns the lease and never receives this device heartbeat', (t) async {
      final elsewhere = HostAvailability.fromJson(
        Json.of(_availabilityJson(online: true)..['owned_by_this_device'] = false),
      );
      final repo = _FakeRepo()..onAvailability = () async => elsewhere;
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      try {
        c.listen(dashboardControllerProvider, (_, _) {});
        await t.pump();
        await t.pump(const Duration(seconds: 30));
        final ctrl = c.read(dashboardControllerProvider.notifier);
        await ctrl.setMaster(false);
        await ctrl.setChannel(HostChannel.chat, true);
        expect(_loaded(c).availability.onlineElsewhere, isTrue);
        expect(repo.sets, isEmpty);
      } finally {
        c.dispose();
        await t.pump();
      }
    });

    testWidgets('failed heartbeats expire locally and resume cannot reacquire an expired lease', (t) async {
      var expired = false;
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true);
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      try {
        c.listen(dashboardControllerProvider, (_, _) {});
        await t.pump();
        final ctrl = c.read(dashboardControllerProvider.notifier);
        repo.onSet = ({online, channels = const {}}) async => throw const NetworkFailure();
        repo.onAvailability = () async => expired ? _availability() : throw const NetworkFailure();
        await t.pump(const Duration(seconds: 15));
        expect(_loaded(c).connectionUncertain, isTrue);
        await t.pump(const Duration(seconds: 30));
        expect(_loaded(c).availability.online, isFalse);
        final writes = repo.sets.length;
        ctrl.setActive(false);
        expired = true;
        ctrl.setActive(true);
        await t.pump();
        expect(_loaded(c).availability.online, isFalse);
        expect(repo.sets.length, writes);
      } finally {
        c.dispose();
        await t.pump();
      }
    });

    testWidgets('reconnect refreshes before immediately renewing an owned live lease', (t) async {
      final events = <String>[];
      final repo = _FakeRepo()
        ..onAvailability = () async {
          events.add('read');
          return _availability(online: true);
        };
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      try {
        c.listen(dashboardControllerProvider, (_, _) {});
        await t.pump();
        final ctrl = c.read(dashboardControllerProvider.notifier);
        ctrl.setActive(false);
        repo.onSet = ({online, channels = const {}}) async {
          events.add('renew');
          return _availability(online: true);
        };
        events.clear();
        ctrl.setActive(true);
        await t.pump();
        expect(events, ['read', 'renew']);
        expect(repo.sets.single.renew, isTrue);
        expect(repo.sets.single.leaseId, isNotNull);
      } finally {
        c.dispose();
        await t.pump();
      }
    });

    testWidgets('an in-flight renewal cannot restore state after sign-out', (t) async {
      final repo = _FakeRepo()..onAvailability = () async => _availability(online: true);
      final c = _container(repo);
      c.read(sessionProvider.notifier).set(_activeHost);
      try {
        c.listen(dashboardControllerProvider, (_, _) {});
        await t.pump();
        final response = Completer<HostAvailability>();
        repo.onSet = ({online, channels = const {}}) => response.future;
        await t.pump(const Duration(seconds: 15));
        c.read(sessionProvider.notifier).clear();
        response.complete(_availability(online: true));
        await t.pump();
        expect(c.read(dashboardControllerProvider), isA<DashboardLoading>());
        await t.pump(const Duration(seconds: 60));
        expect(repo.sets, hasLength(1));
      } finally {
        c.dispose();
        await t.pump();
      }
    });
  });

  test('the photo fixtures this suite relies on exist', () {
    expect(File('test/fixtures/photos/priya.jpg').existsSync(), isTrue);
  });
}

const _activeHost = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.host,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
  hostStage: HostOnboardingStage.active,
);

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Priya',
    publicId: '4821930',
    hostId: '00000000-0000-4000-8000-000000000001',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: 12400,
    isApprovedHost: true,
    unreadChats: 0,
  );
}
