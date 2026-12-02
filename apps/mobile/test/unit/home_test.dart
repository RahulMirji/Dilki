import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A feed that answers from fields the test sets: [failure] makes every call throw.
class _FakeFeed implements FeedRepository {
  AppFailure? failure;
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
    return pages[cursor == null ? 0 : int.parse(cursor)];
  }

  @override
  Future<Map<String, HostPresence>> presence(List<String> ids) async => {};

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
}) => FeedHost(
  id: id,
  name: 'Host $id',
  photoUrl: null,
  presence: presence,
  countryCode: 'IN',
  state: state,
  languages: const ['Hindi'],
  rating: 4.8,
  voiceRate: voiceRate,
  videoRate: videoRate,
  chatEnabled: chatEnabled,
  nonBillableVoice: nonBillableVoice,
);

HostsPage _page(List<String> ids, String? next, {List<String> featured = const []}) =>
    HostsPage(featured: featured.map(_host).toList(), items: ids.map(_host).toList(), nextCursor: next);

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
  group('HomeController', () {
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
              initial: 'A',
              avatar: null,
              balance: '1,250',
              feed: HomeFeedUi(banners: const [], hosts: hosts),
              notice: null,
              filterCount: 0,
              image: (_) => null,
              onAvatar: () {},
              onBalance: () {},
              onSearch: () {},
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
      expect(cardSize.width, 342);
      expect(cardSize.height, lessThan(HostListCard.heightFor(cardSize.width)));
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
      expect(find.text(en.homeCardVideo), findsOneWidget, reason: 'no video rate: the word, no rate');
    });
  });

  group('HomeView after a failed load', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<List<int>> pump(WidgetTester tester, {HomeNotice? notice, bool retrying = false}) async {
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
              initial: 'A',
              avatar: null,
              balance: null,
              feed: null,
              notice: notice,
              filterCount: 0,
              image: (_) => null,
              onAvatar: () {},
              onBalance: () {},
              onSearch: () {},
              onFilters: () {},
              onBanner: (_) {},
              onHost: (_) {},
              onCall: (_, _) {},
              onMessage: (_) {},
              onQuickMatch: () {},
              onRefresh: () async => refreshes.add(refreshes.length),
              onNearEnd: () {},
              retrying: retrying,
            ),
          ),
        ),
      );
      await tester.pump();
      return refreshes;
    }

    testWidgets('the error is shown, not an endless skeleton, and a pull down tries again once', (tester) async {
      final refreshes = await pump(tester, notice: HomeNotice.error);
      expect(find.text(en.homeLoadError), findsOneWidget);
      expect(find.text(en.homeQuickMatch), findsNothing, reason: 'no feed, no Quick Match');
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(refreshes, hasLength(1), reason: 'one request per pull');
    });

    testWidgets('while a pull is trying again a spinner shows under the banner', (tester) async {
      await pump(tester, notice: HomeNotice.error, retrying: true);
      expect(find.text(en.homeLoadError), findsOneWidget);
      expect(find.byType(DilkiSpinner), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('a first load that is still running shows the skeleton without any banner', (tester) async {
      await pump(tester);
      expect(find.text(en.homeLoadError), findsNothing);
      expect(find.byType(SingleChildScrollView), findsNothing, reason: 'nothing to pull yet');
    });
  });
}
