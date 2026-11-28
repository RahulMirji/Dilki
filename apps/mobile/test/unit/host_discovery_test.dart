import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/home/home_screen.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_screen.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_screen.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
  Completer<void>? delayFirstPage;
  bool delayed = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(options);
    expect(options.headers['Authorization'], 'Bearer viewer');
    if (options.uri.path.endsWith('/photo')) {
      return ResponseBody.fromBytes(
        File('assets/avatars/v1-female-01.webp').readAsBytesSync(),
        200,
        headers: {
          Headers.contentTypeHeader: ['image/webp'],
        },
      );
    }
    final Object response;
    switch (options.uri.path) {
      case '/v1/home':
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
          'items': [_host(cursor == null ? _id : '00000000-0000-4000-8000-000000000002')],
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
        response = {
          'presence': {for (final id in (options.queryParameters['ids']! as String).split(',')) id: presence},
        };
      case '/v1/hosts/$_id':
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
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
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

  test('presence updates home and profile without reloading profile details', () async {
    final api = _Api();
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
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

  test('host photo provider uses authenticated API transport', () async {
    final api = _Api();
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
    addTearDown(container.dispose);
    final photo = await container.read(hostPhotoProvider('/hosts/$_id/photo?v=asset').future);
    expect(photo, isA<MemoryImage>());
    expect(api.requests.single.uri.origin, 'https://api.test');
    expect(api.requests.single.uri.queryParameters['v'], 'asset');
  });

  testWidgets('user sees photo, applies a language filter, then taps through to real profile', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    final api = _Api();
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
          onlineProvider.overrideWith((_) => Stream.value(true)),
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
    final home = tester.widget<HostListCard>(find.byType(HostListCard));
    expect(home.name, 'DatabaseHost');
    expect(home.photo, isA<MemoryImage>());
    expect(home.onVoice, isNull);
    expect(find.text('All hosts'), findsNothing);
    final preview = find
        .descendant(of: find.byType(HostListCard), matching: find.byKey(const ValueKey('host-card-photo')))
        .first;
    final previewRect = tester.getRect(preview);
    expect(previewRect.height, closeTo(tester.getSize(find.byType(HostListCard)).height - 16, 0.01));
    expect(tester.getRect(find.text('DatabaseHost, 28')).bottom, lessThan(previewRect.bottom));
    expect(find.descendant(of: preview, matching: find.byType(ShaderMask)), findsAtLeastNWidgets(2));
    final container = ProviderScope.containerOf(tester.element(find.byType(HomeScreen)));
    unawaited(router.push<void>('/screen/14'));
    await tester.pumpAndSettle();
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
    await tester.tap(find.text('DatabaseHost, 28').first);
    await tester.pumpAndSettle();
    expect(tester.widget<HostProfileScreen>(find.byType(HostProfileScreen)).params['id'], _id);
    expect(find.text('DatabaseHost'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(HostPhoto).first).dy, 0);
    expect(api.requests.any((r) => r.uri.path == '/v1/hosts/$_id'), isTrue);
    api.presence = 'OFFLINE';
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(
      (container.read(hostProfileControllerProvider(_id)).load as ProfileReady).profile.status,
      HostStatus.offline,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final before = api.requests.length;
    await tester.pump(const Duration(seconds: 50));
    expect(api.requests.length, before);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(HostProfileScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
