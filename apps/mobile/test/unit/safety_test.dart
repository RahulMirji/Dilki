import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/safety/blocked/blocked_controller.dart';
import 'package:dilki_mobile/features/safety/blocked/blocked_screen.dart';
import 'package:dilki_mobile/features/safety/center/safety_controller.dart';
import 'package:dilki_mobile/features/safety/center/safety_screen.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/features/safety/data/safety_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, [this.body]);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    if (body == null) return ResponseBody.fromString('', status);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

const _rohanJson = {
  'user_id': 'USR-2041',
  'display_name': 'Rohan_K',
  'avatar_url': null,
  'blocked_at': '2026-10-02T09:30:00Z',
};

BlockedUser _user(String id, String name) =>
    BlockedUser.fromJson(Json.of({..._rohanJson, 'user_id': id, 'display_name': name}));

class _FakeBlocks implements BlocksRepository {
  _FakeBlocks(this.items);

  List<BlockedUser> items;
  AppFailure? listFailure;
  AppFailure? unblockFailure;
  Completer<void>? unblockGate;
  final unblocked = <String>[];
  final cursors = <String?>[];
  var lists = 0;

  /// Pages after the first, by cursor.
  final pages = <String, BlockedPage>{};
  String? firstCursor;

  @override
  Future<BlockedPage> list({String? cursor}) async {
    lists++;
    cursors.add(cursor);
    if (listFailure != null) throw listFailure!;
    if (cursor != null) return pages[cursor]!;
    return BlockedPage(items: items, nextCursor: firstCursor);
  }

  final blocked = <String>[];

  @override
  Future<void> block(String userId) async => blocked.add(userId);

  @override
  Future<void> unblock(String userId) async {
    unblocked.add(userId);
    await unblockGate?.future;
    if (unblockFailure != null) throw unblockFailure!;
  }
}

const _indiaJson = {
  'region': 'India',
  'helplines': [
    {'kind': 'EMERGENCY', 'label': 'Emergency', 'number': '112'},
    {'kind': 'HELPLINE', 'label': 'Cyber crime helpline', 'number': '1930'},
  ],
  'note': 'Numbers to be confirmed by Legal before launch.',
};

class _FakeSafety implements SafetyRepository {
  _FakeSafety([Object? body]) : body = body ?? _indiaJson;

  Object body;
  AppFailure? failure;
  Object? savedBody;
  var calls = 0;

  @override
  Future<SafetyResources> resources() async {
    calls++;
    if (failure != null) throw failure!;
    return SafetyResources.fromJson(body);
  }

  @override
  Future<SafetyResources?> saved() async => savedBody == null ? null : SafetyResources.fromJson(savedBody);
}

ProviderContainer _container(_FakeBlocks repo) {
  final c = ProviderContainer(overrides: [blocksRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(blockedControllerProvider, (_, _) {});
  return c;
}

/// The dialog's primary button (the row pills are not DilkiButtons).
final _confirmButton = find.byWidgetPredicate((w) => w is DilkiButton && w.label == 'Unblock');

void main() {
  test('reviewed India emergency resources exist before the first successful network request', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(_dio(_Server(503))),
        chatAccountProvider.overrideWithValue('account-a'),
      ],
    );
    addTearDown(c.dispose);
    final saved = await c.read(safetyRepositoryProvider).saved();
    expect(saved?.emergency?.number, '112');
    await expectLater(c.read(safetyRepositoryProvider).resources(), throwsA(isA<ApiFailure>()));
    expect((await c.read(safetyRepositoryProvider).saved())?.emergency?.number, '112');
    final a = SafetyCache(SharedPreferences.getInstance, scope: 'account-a.en');
    final b = SafetyCache(SharedPreferences.getInstance, scope: 'account-b.en');
    await a.write({'region': 'private account cache', 'helplines': <Object?>[]});
    expect(await b.read(), isNull);
  });

  group('BlocksRemote', () {
    test('GET /blocks maps each item; avatar_url null and empty are absent', () async {
      final server = _Server(200, {
        'items': [
          _rohanJson,
          {..._rohanJson, 'user_id': 'USR-2042', 'display_name': 'Vikram', 'avatar_url': 'https://cdn.test/v.jpg'},
          {..._rohanJson, 'user_id': 'USR-2043', 'display_name': 'Kabir_07', 'avatar_url': ''},
        ],
      });
      final page = await BlocksRemote(_dio(server)).list();
      final items = page.items;
      expect(server.last!.path, '/blocks');
      expect(server.last!.method, 'GET');
      expect(server.last!.queryParameters, isEmpty);
      expect(page.nextCursor, isNull);
      expect(items.map((u) => u.displayName), ['Rohan_K', 'Vikram', 'Kabir_07']);
      expect(items[0].avatarUrl, isNull);
      expect(items[1].avatarUrl, 'https://cdn.test/v.jpg');
      expect(items[2].avatarUrl, isNull);
      expect(items[0].blockedAt, DateTime.utc(2026, 10, 2, 9, 30));
    });

    test('an empty list is a list', () async {
      expect((await BlocksRemote(_dio(_Server(200, {'items': <Object>[]}))).list()).items, isEmpty);
    });

    test('a cursor pages on; an empty next_cursor is the last page', () async {
      final server = _Server(200, {
        'items': [_rohanJson],
        'next_cursor': 'b2',
      });
      expect((await BlocksRemote(_dio(server)).list()).nextCursor, 'b2');
      final last = _Server(200, {'items': <Object>[], 'next_cursor': ''});
      expect((await BlocksRemote(_dio(last)).list(cursor: 'b2')).nextCursor, isNull);
      expect(last.last!.queryParameters, {'cursor': 'b2'});
    });

    for (final (what, broken) in [
      ('display_name missing', {..._rohanJson}..remove('display_name')),
      ('display_name blank', {..._rohanJson, 'display_name': '  '}),
      ('user_id missing', {..._rohanJson}..remove('user_id')),
      ('user_id empty', {..._rohanJson, 'user_id': ''}),
      ('blocked_at missing', {..._rohanJson}..remove('blocked_at')),
      ('blocked_at not a date', {..._rohanJson, 'blocked_at': 'yesterday'}),
    ]) {
      test('$what -> ContractFailure', () async {
        await expectLater(
          BlocksRemote(
            _dio(
              _Server(200, {
                'items': [broken],
              }),
            ),
          ).list(),
          throwsA(isA<ContractFailure>()),
        );
      });
    }

    test('items missing or not a list -> ContractFailure', () async {
      await expectLater(
        BlocksRemote(_dio(_Server(200, {'blocks': <Object>[]}))).list(),
        throwsA(isA<ContractFailure>()),
      );
      await expectLater(BlocksRemote(_dio(_Server(200, {'items': 'none'}))).list(), throwsA(isA<ContractFailure>()));
    });

    test('POST /blocks sends only the user id; errors become AppFailure', () async {
      final ok = _Server(200, {'user_id': 'USR-1', 'blocked_at': '2026-11-30T10:00:00Z'});
      await BlocksRemote(_dio(ok)).block('USR-1');
      expect(ok.last!.method, 'POST');
      expect(ok.last!.path, '/blocks');
      expect(ok.last!.data, {'user_id': 'USR-1'});
      await expectLater(
        BlocksRemote(
          _dio(
            _Server(404, {
              'error': {'code': 'BLOCK_TARGET_NOT_FOUND'},
            }),
          ),
        ).block('USR-1'),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'BLOCK_TARGET_NOT_FOUND')),
      );
    });

    test('DELETE /blocks/{id} with the id encoded; errors become AppFailure', () async {
      final ok = _Server(204);
      await BlocksRemote(_dio(ok)).unblock('USR/1');
      expect(ok.last!.method, 'DELETE');
      expect(ok.last!.path, '/blocks/USR%2F1');
      await expectLater(
        BlocksRemote(
          _dio(
            _Server(500, {
              'error': {'code': 'SERVER_ERROR'},
            }),
          ),
        ).unblock('USR-1'),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'SERVER_ERROR')),
      );
    });
  });

  group('BlockedController', () {
    test('the next page loads near the end; a failed page keeps the list', () async {
      final repo = _FakeBlocks([_user('USR-1', 'Rohan_K')])
        ..firstCursor = 'b2'
        ..pages['b2'] = BlockedPage(items: [_user('USR-2', 'Vikram'), _user('USR-1', 'Rohan_K')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      repo.listFailure = const NetworkFailure();
      await c.read(blockedControllerProvider.notifier).loadMore();
      var s = c.read(blockedControllerProvider) as BlockedLoaded;
      expect((s.items.length, s.loadingMore, s.nextCursor), (1, false, 'b2'));
      repo.listFailure = null;
      await c.read(blockedControllerProvider.notifier).loadMore();
      s = c.read(blockedControllerProvider) as BlockedLoaded;
      expect(s.items.map((u) => u.userId), ['USR-1', 'USR-2'], reason: 'appended, no duplicate');
      expect(s.nextCursor, isNull);
      await c.read(blockedControllerProvider.notifier).loadMore();
      expect(repo.cursors, [null, 'b2', 'b2'], reason: 'nothing after the last page');
    });

    test('loading -> loaded; empty list is loaded with no items', () async {
      final repo = _FakeBlocks([_user('A', 'Asha')]);
      final c = _container(repo);
      expect(c.read(blockedControllerProvider), isA<BlockedLoading>());
      await pumpEventQueue();
      expect((c.read(blockedControllerProvider) as BlockedLoaded).items.single.userId, 'A');

      repo.items = [];
      await c.read(blockedControllerProvider.notifier).load();
      expect((c.read(blockedControllerProvider) as BlockedLoaded).items, isEmpty);
    });

    test('a network failure is the offline error, any other failure the plain error; retry recovers', () async {
      final repo = _FakeBlocks([_user('A', 'Asha')])..listFailure = const NetworkFailure();
      final c = _container(repo);
      await pumpEventQueue();
      expect((c.read(blockedControllerProvider) as BlockedFailed).offline, isTrue);

      repo.listFailure = const ContractFailure('x');
      await c.read(blockedControllerProvider.notifier).load();
      expect((c.read(blockedControllerProvider) as BlockedFailed).offline, isFalse);

      repo.listFailure = null;
      await c.read(blockedControllerProvider.notifier).load();
      expect(c.read(blockedControllerProvider), isA<BlockedLoaded>());
    });

    test('unblock marks the row busy, then removes it on success', () async {
      final a = _user('A', 'Asha');
      final b = _user('B', 'Bela');
      final repo = _FakeBlocks([a, b])..unblockGate = Completer<void>();
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(blockedControllerProvider.notifier);

      final pending = ctrl.unblock(a);
      expect((c.read(blockedControllerProvider) as BlockedLoaded).busy, {'A'});
      // A second tap while the first is on its way does nothing.
      expect(await ctrl.unblock(a), UnblockOutcome.ignored);
      expect(repo.unblocked, ['A']);

      repo.unblockGate!.complete();
      expect(await pending, UnblockOutcome.done);
      final s = c.read(blockedControllerProvider) as BlockedLoaded;
      expect(s.items.map((u) => u.userId), ['B']);
      expect(s.busy, isEmpty);
    });

    test('a failed unblock keeps the row; offline and server failures are told apart', () async {
      final a = _user('A', 'Asha');
      final repo = _FakeBlocks([a])..unblockFailure = const NetworkFailure();
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(blockedControllerProvider.notifier);

      expect(await ctrl.unblock(a), UnblockOutcome.offline);
      expect((c.read(blockedControllerProvider) as BlockedLoaded).items.single.userId, 'A');

      repo.unblockFailure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      expect(await ctrl.unblock(a), UnblockOutcome.failed);
      final s = c.read(blockedControllerProvider) as BlockedLoaded;
      expect(s.items.single.userId, 'A');
      expect(s.busy, isEmpty);
    });

    test('404 BLOCK_NOT_FOUND counts as done: the block is already gone', () async {
      final a = _user('A', 'Asha');
      final repo = _FakeBlocks([a])..unblockFailure = const ApiFailure(status: 404, code: 'BLOCK_NOT_FOUND');
      final c = _container(repo);
      await pumpEventQueue();
      expect(await c.read(blockedControllerProvider.notifier).unblock(a), UnblockOutcome.done);
      expect((c.read(blockedControllerProvider) as BlockedLoaded).items, isEmpty);
    });

    test('unblock before the list loaded is ignored', () async {
      final repo = _FakeBlocks([_user('A', 'Asha')]);
      final c = _container(repo);
      expect(await c.read(blockedControllerProvider.notifier).unblock(_user('A', 'Asha')), UnblockOutcome.ignored);
      expect(repo.unblocked, isEmpty);
    });
  });

  group('41 BlockedScreen', () {
    late StreamController<bool> online;

    Future<GoRouter> pumpScreen(WidgetTester t, _FakeBlocks repo) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      online = StreamController<bool>();
      addTearDown(online.close);
      final router = GoRouter(
        initialLocation: '/screen/40',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '41' => const BlockedScreen(),
              final id => Text('screen $id'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            blocksRepositoryProvider.overrideWithValue(repo),
            onlineProvider.overrideWith((ref) => online.stream),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      online.add(true);
      unawaited(router.push('/screen/41'));
      await t.pumpAndSettle();
      return router;
    }

    testWidgets('confirm, unblock, toast; cancel does nothing; back returns', (t) async {
      final repo = _FakeBlocks([_user('USR-2041', 'Rohan_K'), _user('USR-2042', 'Vikram')]);
      await pumpScreen(t, repo);
      expect(find.text('Rohan_K'), findsOneWidget);

      await t.tap(find.bySemanticsLabel('Unblock Rohan_K'));
      await t.pumpAndSettle();
      expect(find.text('Unblock Rohan_K?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(repo.unblocked, isEmpty);
      expect(find.text('Unblock Rohan_K?'), findsNothing);

      await t.tap(find.bySemanticsLabel('Unblock Rohan_K'));
      await t.pumpAndSettle();
      await t.tap(_confirmButton);
      await t.pumpAndSettle();
      expect(repo.unblocked, ['USR-2041']);
      expect(find.text('Rohan_K'), findsNothing);
      expect(find.text('Rohan_K unblocked'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('Rohan_K unblocked'), findsNothing);

      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('screen 40'), findsOneWidget);
    });

    testWidgets('offline: no request, the offline toast; the offline error reloads when back online', (t) async {
      final repo = _FakeBlocks([_user('USR-2041', 'Rohan_K')]);
      await pumpScreen(t, repo);
      online.add(false);
      await t.pump();
      await t.tap(find.bySemanticsLabel('Unblock Rohan_K'));
      await t.pumpAndSettle();
      await t.tap(_confirmButton);
      await t.pumpAndSettle();
      expect(repo.unblocked, isEmpty);
      expect(find.text("You're offline. Connect to unblock Rohan_K."), findsOneWidget);
      await t.pump(const Duration(seconds: 3));

      repo.listFailure = const NetworkFailure();
      await t.tap(find.bySemanticsLabel('Unblock Rohan_K')); // still listed
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(t.element(find.byType(BlockedScreen)));
      await container.read(blockedControllerProvider.notifier).load();
      await t.pumpAndSettle();
      expect(find.text(lookupAppLocalizations(const Locale('en')).failureOfflineBody), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      repo.listFailure = null;
      final before = repo.lists;
      online.add(true);
      await t.pumpAndSettle();
      expect(repo.lists, before + 1);
      expect(find.text('Rohan_K'), findsOneWidget);
    });

    testWidgets('error state: Try again loads again; empty list shows the empty state', (t) async {
      final repo = _FakeBlocks([])..listFailure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      await pumpScreen(t, repo);
      expect(find.text("We couldn't load this list."), findsOneWidget);
      repo.listFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text("You haven't blocked anyone."), findsOneWidget);
    });

    testWidgets('a failed unblock keeps the row and says so', (t) async {
      final repo = _FakeBlocks([_user('USR-2041', 'Rohan_K')])
        ..unblockFailure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      await pumpScreen(t, repo);
      await t.tap(find.bySemanticsLabel('Unblock Rohan_K'));
      await t.pumpAndSettle();
      await t.tap(_confirmButton);
      await t.pumpAndSettle();
      expect(find.text('Rohan_K'), findsOneWidget);
      expect(find.text("Couldn't unblock Rohan_K. Try again."), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
    });
  });
  group('SafetyRemote', () {
    test('GET /safety maps region, helplines in order and the note', () async {
      final server = _Server(200, _indiaJson);
      final r = await SafetyRemote(_dio(server)).resources();
      expect(server.last!.path, '/safety');
      expect(server.last!.method, 'GET');
      expect(r.region, 'India');
      expect(r.helplines.map((h) => (h.kind, h.label, h.number)), [
        (HelplineKind.emergency, 'Emergency', '112'),
        (HelplineKind.helpline, 'Cyber crime helpline', '1930'),
      ]);
      expect(r.note, 'Numbers to be confirmed by Legal before launch.');
      expect(r.emergency!.telUri, 'tel:112');
    });

    test('the tel: link drops spaces and dashes; no note and no emergency are null', () {
      final r = SafetyResources.fromJson({
        'region': 'X',
        'helplines': [
          {'kind': 'HELPLINE', 'label': 'Line', 'number': '+91 22-1234 5678'},
        ],
      });
      expect(r.helplines.single.telUri, 'tel:+912212345678');
      expect(r.note, isNull);
      expect(r.emergency, isNull);
      expect(SafetyResources.fromJson({'region': 'X', 'helplines': <Object>[], 'note': ' '}).note, isNull);
    });

    const line = {'kind': 'EMERGENCY', 'label': 'Emergency', 'number': '112'};
    for (final (what, broken) in <(String, Object?)>[
      ('region missing', {..._indiaJson}..remove('region')),
      ('region blank', {..._indiaJson, 'region': ' '}),
      ('helplines missing', {..._indiaJson}..remove('helplines')),
      ('helplines not a list', {..._indiaJson, 'helplines': 'none'}),
      ('not an object', ['India']),
    ]) {
      test('$what -> ContractFailure', () async {
        await expectLater(SafetyRemote(_dio(_Server(200, broken))).resources(), throwsA(isA<ContractFailure>()));
      });
    }

    // A row this build cannot read is left out: one bad row must never hide 112.
    for (final (what, bad) in <(String, Map<String, Object?>)>[
      ('kind unknown', {...line, 'kind': 'POLICE'}),
      ('kind missing', {...line}..remove('kind')),
      ('label blank', {...line, 'label': ''}),
      ('number missing', {...line}..remove('number')),
      ('number not a phone number', {...line, 'number': 'call us'}),
      ('number a link', {...line, 'number': 'https://x.test'}),
    ]) {
      test('$what: that row is skipped, the emergency number stays', () async {
        final r = await SafetyRemote(
          _dio(
            _Server(200, {
              'region': 'India',
              'helplines': [bad, line],
            }),
          ),
        ).resources();
        expect(r.helplines.single.number, '112');
        expect(r.emergency!.telUri, 'tel:112');
      });
    }

    test('the last good answer is kept and read back', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = SafetyCache(SharedPreferences.getInstance);
      final online = SafetyRemote(_dio(_Server(200, _indiaJson)), cache);
      expect(await online.saved(), isNull);
      await online.resources();
      final offline = SafetyRemote(
        _dio(
          _Server(500, {
            'error': {'code': 'SERVER_ERROR'},
          }),
        ),
        cache,
      );
      expect((await offline.saved())!.emergency!.number, '112');
    });

    test('a server error is an ApiFailure', () async {
      await expectLater(
        SafetyRemote(
          _dio(
            _Server(500, {
              'error': {'code': 'SERVER_ERROR'},
            }),
          ),
        ).resources(),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'SERVER_ERROR')),
      );
    });
  });

  group('SafetyController', () {
    test('offline with a saved answer shows it, emergency number included', () async {
      final repo = _FakeSafety()
        ..failure = const NetworkFailure()
        ..savedBody = _indiaJson;
      final c = ProviderContainer(overrides: [safetyRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(safetyControllerProvider, (_, _) {});
      await pumpEventQueue();
      final s = c.read(safetyControllerProvider) as SafetyLoaded;
      expect(s.saved, isTrue);
      expect(s.resources.emergency!.number, '112');
    });

    test('loading -> loaded; offline and other failures told apart; retry recovers', () async {
      final repo = _FakeSafety();
      final c = ProviderContainer(overrides: [safetyRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(safetyControllerProvider, (_, _) {});
      expect(c.read(safetyControllerProvider), isA<SafetyLoading>());
      await pumpEventQueue();
      expect((c.read(safetyControllerProvider) as SafetyLoaded).resources.region, 'India');

      repo.failure = const NetworkFailure();
      await c.read(safetyControllerProvider.notifier).load();
      expect((c.read(safetyControllerProvider) as SafetyLoaded).failure, same(repo.failure));
      expect((c.read(safetyControllerProvider) as SafetyLoaded).resources.region, 'India');
      repo.failure = const ContractFailure('x');
      await c.read(safetyControllerProvider.notifier).load();
      expect((c.read(safetyControllerProvider) as SafetyLoaded).failure, same(repo.failure));
      repo.failure = null;
      await c.read(safetyControllerProvider.notifier).load();
      expect(c.read(safetyControllerProvider), isA<SafetyLoaded>());
    });
  });

  group('59 SafetyScreen', () {
    late StreamController<bool> online;
    late List<String> opened;
    late GoRouter router;

    Future<void> pumpScreen(WidgetTester t, _FakeSafety repo, {Map<String, String> links = const {}}) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      online = StreamController<bool>();
      addTearDown(online.close);
      opened = [];
      router = GoRouter(
        initialLocation: '/screen/40',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '59' => const SafetyScreen(),
              final id => Text('screen $id ${state.uri.queryParameters}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            safetyRepositoryProvider.overrideWithValue(repo),
            onlineProvider.overrideWith((ref) => online.stream),
            remoteConfigProvider.overrideWith(
              (ref) async => RemoteConfig(
                minSupportedVersion: '1.0.0',
                maintenance: const Maintenance(active: false),
                features: const {},
                otpLength: 6,
                links: links,
              ),
            ),
            safetyLinkLauncherProvider.overrideWithValue((link) async => opened.add(link)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      online.add(true);
      unawaited(router.push('/screen/59'));
      await t.pumpAndSettle();
    }

    Future<void> scrollTo(WidgetTester t, Finder f) async {
      await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
    }

    testWidgets('helplines from the API dial through tel:; the 18+ line carries the note', (t) async {
      await pumpScreen(t, _FakeSafety());
      final cyber = find.bySemanticsLabel('Call Cyber crime helpline, 1930');
      await scrollTo(t, cyber);
      expect(find.text('Emergency help (India)'), findsOneWidget);
      expect(
        find.text('Dilki is for adults 18+ only. Numbers to be confirmed by Legal before launch.'),
        findsOneWidget,
      );
      await t.tap(cyber);
      await t.tap(find.bySemanticsLabel('Call Emergency, 112'));
      expect(opened, ['tel:1930', 'tel:112']);
    });

    testWidgets('emergency dialog: Call dials, Report to Dilki opens support, Cancel does nothing', (t) async {
      await pumpScreen(t, _FakeSafety(), links: {'support': 'https://help.test/safety'});
      await t.tap(find.text('Report an emergency'));
      await t.pumpAndSettle();
      expect(find.text('Are you in danger right now?'), findsOneWidget);
      await t.tap(find.text('Call 112'));
      await t.pumpAndSettle();
      expect(opened, ['tel:112']);

      await t.tap(find.text('Report an emergency'));
      await t.pumpAndSettle();
      await t.tap(find.text('Report to Dilki'));
      await t.pumpAndSettle();
      expect(opened, ['tel:112', 'https://help.test/safety']);

      await t.tap(find.text('Report an emergency'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(opened, hasLength(2));
      expect(find.text('Are you in danger right now?'), findsNothing);
    });

    testWidgets('no emergency number and no support link: only Cancel, the generic body', (t) async {
      await pumpScreen(
        t,
        _FakeSafety({
          'region': 'India',
          'helplines': [
            {'kind': 'HELPLINE', 'label': 'Cyber crime helpline', 'number': '1930'},
          ],
        }),
      );
      await t.tap(find.text('Report an emergency'));
      await t.pumpAndSettle();
      expect(find.textContaining('Call your local emergency number first.'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^Call \d')), findsNothing);
      expect(find.text('Report to Dilki'), findsNothing);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(opened, isEmpty);
    });

    testWidgets('offline helplines: the offline line, then reload when back online; Try again after an error', (
      t,
    ) async {
      final repo = _FakeSafety()..failure = const NetworkFailure();
      await pumpScreen(t, repo);
      final offlineLine = find.text(lookupAppLocalizations(const Locale('en')).failureConnectionBody);
      await scrollTo(t, offlineLine);
      expect(find.text('Safety tips'), findsOneWidget); // the static guidance stays
      online.add(false);
      await t.pump();
      repo.failure = null;
      final before = repo.calls;
      online.add(true);
      await t.pumpAndSettle();
      expect(repo.calls, before + 1);
      expect(find.text('Emergency help (India)'), findsOneWidget);

      repo.failure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      final container = ProviderScope.containerOf(t.element(find.byType(SafetyScreen)));
      await container.read(safetyControllerProvider.notifier).load();
      await t.pumpAndSettle();
      expect(find.text("We couldn't load the helplines."), findsOneWidget);
      repo.failure = null;
      await scrollTo(t, find.text('Retry'));
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(find.text('Emergency help (India)'), findsOneWidget);
    });

    for (final (label, target) in [
      ('Blocked users', 'screen 41 {}'),
      ('Community Guidelines', 'screen 68 {type: community_guidelines}'),
      ('How to report someone', 'screen 39 {}'),
    ]) {
      testWidgets('$label opens $target', (t) async {
        await pumpScreen(t, _FakeSafety());
        await scrollTo(t, find.text(label));
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(find.text(target), findsOneWidget);
      });
    }

    testWidgets('back returns to where 59 was opened from', (t) async {
      await pumpScreen(t, _FakeSafety());
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('screen 40 {}'), findsOneWidget);
    });
  });
}
