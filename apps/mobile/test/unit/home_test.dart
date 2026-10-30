import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/home/data/feed_repository.dart';
import 'package:frndu_mobile/features/home/home_controller.dart';
import 'package:frndu_mobile/features/home/home_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/hosts/status_badge.dart';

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

FeedHost _host(String id) => FeedHost(
  id: id,
  name: 'Host $id',
  photoUrl: null,
  presence: HostPresence.online,
  countryCode: 'IN',
  languages: const ['Hindi'],
  rating: 4.8,
  voiceRate: 40,
  videoRate: 80,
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
          supportedLocales: const [Locale('en'), Locale('hi')],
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
              onCategory: (_) {},
              onHost: (_) {},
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
      expect(find.byType(FrnduSpinner), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('a first load that is still running shows the skeleton without any banner', (tester) async {
      await pump(tester);
      expect(find.text(en.homeLoadError), findsNothing);
      expect(find.byType(SingleChildScrollView), findsNothing, reason: 'nothing to pull yet');
    });
  });
}
