import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/home/home_screen.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_screen.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_screen.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/frame_harness.dart' show loadAppFonts, settleAssets;

const _id = '00000000-0000-4000-8000-000000000001';
const _photo = 'https://api.test/v1/hosts/$_id/photo?v=asset';

Map<String, Object?> _host([String id = _id]) => {
  'id': id,
  'name': 'DatabaseHost',
  'photo_url': _photo,
  'presence': 'ONLINE',
  'country': 'IN',
  'state': 'Karnataka',
  'age': 28,
  'languages': ['Kannada'],
  'rating': null,
  'followers': null,
  'voice_rate': null,
  'video_rate': null,
};

Map<String, Object?> _profile() => {
  'id': _id,
  'name': 'DatabaseHost',
  'public_id': '12345678',
  'status': 'ONLINE',
  'age': 28,
  'country': {'code': 'IN', 'name': 'India'},
  'state': 'Karnataka',
  'languages': ['Kannada'],
  'photos': [_photo],
  'intro_url': null,
  'bio': '',
  'rating': null,
  'review_count': null,
  'talk_hours': null,
  'followers': null,
  'voice_rate': null,
  'video_rate': null,
  'chat_enabled': false,
  'favorite': false,
  'favorite_enabled': false,
  'viewer_balance': 0,
};

class _Api implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  String presence = 'ONLINE';
  bool paginated = false;
  int profileStatus = 200;
  int? profileRetryAfter = 3;
  bool homeOffline = false;
  int presenceStatus = 200;
  int photoStatus = 200;
  int hostCount = 1;
  Completer<void>? delayFirstPage;
  bool delayed = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(options);
    expectSync(options.headers['Authorization'], 'Bearer viewer');
    if (options.uri.path.endsWith('/photo')) {
      return ResponseBody.fromBytes(
        File('assets/avatars/v1-female-01.webp').readAsBytesSync(),
        photoStatus,
        headers: {
          Headers.contentTypeHeader: ['image/webp'],
        },
      );
    }
    final Object response;
    switch (options.uri.path) {
      case '/v1/home':
        if (homeOffline) throw DioException.connectionError(requestOptions: options, reason: 'offline');
        response = {
          'balance': 0,
          'me': {'nickname': 'Viewer', 'avatar_url': null},
          'banners': <Object?>[],
          'categories': ['POPULAR'],
          'host_verification_pending': false,
        };
      case '/v1/hosts':
        if (delayFirstPage != null && !delayed) {
          delayed = true;
          await delayFirstPage!.future;
        }
        final cursor = options.queryParameters['cursor'];
        response = {
          'featured': <Object?>[],
          'items': List.generate(
            hostCount,
            (i) => _host('00000000-0000-4000-8000-${(i + (cursor == null ? 1 : 2)).toString().padLeft(12, '0')}'),
          ),
          'next_cursor': paginated && cursor == null ? 'next-page' : null,
        };
      case '/v1/hosts/filters':
        response = {
          'recent_searches': <String>[],
          'age_groups': null,
          'languages': [
            {'code': 'kn', 'label': 'Kannada'},
            {'code': 'hi', 'label': 'Hindi'},
          ],
        };
      case '/v1/hosts/presence':
        if (presenceStatus != 200) return ResponseBody.fromString('{}', presenceStatus);
        response = {
          'presence': {for (final id in (options.queryParameters['ids']! as String).split(',')) id: presence},
        };
      case '/v1/hosts/$_id':
        if (profileStatus != 200) {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {
                'code': profileStatus == 429 ? 'RATE_LIMITED' : 'PROFILE_FAILED',
                'retry_after': profileRetryAfter,
              },
            }),
            profileStatus,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        response = _profile();
      case '/v1/shell/summary':
        response = {
          'nickname': 'Viewer',
          'public_id': '12345679',
          'avatar_url': null,
          'diamond_balance': 0,
          'available_earnings': null,
          'is_approved_host': false,
          'unread_chats': 0,
        };
      case '/v1/wallet/offer':
        response = {'offer': null};
      default:
        throw StateError('Unexpected API request: ${options.uri}');
    }
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Api api) =>
    Dio(BaseOptions(baseUrl: 'https://api.test/v1', headers: {'Authorization': 'Bearer viewer'}))
      ..httpClientAdapter = api;

class _LimitedProfiles implements HostsRepository {
  AppFailure? failure;
  var requests = 0;
  Map<String, Object?>? profileData;

  @override
  Future<HostProfile> profile(String id) async {
    requests++;
    if (failure case final error?) throw error;
    return HostProfile.fromJson(Json(profileData ?? _profile()));
  }

  @override
  Future<HostFilters> filters() async => const HostFilters(recentSearches: [], languages: [], ageGroups: null);

  @override
  Future<void> setFavorite(String id, {required bool favorite}) async {}
}

class _PresenceFeed extends FeedRemote {
  _PresenceFeed() : super(Dio());

  var requests = 0;
  AppFailure? failure;
  HostPresence value = HostPresence.offline;

  @override
  Future<Map<String, HostPresenceUpdate>> presence(List<String> ids) async {
    requests++;
    if (failure case final error?) throw error;
    return {for (final id in ids) id: HostPresenceUpdate(value)};
  }
}

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  test('production repositories parse unpriced hosts and nullable profile statistics', () async {
    final api = _Api();
    final dio = _dio(api);
    final page = await FeedRemote(dio).hosts(
      category: FeedCategory.popular,
      filters: const FeedFilters(languages: ['kn']),
    );
    expect(page.items.single.name, 'DatabaseHost');
    expect(page.items.single.voiceRate, isNull);
    expect(page.items.single.chatEnabled, isFalse);
    expect(api.requests.last.queryParameters['languages'], 'kn');
    final profile = await HostsRemote(dio).profile(_id);
    expect(profile.rating, isNull);
    expect(profile.talkHours, isNull);
    expect(profile.followers, isNull);
    expect(profile.photos, [_photo]);
    expect(profile.favoriteEnabled, isFalse);
  });

  test('filter changes reset pagination and later filters win while refresh is in flight', () async {
    final api = _Api()..paginated = true;
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.listen(homeControllerProvider, (_, _) {});
    await pumpEventQueue();
    final ctrl = container.read(homeControllerProvider.notifier);
    await ctrl.loadMore();
    expect((container.read(homeControllerProvider) as HomeLoaded).listed, hasLength(2));
    api.delayFirstPage = Completer<void>();
    container.read(feedFiltersProvider.notifier).apply(const FeedFilters(languages: ['hi']));
    await pumpEventQueue();
    container.read(feedFiltersProvider.notifier).apply(const FeedFilters(languages: ['kn']));
    await pumpEventQueue();
    api.delayFirstPage!.complete();
    await pumpEventQueue();
    final requests = api.requests.where((r) => r.uri.path == '/v1/hosts').toList();
    expect(requests.last.queryParameters['languages'], 'kn');
    expect(requests.last.queryParameters.containsKey('cursor'), isFalse);
    expect((container.read(homeControllerProvider) as HomeLoaded).listed, hasLength(1));
  });

  test('identical in-flight home refreshes coalesce', () async {
    final api = _Api();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.listen(homeControllerProvider, (_, _) {});
    await pumpEventQueue();
    api.delayFirstPage = Completer<void>();
    final ctrl = container.read(homeControllerProvider.notifier);
    final first = ctrl.refresh(), second = ctrl.refresh();
    await pumpEventQueue();
    expect(api.requests.where((r) => r.uri.path == '/v1/hosts'), hasLength(2));
    api.delayFirstPage!.complete();
    await Future.wait([first, second]);
  });

  test('profile refresh preserves ready data on transient failure', () async {
    final api = _Api();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    final ready = container.read(provider).load;
    api.profileStatus = 503;
    final pending = container.read(provider.notifier).refresh();
    expect(container.read(provider).load, same(ready));
    await pending;
    expect(container.read(provider).load, same(ready));
    api.profileStatus = 200;
    await container.read(provider.notifier).refresh();
    expect(container.read(provider).load, isA<ProfileReady>());
    api.profileStatus = 404;
    await container.read(provider.notifier).refresh();
    expect(container.read(provider).load, isA<ProfileFailed>());
  });

  test('profile repository preserves the rate-limit delay from the real response envelope', () async {
    final api = _Api()..profileStatus = 429;
    await expectLater(
      HostsRemote(_dio(api)).profile(_id),
      throwsA(
        isA<ApiFailure>()
            .having((e) => e.status, 'status', 429)
            .having((e) => e.retryAfter, 'retry delay', const Duration(seconds: 3)),
      ),
    );
  });

  testWidgets('profile retries wait for retry_after without automatic requests at expiry', (tester) async {
    final profiles = _LimitedProfiles()
      ..failure = const ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 3));
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        clockProvider.overrideWithValue(tester.binding.clock.now),
      ],
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await tester.pump();
    expect(container.read(provider).load, isA<ProfileFailed>());
    expect(container.read(provider).retrySeconds, 3);
    final ctrl = container.read(provider.notifier);
    for (var i = 0; i < 5; i++) {
      await ctrl.refresh();
    }
    expect(profiles.requests, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(container.read(provider).retrySeconds, 1);
    profiles.failure = null;
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(provider).retrySeconds, 0);
    expect(profiles.requests, 1);
    final retry = ctrl.load();
    await tester.pump();
    await retry;
    expect(container.read(provider).load, isA<ProfileReady>());
    expect(profiles.requests, 2);
  });

  testWidgets('rate-limited refresh preserves profile and pauses presence until the deadline', (tester) async {
    var now = DateTime.utc(2026, 12, 3);
    final profiles = _LimitedProfiles();
    final presence = _PresenceFeed();
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        feedRepositoryProvider.overrideWithValue(presence),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await tester.pump();
    final ready = container.read(provider).load;
    final ctrl = container.read(provider.notifier);
    profiles.failure = const ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 3));
    final limited = ctrl.refresh();
    await tester.pump();
    await limited;
    expect(container.read(provider).load, same(ready));
    expect(container.read(provider).presenceUncertain, isTrue);
    expect(container.read(provider).retrySeconds, 3);
    final before = profiles.requests;
    await ctrl.pollPresence();
    await ctrl.refresh();
    expect(profiles.requests, before);
    expect(presence.requests, 0);
    // Resume after wall time advances, before the next countdown tick.
    now = now.add(const Duration(seconds: 8));
    profiles.failure = null;
    final resumed = ctrl.refresh();
    await tester.pump();
    await resumed;
    expect(container.read(provider).retrySeconds, 0);
    expect(container.read(provider).presenceUncertain, isFalse);
    await ctrl.pollPresence();
    expect(presence.requests, 1);
  });

  testWidgets('rate limits without retry_after use a short fallback and cancel on disposal', (tester) async {
    final profiles = _LimitedProfiles()..failure = const ApiFailure(status: 429, code: 'RATE_LIMITED');
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        clockProvider.overrideWithValue(tester.binding.clock.now),
      ],
    );
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await tester.pump();
    expect(container.read(provider).retrySeconds, 5);
    container.dispose();
    await tester.pump(const Duration(seconds: 10));
    expect(profiles.requests, 1);
  });

  testWidgets('presence throttling starts the same profile cooldown', (tester) async {
    final profiles = _LimitedProfiles();
    final presence = _PresenceFeed()
      ..failure = const ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 2));
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        feedRepositoryProvider.overrideWithValue(presence),
        clockProvider.overrideWithValue(tester.binding.clock.now),
      ],
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await tester.pump();
    final ctrl = container.read(provider.notifier);
    await ctrl.pollPresence();
    expect(container.read(provider).retrySeconds, 2);
    expect(container.read(provider).presenceUncertain, isTrue);
    await ctrl.pollPresence();
    expect(presence.requests, 1);
    await tester.pump(const Duration(seconds: 2));
    presence.failure = null;
    await ctrl.pollPresence();
    expect(presence.requests, 2);
    expect(container.read(provider).presenceUncertain, isFalse);
  });

  for (final failure in <AppFailure>[
    const NetworkFailure(),
    const NetworkFailure(timedOut: true),
    const ApiFailure(status: 403, code: 'FORBIDDEN'),
    const ApiFailure(status: 404, code: 'NOT_FOUND'),
    const ApiFailure(status: 429, code: 'RATE_LIMITED'),
    const ApiFailure(status: 503, code: 'UNAVAILABLE'),
  ]) {
    test('profile failure retains $failure', () async {
      final profiles = _LimitedProfiles()..failure = failure;
      final container = ProviderContainer(
        overrides: [
          hostsRepositoryProvider.overrideWithValue(profiles),
          onlineProvider.overrideWith((_) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      final provider = hostProfileControllerProvider(_id);
      container.listen(provider, (_, _) {});
      await pumpEventQueue();
      expect((container.read(provider).load as ProfileFailed).failure, same(failure));
    });
  }

  test('call admission stays gated after reconnect until confirmed presence and honors channels', () async {
    final profiles = _LimitedProfiles()
      ..profileData = {..._profile(), 'voice_rate': null, 'video_rate': null, 'non_billable_voice': true};
    final presence = _PresenceFeed()..value = HostPresence.online;
    final connection = StreamController<bool>();
    addTearDown(connection.close);
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        feedRepositoryProvider.overrideWithValue(presence),
        onlineProvider.overrideWith((_) => connection.stream),
      ],
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    connection.add(true);
    await pumpEventQueue();
    final ctrl = container.read(provider.notifier);
    expect(ctrl.call(CallMode.voice), '17', reason: 'allowlisted free voice remains available');
    expect(ctrl.call(CallMode.video), isNull, reason: 'a disabled channel has no price or admission');
    connection.add(false);
    await pumpEventQueue();
    expect(ctrl.call(CallMode.voice), isNull);
    expect(container.read(provider).presenceUncertain, isTrue);
    connection.add(true);
    await pumpEventQueue();
    expect(ctrl.call(CallMode.voice), isNull, reason: 'connectivity does not confirm cached presence');
    await ctrl.pollPresence();
    expect(ctrl.call(CallMode.voice), '17');
    for (final value in [HostPresence.busy, HostPresence.offline]) {
      presence.value = value;
      await ctrl.pollPresence();
      expect(ctrl.call(CallMode.voice), isNull);
    }
    presence.value = HostPresence.online;
    await ctrl.pollPresence();
    presence.failure = const NetworkFailure(timedOut: true);
    await ctrl.pollPresence();
    expect(ctrl.call(CallMode.voice), isNull);
    expect(container.read(provider).failure, same(presence.failure));
    presence.failure = null;
    await ctrl.pollPresence();
    expect(ctrl.call(CallMode.voice), '17');
    profiles.failure = const CancelledFailure();
    final previous = container.read(provider).load;
    await ctrl.refresh();
    expect(container.read(provider).load, same(previous));
    expect(container.read(provider).failure, isNull);
    expect(ctrl.call(CallMode.voice), '17');
  });

  testWidgets('profile cooldown cannot admit calls at expiry until a confirmed refresh', (tester) async {
    final profiles = _LimitedProfiles()..profileData = {..._profile(), 'non_billable_voice': true};
    final container = ProviderContainer(
      overrides: [
        hostsRepositoryProvider.overrideWithValue(profiles),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        clockProvider.overrideWithValue(tester.binding.clock.now),
      ],
    );
    addTearDown(container.dispose);
    final provider = hostProfileControllerProvider(_id);
    container.listen(provider, (_, _) {});
    await tester.pump();
    final ctrl = container.read(provider.notifier);
    expect(ctrl.call(CallMode.voice), '17');
    profiles.failure = const ApiFailure(status: 429, code: 'RATE_LIMITED', retryAfter: Duration(seconds: 2));
    await ctrl.refresh();
    expect(ctrl.call(CallMode.voice), isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(container.read(provider).retrySeconds, 0);
    expect(ctrl.call(CallMode.voice), isNull);
    profiles.failure = null;
    await ctrl.refresh();
    expect(ctrl.call(CallMode.voice), '17');
  });

  test('presence batches feeds larger than 50 hosts', () async {
    final api = _Api()..hostCount = 120;
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.listen(homeControllerProvider, (_, _) {});
    await pumpEventQueue();
    api.presence = 'OFFLINE';
    await container.read(homeControllerProvider.notifier).pollPresence();
    final batches = api.requests.where((r) => r.uri.path == '/v1/hosts/presence');
    expect(batches.map((r) => (r.queryParameters['ids']! as String).split(',').length), [50, 50, 20]);
    expect(
      (container.read(homeControllerProvider) as HomeLoaded).hosts.every((h) => h.presence == HostPresence.offline),
      isTrue,
    );
  });

  test('presence updates home and profile without reloading profile details', () async {
    final api = _Api();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.listen(homeControllerProvider, (_, _) {});
    container.listen(hostProfileControllerProvider(_id), (_, _) {});
    await pumpEventQueue();
    api.presence = 'OFFLINE';
    await container.read(homeControllerProvider.notifier).pollPresence();
    await container.read(hostProfileControllerProvider(_id).notifier).pollPresence();
    expect((container.read(homeControllerProvider) as HomeLoaded).listed.single.presence, HostPresence.offline);
    final profile = container.read(hostProfileControllerProvider(_id)).load as ProfileReady;
    expect(profile.profile.status, HostStatus.offline);
    expect(api.requests.where((r) => r.uri.path == '/v1/hosts/$_id'), hasLength(1));
  });

  test('failed presence checks label both surfaces uncertain and successful polling clears the warning', () async {
    final api = _Api();
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
    addTearDown(container.dispose);
    container.listen(homeControllerProvider, (_, _) {});
    container.listen(hostProfileControllerProvider(_id), (_, _) {});
    await pumpEventQueue();
    api.presenceStatus = 503;
    await container.read(homeControllerProvider.notifier).pollPresence();
    await container.read(hostProfileControllerProvider(_id).notifier).pollPresence();
    expect((container.read(homeControllerProvider) as HomeLoaded).presenceUncertain, isTrue);
    expect(container.read(hostProfileControllerProvider(_id)).presenceUncertain, isTrue);
    api.presenceStatus = 200;
    api.presence = 'OFFLINE';
    await container.read(homeControllerProvider.notifier).pollPresence();
    await container.read(hostProfileControllerProvider(_id).notifier).pollPresence();
    expect((container.read(homeControllerProvider) as HomeLoaded).presenceUncertain, isFalse);
    final profile = container.read(hostProfileControllerProvider(_id));
    expect(profile.presenceUncertain, isFalse);
    expect((profile.load as ProfileReady).profile.status, HostStatus.offline);
  });

  test('host photo provider uses authenticated API transport', () async {
    final api = _Api();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => Stream.value(true))],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final photo = await container.read(hostPhotoProvider('/hosts/$_id/photo?v=asset').future);
    expect(photo, isA<MemoryImage>());
    expect(api.requests.single.uri.origin, 'https://api.test');
    expect(api.requests.single.uri.queryParameters['v'], 'asset');
  });

  testWidgets('home refresh retries failed photos without a new photo URL', (tester) async {
    final api = _Api()..photoStatus = 429;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(_dio(api)),
          appVersionProvider.overrideWithValue('1.0.0'),
          onlineProvider.overrideWith((_) => Stream.value(true)),
        ],
        retry: (_, _) => null,
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<HostListCard>(find.byType(HostListCard)).photo, isNull);
    api.photoStatus = 200;
    final refresh = tester.widget<HomeView>(find.byType(HomeView)).onRefresh();
    await tester.pumpAndSettle();
    await refresh;
    await tester.pumpAndSettle();
    expect(tester.widget<HostListCard>(find.byType(HostListCard)).photo, isA<MemoryImage>());
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Filters overlays the mounted Home and preserves its feed on dismissal', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 47, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await loadAppFonts();
    final api = _Api()..hostCount = 6;
    final container = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(_dio(api)),
        appVersionProvider.overrideWithValue('1.0.0'),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        startupProvider.overrideWith((_) async => const OpenScreen('13')),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container
        .read(sessionProvider.notifier)
        .set(
          const SessionInfo(
            status: AccountStatus.active,
            role: UserRole.user,
            onboardingStep: OnboardingStep.done,
            legalAcceptanceRequired: false,
            strikePending: false,
          ),
        );
    await container.read(startupProvider.future);
    final router = container.read(routerProvider);
    final frame = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: frame,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: buildAppTheme(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final home = tester.state(find.byType(HomeScreen));
    final scroll = tester.widget<HomeView>(find.byType(HomeView)).scrollController!;
    scroll.jumpTo(180);
    await tester.pumpAndSettle();
    final offset = scroll.offset;
    final feed = container.read(homeControllerProvider) as HomeLoaded;
    final feedRequests = api.requests.where((r) => r.uri.path == '/v1/hosts').length;
    final l = AppLocalizations.of(tester.element(find.byType(HomeView)));

    Future<void> capture(String name) async {
      final directory = Platform.environment['DILKI_FILTER_OVERLAY_CAPTURE_DIR'];
      if (directory == null) return;
      await settleAssets(tester);
      final boundary = frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bitmap = (await tester.runAsync(() => boundary.toImage(pixelRatio: 3)))!;
      final data = (await tester.runAsync(() => bitmap.toByteData(format: ui.ImageByteFormat.png)))!;
      await tester.runAsync(() async {
        final file = File('$directory/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data.buffer.asUint8List());
      });
      bitmap.dispose();
    }

    Future<void> open() async {
      await tester.tap(find.bySemanticsLabel(l.homeFilters));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/screen/14');
      expect(find.byType(HomeScreen), findsOneWidget, reason: 'Home must remain visible below the sheet.');
      expect(tester.state(find.byType(HomeScreen)), same(home));
      expect(ModalRoute.of(tester.element(find.byType(FilterSearchScreen)))!.opaque, isFalse);
      expect(find.byType(TopBarButton), findsNothing, reason: 'The sheet owns Close; no separate page back header.');
      expect(scroll.offset, offset);
      expect(tester.takeException(), isNull);
    }

    void expectPreserved() {
      expect(router.state.uri.path, '/screen/13');
      expect(tester.state(find.byType(HomeScreen)), same(home));
      expect(scroll.offset, offset);
      expect(container.read(homeControllerProvider), same(feed));
      expect(api.requests.where((r) => r.uri.path == '/v1/hosts').length, feedRequests);
      expect(container.read(feedFiltersProvider).activeCount, 0);
    }

    await capture('home-before');
    await open();
    await capture('filters-over-home');
    await tester.tap(find.descendant(of: find.byType(FilterSearchScreen), matching: find.text('Kannada')));
    await tester.tap(find.bySemanticsLabel(l.hostsClose));
    await tester.pumpAndSettle();
    expectPreserved();
    await open();
    final top = tester.getTopLeft(find.byType(DilkiSheet)).dy;
    await tester.tapAt(Offset(190, top / 2));
    await tester.pumpAndSettle();
    expectPreserved();
    await open();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expectPreserved();
    await open();
    await tester.tap(find.descendant(of: find.byType(FilterSearchScreen), matching: find.text('Kannada')));
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/13');
    expect(tester.state(find.byType(HomeScreen)), same(home));
    expect(container.read(feedFiltersProvider).languages, ['kn']);
    expect(api.requests.where((r) => r.uri.path == '/v1/hosts').last.queryParameters['languages'], 'kn');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.read(homeControllerProvider.notifier).stopPresenceUpdates();
  });

  testWidgets('user sees photo, applies a language filter, then taps through to real profile', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    final api = _Api();
    final connection = StreamController<bool>.broadcast();
    addTearDown(connection.close);
    final router = GoRouter(
      initialLocation: '/screen/13',
      routes: [
        GoRoute(path: '/screen/13', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/screen/14', builder: (_, _) => const FilterSearchScreen()),
        GoRoute(
          path: '/screen/16',
          builder: (context, state) => PageBackFrame(
            navigation: navigation,
            onBack: () =>
                () => context.pop(),
            navigateBack: (_) => context.pop(),
            child: HostProfileScreen(params: state.uri.queryParameters),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(_dio(api)),
          appVersionProvider.overrideWithValue('1.0.0'),
          onlineProvider.overrideWith((_) => connection.stream),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildAppTheme(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    connection.add(true);
    await tester.pumpAndSettle();
    final home = tester.widget<HostListCard>(find.byType(HostListCard));
    expect(home.name, 'DatabaseHost');
    expect(home.photo, isA<MemoryImage>());
    expect(home.onVoice, isNull);
    expect(find.text('All hosts'), findsNothing);
    final preview = find
        .descendant(of: find.byType(HostListCard), matching: find.byKey(const ValueKey('host-card-photo')))
        .first;
    final previewRect = tester.getRect(preview);
    expect(previewRect.height, closeTo(tester.getSize(find.byType(HostListCard)).height - 12, 0.01));
    expect(tester.getRect(find.text('DatabaseHost, 28')).bottom, lessThan(previewRect.bottom));
    expect(find.descendant(of: preview, matching: find.byType(ShaderMask)), findsAtLeastNWidgets(2));
    final container = ProviderScope.containerOf(tester.element(find.byType(HomeScreen)));
    unawaited(router.push<void>('/screen/14'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Search hosts by name'), findsNothing);
    expect(api.requests.any((r) => r.uri.path == '/v1/hosts/search'), isFalse);
    final language = find.text('Kannada').last;
    await tester.ensureVisible(language);
    await tester.tap(language);
    await tester.pumpAndSettle();
    final apply = find.text('Apply Filters');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(container.read(feedFiltersProvider).languages, ['kn']);
    expect(api.requests.where((r) => r.uri.path == '/v1/hosts').last.queryParameters['languages'], 'kn');

    Future<void> openFilters() async {
      unawaited(router.push<void>('/screen/14'));
      await tester.pumpAndSettle();
    }

    await openFilters();
    final selectedLanguage = tester.widget<DilkiChip>(
      find.ancestor(of: find.text('Kannada'), matching: find.byType(DilkiChip)),
    );
    expect(selectedLanguage.state, DilkiChipState.selected);
    await tester.tap(find.text('Video Only'));
    await tester.tap(find.text('Hindi'));
    await tester.ensureVisible(find.text('Apply Filters'));
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    final combined = api.requests.where((r) => r.uri.path == '/v1/hosts').last.queryParameters;
    expect(combined['mode'], 'VIDEO');
    expect(combined['languages'], 'hi,kn');
    expect(combined.containsKey('cursor'), isFalse);

    await openFilters();
    expect(
      tester.widget<SegmentedTabs<CallModeFilter>>(find.byType(SegmentedTabs<CallModeFilter>)).selected,
      CallModeFilter.video,
    );
    await tester.tap(find.text('Voice Only'));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(container.read(feedFiltersProvider).mode, 'VIDEO');

    await openFilters();
    await tester.ensureVisible(find.text('Reset Filters'));
    await tester.tap(find.text('Reset Filters'));
    await tester.ensureVisible(find.text('Apply Filters'));
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    final reset = api.requests.where((r) => r.uri.path == '/v1/hosts').last.queryParameters;
    expect(reset.containsKey('mode'), isFalse);
    expect(reset.containsKey('languages'), isFalse);
    expect(container.read(feedFiltersProvider).activeCount, 0);
    await tester.tap(find.text('DatabaseHost, 28').first);
    await tester.pumpAndSettle();
    expect(tester.widget<HostProfileScreen>(find.byType(HostProfileScreen)).params['id'], _id);
    expect(find.text('DatabaseHost'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(HostPhoto).first).dy, 0);
    expect(api.requests.any((r) => r.uri.path == '/v1/hosts/$_id'), isTrue);
    connection.add(false);
    api.homeOffline = true;
    final offlineRefresh = container.read(homeControllerProvider.notifier).refresh();
    await tester.pumpAndSettle();
    await offlineRefresh;
    expect((container.read(homeControllerProvider) as HomeLoaded).presenceUncertain, isTrue);
    expect((container.read(homeControllerProvider) as HomeLoaded).offline, isFalse);
    api.homeOffline = false;
    connection.add(true);
    await tester.pumpAndSettle();
    expect(find.byType(HostProfileScreen), findsOneWidget);
    expect((container.read(homeControllerProvider) as HomeLoaded).offline, isFalse);
    api.presence = 'OFFLINE';
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(
      (container.read(hostProfileControllerProvider(_id)).load as ProfileReady).profile.status,
      HostStatus.offline,
    );
    final homeRequests = api.requests.where((r) => r.uri.path == '/v1/home').length;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final before = api.requests.length;
    await tester.pump(const Duration(seconds: 50));
    expect(api.requests.length, before);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(container.read(hostProfileControllerProvider(_id)).load, isA<ProfileReady>());
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.uri.path == '/v1/home'), hasLength(homeRequests + 1));
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(HostProfileScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
