import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A feed that answers from fields the test sets: [failure] makes every call throw.
class _FakeFeed implements FeedRepository {
  List<FeedHost> recent = [];
  Future<List<FeedHost>>? recentPending;
  int recentCalls = 0;
  bool deferPresence = false;
  final presenceRequests = <Completer<Map<String, HostPresenceUpdate>>>[];

  @override
  Future<List<FeedHost>> recentOnline({
    required DateTime since,
    required FeedCategory category,
    required FeedFilters filters,
  }) async {
    recentCalls++;
    return recentPending ?? recent;
  }

  AppFailure? failure;
  AppFailure? nextPageFailure;
  Completer<HostsPage>? pendingFirstPage;
  CachedFeed? saved;
  var homeCalls = 0;

  /// One page per entry; each names the next cursor.
  var pages = <HostsPage>[
    _page(['HST-1', 'HST-2'], null),
  ];

  @override
  Future<HomeSummary> home() async {
    homeCalls++;
    if (failure != null) throw failure!;
    return _summary;
  }

  @override
  Future<HostsPage> hosts({required FeedCategory category, required FeedFilters filters, String? cursor}) async {
    if (failure != null) throw failure!;
    if (cursor == null && pendingFirstPage != null) return pendingFirstPage!.future;
    if (cursor != null && nextPageFailure != null) throw nextPageFailure!;
    return pages[cursor == null ? 0 : int.parse(cursor)];
  }

  @override
  Future<Map<String, HostPresenceUpdate>> presence(List<String> ids) async {
    if (!deferPresence) return {};
    final pending = Completer<Map<String, HostPresenceUpdate>>();
    presenceRequests.add(pending);
    return pending.future;
  }

  @override
  Future<CachedFeed?> cached() async => saved;
}

const _summary = HomeSummary(
  balance: 1250,
  nickname: 'Aarav',
  avatarUrl: null,
  banners: [],
  categories: FeedCategory.values,
  verificationPending: false,
);

FeedHost _host(
  String id, {
  HostPresence presence = HostPresence.online,
  int? voiceRate = 40,
  int? videoRate = 80,
  String? state = 'Karnataka',
  bool chatEnabled = true,
  bool nonBillableVoice = false,
  DateTime? wentOnlineAt,
}) => FeedHost(
  id: id,
  name: 'Host $id',
  photoUrl: null,
  presence: presence,
  wentOnlineAt: wentOnlineAt,
  countryCode: 'IN',
  state: state,
  languages: const ['Hindi'],
  rating: 4.8,
  voiceRate: voiceRate,
  videoRate: videoRate,
  chatEnabled: chatEnabled,
  nonBillableVoice: nonBillableVoice,
);

HostsPage _page(List<String> ids, String? next, {List<String> featured = const [], DateTime? observedAt}) => HostsPage(
  featured: featured.map(_host).toList(),
  items: ids.map(_host).toList(),
  nextCursor: next,
  observedAt: observedAt,
);

const _serverError = ApiFailure(status: 500, code: 'SERVER_ERROR');

ProviderContainer _container(_FakeFeed feed) {
  final c = ProviderContainer(
    overrides: [feedRepositoryProvider.overrideWithValue(feed)],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  c.listen(homeControllerProvider, (_, _) {});
  return c;
}

HomeState _state(ProviderContainer c) => c.read(homeControllerProvider);

void main() {
  group('new online arrivals', () {
    final baseline = DateTime.utc(2026, 12, 3, 10);
    test('new filters can poll while an obsolete generation is pending', () async {
      final feed = _FakeFeed()
        ..pages = [
          _page(['host'], null, observedAt: baseline),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      final ctrl = c.read(homeControllerProvider.notifier);
      feed.deferPresence = true;
      addTearDown(() {
        for (final request in feed.presenceRequests) {
          if (!request.isCompleted) request.complete({});
        }
      });
      final obsolete = ctrl.pollPresence();
      expect(feed.presenceRequests, hasLength(1));
      c.read(feedFiltersProvider.notifier).apply(const FeedFilters(languages: ['kn']));
      await pumpEventQueue();
      ctrl.watchNewOnline(true);
      expect(feed.presenceRequests, hasLength(2));
      feed.presenceRequests.first.complete({});
      await obsolete;
      await ctrl.pollPresence();
      expect(feed.presenceRequests, hasLength(2));
      feed.presenceRequests.last.complete({});
      await pumpEventQueue();
      expect(feed.recentCalls, 1);
    });
    FeedHost arrival(int n, {HostPresence presence = HostPresence.online}) => _host(
      'new-$n',
      presence: presence,
      wentOnlineAt: baseline.add(Duration(seconds: n)),
    );

    test('initial snapshot entries and obsolete requests do not create false arrivals', () async {
      final initial = arrival(1);
      final feed = _FakeFeed()
        ..pages = [
          HostsPage(featured: const [], items: [initial], nextCursor: null, observedAt: baseline),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      final ctrl = c.read(homeControllerProvider.notifier);
      feed.recent = [initial];
      ctrl.watchNewOnline(true);
      await pumpEventQueue();
      expect((_state(c) as HomeLoaded).newlyOnline, isEmpty);
      final response = Completer<List<FeedHost>>();
      feed.recentPending = response.future;
      final pending = ctrl.pollPresence();
      await pumpEventQueue();
      await ctrl.refresh();
      response.complete([arrival(2)]);
      await pending;
      expect((_state(c) as HomeLoaded).newlyOnline, isEmpty);
    });

    test(
      'only polls global arrivals after the top three, caps at five and never resurrects dropped arrivals',
      () async {
        final feed = _FakeFeed()
          ..pages = [
            _page(['old-1', 'old-2'], null, observedAt: baseline),
          ];
        final c = _container(feed);
        await pumpEventQueue();
        final ctrl = c.read(homeControllerProvider.notifier);
        await ctrl.pollPresence();
        expect(feed.recentCalls, 0);
        feed.recent = [for (var n = 1; n <= 6; n++) arrival(n)];
        ctrl.watchNewOnline(true);
        await pumpEventQueue();
        expect((_state(c) as HomeLoaded).newlyOnline.map((h) => h.id), ['new-6', 'new-5', 'new-4', 'new-3', 'new-2']);
        feed.recent = [for (var n = 1; n <= 5; n++) arrival(n), arrival(6, presence: HostPresence.offline)];
        await ctrl.pollPresence();
        expect((_state(c) as HomeLoaded).newlyOnline.map((h) => h.id), ['new-5', 'new-4', 'new-3', 'new-2']);
        feed.recent = [arrival(7), arrival(7), arrival(8, presence: HostPresence.busy)];
        await ctrl.pollPresence();
        expect((_state(c) as HomeLoaded).newlyOnline.map((h) => h.id), ['new-7']);
        feed.recent = [];
        await ctrl.pollPresence();
        expect((_state(c) as HomeLoaded).newlyOnline, isEmpty);
        ctrl.watchNewOnline(false);
        final calls = feed.recentCalls;
        await ctrl.pollPresence();
        expect(feed.recentCalls, calls);
      },
    );

    test('ignores historical online hosts, clears after a successful refresh and supports older APIs', () async {
      final feed = _FakeFeed()
        ..pages = [
          _page(['old'], null, observedAt: baseline),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      final ctrl = c.read(homeControllerProvider.notifier);
      feed.recent = [_host('historic', wentOnlineAt: baseline.subtract(const Duration(seconds: 1))), arrival(1)];
      ctrl.watchNewOnline(true);
      await pumpEventQueue();
      expect((_state(c) as HomeLoaded).newlyOnline.map((h) => h.id), ['new-1']);
      feed.pages = [
        _page(['new-1'], null, observedAt: baseline.add(const Duration(seconds: 10))),
      ];
      await ctrl.refresh();
      expect((_state(c) as HomeLoaded).newlyOnline, isEmpty);
      await ctrl.pollPresence();
      expect((_state(c) as HomeLoaded).newlyOnline, isEmpty);
      feed.pages = [
        _page(['old-api'], null),
      ];
      await ctrl.refresh();
      final calls = feed.recentCalls;
      await ctrl.pollPresence();
      expect(feed.recentCalls, calls);
    });
  });

  group('HomeController', () {
    for (final failure in <AppFailure>[
      const NetworkFailure(),
      const NetworkFailure(timedOut: true),
      const ApiFailure(status: 403, code: 'FORBIDDEN'),
      const ApiFailure(status: 404, code: 'NOT_FOUND'),
      const ApiFailure(status: 429, code: 'RATE_LIMITED'),
      const ApiFailure(status: 503, code: 'UNAVAILABLE'),
    ]) {
      test('failed first load retains $failure', () async {
        final feed = _FakeFeed()..failure = failure;
        final c = _container(feed);
        await pumpEventQueue();
        expect((_state(c) as HomeFailed).failure, same(failure));
      });
    }

    test('cancelled refresh retains the loaded feed without raising an error', () async {
      final feed = _FakeFeed();
      final c = _container(feed);
      await pumpEventQueue();
      final hosts = (_state(c) as HomeLoaded).hosts;
      feed.failure = const CancelledFailure();
      await c.read(homeControllerProvider.notifier).refresh();
      final current = _state(c) as HomeLoaded;
      expect(current.hosts, same(hosts));
      expect(current.failure, isNull);
      expect(current.presenceUncertain, isFalse);
      expect(current.refreshing, isFalse);
    });

    test('failed unfiltered refresh retains visible hosts before an older disk cache', () async {
      final feed = _FakeFeed()..saved = CachedFeed(summary: _summary, page: _page(['old-cache'], null));
      final c = _container(feed);
      await pumpEventQueue();
      const failure = NetworkFailure(timedOut: true);
      feed.failure = failure;
      await c.read(homeControllerProvider.notifier).refresh();
      final current = _state(c) as HomeLoaded;
      expect(current.hosts.map((host) => host.id), ['HST-1', 'HST-2']);
      expect(current.failure, same(failure));
      expect(current.presenceUncertain, isTrue);
      feed.failure = null;
      await c.read(homeControllerProvider.notifier).refresh();
      expect((_state(c) as HomeLoaded).failure, isNull);
      expect((_state(c) as HomeLoaded).presenceUncertain, isFalse);
    });

    test('a failed first load is HomeFailed, and a refresh that works loads the feed', () async {
      final feed = _FakeFeed()..failure = _serverError;
      final c = _container(feed);
      await pumpEventQueue();
      expect(_state(c), isA<HomeFailed>().having((s) => s.refreshing, 'refreshing', isFalse));

      feed.failure = null;
      final retry = c.read(homeControllerProvider.notifier).refresh();
      expect(_state(c), isA<HomeFailed>().having((s) => s.refreshing, 'refreshing', isTrue));
      await retry;
      expect(_state(c), isA<HomeLoaded>().having((s) => s.hosts.map((h) => h.id), 'hosts', ['HST-1', 'HST-2']));
    });

    test('switching the app language loads the feed again', () async {
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
      final feed = _FakeFeed();
      final c = _container(feed);
      await pumpEventQueue();
      expect(feed.homeCalls, 1);

      await c.read(localeControllerProvider.notifier).set(const Locale('ta'));
      await pumpEventQueue();
      expect(feed.homeCalls, 2);
      expect(_state(c), isA<HomeLoaded>().having((s) => s.refreshing, 'refreshing', isFalse));
    });

    test('a refresh that fails again stays HomeFailed and stops working', () async {
      final feed = _FakeFeed()..failure = _serverError;
      final c = _container(feed);
      await pumpEventQueue();
      await c.read(homeControllerProvider.notifier).refresh();
      expect(_state(c), isA<HomeFailed>().having((s) => s.refreshing, 'refreshing', isFalse));
      expect(feed.homeCalls, 2);
    });

    test('no network shows the saved feed with the offline flag; with nothing saved it fails', () async {
      final saved = CachedFeed(summary: _summary, page: _page(['HST-9'], null));
      final feed = _FakeFeed()
        ..failure = const NetworkFailure()
        ..saved = saved;
      final c = _container(feed);
      await pumpEventQueue();
      expect(_state(c), isA<HomeLoaded>().having((s) => s.offline, 'offline', isTrue));

      final bare = _FakeFeed()..failure = const NetworkFailure();
      final c2 = _container(bare);
      await pumpEventQueue();
      expect(_state(c2), isA<HomeFailed>());
    });

    test('new filters hide previous results and never fall back to the unfiltered cache', () async {
      final feed = _FakeFeed()..saved = CachedFeed(summary: _summary, page: _page(['unfiltered-cache'], null));
      final c = _container(feed);
      await pumpEventQueue();
      feed.pendingFirstPage = Completer<HostsPage>();
      c.read(feedFiltersProvider.notifier).apply(const FeedFilters(mode: 'VIDEO', languages: ['kn']));
      expect(_state(c), isA<HomeLoading>());
      feed.pendingFirstPage!.completeError(const NetworkFailure());
      await pumpEventQueue();
      expect(_state(c), isA<HomeFailed>());
      expect(c.read(feedFiltersProvider).mode, 'VIDEO');
      expect(c.read(feedFiltersProvider).languages, ['kn']);
    });

    test('failed refresh keeps matching filtered results instead of the default cached feed', () async {
      final feed = _FakeFeed()..saved = CachedFeed(summary: _summary, page: _page(['unfiltered-cache'], null));
      final c = _container(feed);
      await pumpEventQueue();
      feed.pages = [
        _page(['filtered-result'], null),
      ];
      c.read(feedFiltersProvider.notifier).apply(const FeedFilters(languages: ['kn']));
      await pumpEventQueue();
      feed.failure = const NetworkFailure();
      await c.read(homeControllerProvider.notifier).refresh();
      final loaded = _state(c) as HomeLoaded;
      expect(loaded.listed.map((h) => h.id), ['filtered-result']);
      expect(loaded.presenceUncertain, isTrue);
    });

    test('the next page is appended when the grid nears its end, and the last page stops it', () async {
      final feed = _FakeFeed()
        ..pages = [
          _page(['HST-1', 'HST-2'], '1', featured: ['HST-0']),
          _page(['HST-3'], null),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      final ctrl = c.read(homeControllerProvider.notifier);
      expect((_state(c) as HomeLoaded).nextCursor, '1');
      await ctrl.loadMore();
      final loaded = _state(c) as HomeLoaded;
      expect(loaded.hosts.map((h) => h.id), ['HST-1', 'HST-2', 'HST-3']);
      expect(loaded.nextCursor, isNull);
      await ctrl.loadMore();
      expect((_state(c) as HomeLoaded).hosts, hasLength(3));
    });

    test('the one list puts featured first, then the pages, each host once', () async {
      final feed = _FakeFeed()
        ..pages = [
          _page(['HST-1', 'HST-2'], null, featured: ['HST-0', 'HST-1']),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      expect((_state(c) as HomeLoaded).listed.map((h) => h.id), ['HST-0', 'HST-1', 'HST-2']);
    });

    test('an obsolete server cursor refreshes the feed instead of trapping pagination', () async {
      final feed = _FakeFeed()
        ..pages = [
          _page(['HST-1'], '1'),
          _page(['HST-2'], null),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      feed.nextPageFailure = const ApiFailure(status: 422, code: 'HOST_CURSOR_INVALID');
      feed.pages[0] = _page(['HST-3'], null);
      await c.read(homeControllerProvider.notifier).loadMore();
      final state = _state(c) as HomeLoaded;
      expect(state.listed.map((host) => host.id), ['HST-3']);
      expect(state.nextCursor, isNull);
      expect(state.loadingMore, isFalse);
    });

    test('server online times order loaded hosts and presence updates preserve heartbeat position', () async {
      final earlier = DateTime.utc(2026, 12, 3, 9), later = DateTime.utc(2026, 12, 3, 10);
      final feed = _FakeFeed()
        ..pages = [
          HostsPage(
            featured: const [],
            items: [
              _host('offline', presence: HostPresence.offline),
              _host('busy', presence: HostPresence.busy, wentOnlineAt: later),
              _host('older', wentOnlineAt: earlier),
              _host('newer', wentOnlineAt: later),
            ],
            nextCursor: null,
          ),
        ];
      final c = _container(feed);
      await pumpEventQueue();
      List<String> order() => (_state(c) as HomeLoaded).listed.map((h) => h.id).toList();
      expect(order(), ['newer', 'older', 'busy', 'offline']);
      final controller = c.read(homeControllerProvider.notifier);
      final newest = later.add(const Duration(minutes: 1));
      controller.applyPresence({'offline': HostPresenceUpdate(HostPresence.online, wentOnlineAt: newest)});
      expect(order(), ['offline', 'newer', 'older', 'busy']);
      controller.applyPresence({'older': HostPresenceUpdate(HostPresence.online, wentOnlineAt: earlier)});
      expect(order().first, 'offline');
      controller.applyPresence({'offline': const HostPresenceUpdate(HostPresence.offline)});
      expect(order(), ['newer', 'older', 'busy', 'offline']);
      controller.applyPresence({'older': HostPresenceUpdate(HostPresence.online, wentOnlineAt: newest)});
      expect(order().first, 'older');
    });
  });

  group('FeedHost state', () {
    Json wire([Map<String, Object?> extra = const {}]) => Json({
      'id': 'HST-1',
      'name': 'Priya',
      'photo_url': null,
      'presence': 'ONLINE',
      'country': 'IN',
      'languages': ['Hindi'],
      'rating': 4.8,
      'voice_rate': 40,
      'video_rate': 80,
      ...extra,
    });

    test('reads the Indian state; absent or null is null', () {
      expect(FeedHost.fromJson(wire({'state': 'Karnataka'})).state, 'Karnataka');
      expect(FeedHost.fromJson(wire()).state, isNull);
      expect(FeedHost.fromJson(wire({'state': null})).state, isNull);
      expect(FeedHost.fromJson(wire({'state': 'Kerala'})).withPresence(HostPresence.busy).state, 'Kerala');
    });

    test('a state that is not a string is a contract failure', () {
      expect(() => FeedHost.fromJson(wire({'state': 7})), throwsA(isA<ContractFailure>()));
    });

    test('non-billable voice capability is explicit and survives presence updates without a price', () {
      final host = FeedHost.fromJson(wire({'voice_rate': null, 'video_rate': null, 'non_billable_voice': true}));
      expect(host.nonBillableVoice, isTrue);
      expect(host.voiceRate, isNull);
      expect(host.withPresence(HostPresence.busy).nonBillableVoice, isTrue);
      expect(FeedHost.fromJson(wire({'voice_rate': null})).nonBillableVoice, isFalse);
      expect(() => FeedHost.fromJson(wire({'non_billable_voice': 'true'})), throwsA(isA<ContractFailure>()));
    });
  });

  group('HomeView host list', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<List<String>> pump(WidgetTester tester, List<FeedHost> hosts) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: HomeView(
              name: 'Aarav',
              initial: 'A',
              avatar: null,
              balance: '1,250',
              feed: HomeFeedUi(banners: const [], hosts: hosts),
              notice: null,
              filterCount: 0,
              image: (_) => null,
              onAvatar: () {},
              onBalance: () {},
              onFilters: () {},
              onBanner: (_) {},
              onHost: (h) => taps.add('host ${h.id}'),
              onCall: (h, kind) => taps.add('${kind.wire} ${h.id}'),
              onMessage: (h) => taps.add('message ${h.id}'),
              onQuickMatch: () {},
              onRefresh: () async {},
              onNearEnd: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      return taps;
    }

    testWidgets('unavailable chat cannot open a conversation', (tester) async {
      final taps = await pump(tester, [_host('HST-1', chatEnabled: false)]);
      expect(tester.widget<HostListCard>(find.byType(HostListCard)).onMessage, isNull);
      await tester.tap(find.bySemanticsLabel(en.homeCardMessage('Host HST-1')));
      expect(taps, isEmpty);
    });

    testWidgets('long feeds build only nearby cards', (tester) async {
      await pump(tester, List.generate(120, (i) => _host('HST-$i')));
      expect(find.byType(HostListCard).evaluate().length, lessThan(10));
      expect(find.text('Host HST-119'), findsNothing);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(find.byType(HostListCard).evaluate().length, lessThan(10));
      expect(tester.takeException(), isNull);
    });

    testWidgets('one full-width card per host with the state, the rating and no category chips', (tester) async {
      await pump(tester, [_host('HST-1'), _host('HST-2', state: null)]);
      expect(find.byType(HostListCard), findsNWidgets(2));
      final cardSize = tester.getSize(find.byType(HostListCard).first);
      expect(cardSize.width, 358);
      expect(cardSize.height, lessThanOrEqualTo(HostListCard.heightFor(342)));
      expect(
        tester.getRect(find.byType(HostListCard).last).bottom,
        lessThanOrEqualTo(tester.getRect(find.bySemanticsLabel(en.homeQuickMatch)).top - 12),
      );
      expect(find.text('Karnataka'), findsOneWidget, reason: 'a host without a state shows none');
      expect(find.text('Hindi'), findsNWidgets(2), reason: 'each language is a chip');
      expect(find.text('4.8'), findsNWidgets(2));
      expect(find.text(en.homeCardRate(40)), findsNWidgets(2));
      expect(find.text(en.homeCardRate(80)), findsNWidgets(2));
      expect(find.text(en.homeCategoryPopular), findsNothing);
      expect(find.text(en.homeAllHosts), findsNothing);
    });

    testWidgets('the card opens 16; voice, video and message call back with the host', (tester) async {
      final taps = await pump(tester, [_host('HST-1')]);
      await tester.tap(find.text('Host HST-1'));
      await tester.tap(find.bySemanticsLabel(en.homeCardVoiceCall('Host HST-1')));
      await tester.tap(find.bySemanticsLabel(en.homeCardVideoCall('Host HST-1')));
      await tester.tap(find.bySemanticsLabel(en.homeCardMessage('Host HST-1')));
      expect(taps, ['host HST-1', 'voice HST-1', 'video HST-1', 'message HST-1']);
    });

    testWidgets('online test-call card enables only voice without a diamond price', (tester) async {
      final taps = await pump(tester, [_host('HST-1', voiceRate: null, videoRate: null, nonBillableVoice: true)]);
      await tester.tap(find.bySemanticsLabel(en.homeCardVoiceCall('Host HST-1')));
      await tester.tap(find.bySemanticsLabel(en.homeCardVideoCall('Host HST-1')));
      expect(taps, ['voice HST-1']);
      expect(find.text(en.homeCardVoice), findsOneWidget);
      expect(find.text(en.homeCardRate(0)), findsNothing);
    });

    testWidgets('test-call capability cannot enable offline, busy, or non-allowlisted cards', (tester) async {
      for (final presence in HostPresence.values) {
        final enabled = presence == HostPresence.online;
        final taps = await pump(tester, [
          _host('HST-1', presence: presence, voiceRate: null, videoRate: null, nonBillableVoice: !enabled),
        ]);
        await tester.tap(find.bySemanticsLabel(en.homeCardVoiceCall('Host HST-1')));
        expect(taps, isEmpty);
      }
    });

    testWidgets('a mode that is off, or a host who is not online, cannot be called; message still works', (
      tester,
    ) async {
      final taps = await pump(tester, [_host('HST-1', videoRate: null), _host('HST-2', presence: HostPresence.busy)]);
      await tester.tap(find.bySemanticsLabel(en.homeCardVideoCall('Host HST-1')));
      await tester.tap(find.bySemanticsLabel(en.homeCardVoiceCall('Host HST-2')));
      await tester.tap(find.bySemanticsLabel(en.homeCardVideoCall('Host HST-2')));
      // The message button now ends the call row, below the first screenful.
      await tester.ensureVisible(find.bySemanticsLabel(en.homeCardMessage('Host HST-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(en.homeCardMessage('Host HST-2')));
      expect(taps, ['message HST-2']);
      expect(
        find.descendant(
          of: find.bySemanticsLabel(en.homeCardVideoCall('Host HST-1')),
          matching: find.text(en.homeCardVideo),
        ),
        findsOneWidget,
        reason: 'no video rate: the word, no rate',
      );
    });
  });

  group('HomeView after a failed load', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<List<int>> pump(
      WidgetTester tester, {
      HomeNotice? notice,
      bool retrying = false,
      AppFailure? failure,
      bool online = true,
    }) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final refreshes = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: HomeView(
              name: null,
              initial: 'A',
              avatar: null,
              balance: null,
              feed: null,
              notice: notice,
              filterCount: 0,
              image: (_) => null,
              onAvatar: () {},
              onBalance: () {},
              onFilters: () {},
              onBanner: (_) {},
              onHost: (_) {},
              onCall: (_, _) {},
              onMessage: (_) {},
              onQuickMatch: () {},
              onRefresh: () async => refreshes.add(refreshes.length),
              onNearEnd: () {},
              retrying: retrying,
              failure: failure,
              online: online,
            ),
          ),
        ),
      );
      await tester.pump();
      return refreshes;
    }

    testWidgets('the error is shown, not an endless skeleton, and a pull down tries again once', (tester) async {
      final refreshes = await pump(tester, notice: HomeNotice.error);
      expect(find.text(en.homeLoadFailedTitle), findsOneWidget);
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text(en.homeQuickMatch), findsNothing, reason: 'no feed, no Quick Match');
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(refreshes, hasLength(1), reason: 'one request per pull');
    });

    testWidgets('retry keeps the error card visible and disables repeat taps', (tester) async {
      await pump(tester, notice: HomeNotice.error, retrying: true);
      expect(find.text(en.homeLoadFailedTitle), findsOneWidget);
      expect(find.byType(Skeleton), findsNothing);
      expect(tester.widget<DilkiButton>(find.byType(DilkiButton)).onPressed, isNull);
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('visible retry button works without a pull gesture', (tester) async {
      final refreshes = await pump(tester, notice: HomeNotice.error, failure: const NetworkFailure(timedOut: true));
      expect(find.text(en.failureTimeoutBody), findsOneWidget);
      await tester.tap(find.text(en.hostsTryAgain));
      expect(refreshes, hasLength(1));
    });

    for (final failure in <AppFailure>[
      const NetworkFailure(),
      const NetworkFailure(timedOut: true),
      const ApiFailure(status: 403, code: 'FORBIDDEN'),
      const ApiFailure(status: 404, code: 'NOT_FOUND'),
      const ApiFailure(status: 429, code: 'RATE_LIMITED'),
      const ApiFailure(status: 503, code: 'UNAVAILABLE'),
    ]) {
      testWidgets('failure card explains $failure', (tester) async {
        await pump(tester, notice: HomeNotice.error, failure: failure);
        final expected = FailureMessage.resolve(en, failure: failure, title: en.homeLoadFailedTitle, online: true);
        expect(find.byType(FailureStateCard), findsOneWidget);
        expect(find.text(expected.body), findsOneWidget);
        expect(find.text(en.hostsTryAgain), expected.retryable ? findsOneWidget : findsNothing);
        expect(find.byType(Skeleton), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a first load that is still running shows the skeleton without any banner', (tester) async {
      await pump(tester);
      expect(find.text(en.homeLoadError), findsNothing);
      expect(find.byType(SingleChildScrollView), findsNothing, reason: 'nothing to pull yet');
    });
  });
}
