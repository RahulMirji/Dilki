import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/safety/blocked/blocked_controller.dart';
import 'package:frndu_mobile/features/safety/blocked/blocked_screen.dart';
import 'package:frndu_mobile/features/safety/data/blocks_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:go_router/go_router.dart';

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
  var lists = 0;

  @override
  Future<List<BlockedUser>> list() async {
    lists++;
    if (listFailure != null) throw listFailure!;
    return items;
  }

  @override
  Future<void> unblock(String userId) async {
    unblocked.add(userId);
    await unblockGate?.future;
    if (unblockFailure != null) throw unblockFailure!;
  }
}

ProviderContainer _container(_FakeBlocks repo) {
  final c = ProviderContainer(overrides: [blocksRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(blockedControllerProvider, (_, _) {});
  return c;
}

/// The dialog's primary button (the row pills are not FrnduButtons).
final _confirmButton = find.byWidgetPredicate((w) => w is FrnduButton && w.label == 'Unblock');

void main() {
  group('BlocksRemote', () {
    test('GET /blocks maps each item; avatar_url null and empty are absent', () async {
      final server = _Server(200, {
        'items': [
          _rohanJson,
          {..._rohanJson, 'user_id': 'USR-2042', 'display_name': 'Vikram', 'avatar_url': 'https://cdn.test/v.jpg'},
          {..._rohanJson, 'user_id': 'USR-2043', 'display_name': 'Kabir_07', 'avatar_url': ''},
        ],
      });
      final items = await BlocksRemote(_dio(server)).list();
      expect(server.last!.path, '/blocks');
      expect(server.last!.method, 'GET');
      expect(items.map((u) => u.displayName), ['Rohan_K', 'Vikram', 'Kabir_07']);
      expect(items[0].avatarUrl, isNull);
      expect(items[1].avatarUrl, 'https://cdn.test/v.jpg');
      expect(items[2].avatarUrl, isNull);
      expect(items[0].blockedAt, DateTime.utc(2026, 10, 2, 9, 30));
    });

    test('an empty list is a list', () async {
      expect(await BlocksRemote(_dio(_Server(200, {'items': <Object>[]}))).list(), isEmpty);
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
      expect(find.text("You're offline."), findsOneWidget);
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
}
