import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_screen.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/l10n/app_localizations_en.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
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

const _names = ['Priya', 'Ananya', 'Kavya', 'Meera', 'Sneha', 'Divya', 'Riya', 'Pooja', 'Isha', 'Neha'];
const _diamonds = [2340, 1980, 1725, 1410, 1205, 980, 860, 720, 610, 500];

Map<String, Object?> _json({int count = 10, Map<String, Object?>? me}) => {
  'period': 'TODAY',
  'entries': [
    for (var i = 0; i < count; i++)
      {'rank': i + 1, 'host_id': 'HST-$i', 'name': _names[i], 'photo_url': null, 'diamonds': _diamonds[i]},
  ],
  'me': me ?? {'rank': 14, 'diamonds': 380, 'to_next': 120},
};

Leaderboard _board({int count = 10, Map<String, Object?>? me}) =>
    Leaderboard.fromJson(Json(_json(count: count, me: me)));

final en = AppLocalizationsEn();

Future<void> _pumpView(WidgetTester t, LeaderboardState state, {VoidCallback? onRetry}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
        child: LeaderboardView(state: state, image: (_) => null, onRetry: onRetry ?? () {}, onRefresh: () async {}),
      ),
    ),
  );
  await t.pump();
}

class _Repo implements LeaderboardRepository {
  _Repo(this.answers);

  final List<Object> answers;
  int calls = 0;

  @override
  Future<Leaderboard> today() async {
    final a = answers[calls < answers.length ? calls : answers.length - 1];
    calls++;
    if (a is AppFailure) throw a;
    return a as Leaderboard;
  }
}

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Aditi',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: 0,
    isApprovedHost: true,
    unreadChats: 0,
  );
}

void main() {
  group('LeaderboardRemote', () {
    test('parses GET /host/leaderboard', () async {
      final server = _Server(200, _json());
      final b = await LeaderboardRemote(_dio(server)).today();
      expect(server.last!.path, '/host/leaderboard');
      expect(server.last!.method, 'GET');
      expect(b.entries.map((e) => e.rank), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      expect(b.entries.first.name, 'Priya');
      expect(b.entries.first.diamonds, 2340);
      expect(b.entries.first.hostId, 'HST-0');
      expect(b.podium.map((e) => e.rank), [1, 2, 3]);
      expect(b.rest.map((e) => e.rank), [4, 5, 6, 7, 8, 9, 10]);
      expect([b.me.rank, b.me.diamonds, b.me.toNext], [14, 380, 120]);
    });

    test('an empty board with no rank parses', () async {
      final b = await LeaderboardRemote(
        _dio(_Server(200, _json(count: 0, me: {'rank': null, 'diamonds': 0, 'to_next': null}))),
      ).today();
      expect(b.entries, isEmpty);
      expect(b.me.rank, isNull);
    });

    Future<void> expectContract(Map<String, Object?> body) =>
        expectLater(LeaderboardRemote(_dio(_Server(200, body))).today(), throwsA(isA<ContractFailure>()));

    test('a missing rank is a ContractFailure', () async {
      final body = _json();
      ((body['entries']! as List)[0] as Map).remove('rank');
      await expectContract(body);
    });

    test('negative diamonds are a ContractFailure', () async {
      final body = _json();
      ((body['entries']! as List)[1] as Map)['diamonds'] = -5;
      await expectContract(body);
      await expectContract(_json(me: {'rank': 14, 'diamonds': -1, 'to_next': 120}));
    });

    test('entries out of order and a missing me are ContractFailures', () async {
      final body = _json();
      ((body['entries']! as List)[0] as Map)['rank'] = 2;
      await expectContract(body);
      await expectContract(_json()..remove('me'));
    });

    test('a 500 is an ApiFailure', () async {
      await expectLater(
        LeaderboardRemote(_dio(_Server(500, {'code': 'SERVER_ERROR', 'message': 'x'}))).today(),
        throwsA(isA<ApiFailure>()),
      );
    });
  });

  group('LeaderboardView', () {
    testWidgets('the podium: 1st in the center and tallest, 2nd left, 3rd right and shortest', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board()));
      final bars = {
        for (final r in [1, 2, 3]) r: t.getRect(find.byKey(Podium.barKey(r))),
      };
      expect(bars[2]!.center.dx, lessThan(bars[1]!.center.dx));
      expect(bars[1]!.center.dx, lessThan(bars[3]!.center.dx));
      expect(bars[1]!.center.dx, closeTo(195, 1));
      expect(bars[1]!.height, greaterThan(bars[2]!.height));
      expect(bars[2]!.height, greaterThan(bars[3]!.height));
      // All three stand on one baseline.
      expect(bars[1]!.bottom, bars[2]!.bottom);
      expect(bars[1]!.bottom, bars[3]!.bottom);
      expect(find.bySemanticsLabel('1st place, Priya, 2,340 diamonds'), findsOneWidget);
      expect(find.bySemanticsLabel('2nd place, Ananya, 1,980 diamonds'), findsOneWidget);
      expect(find.bySemanticsLabel('3rd place, Kavya, 1,725 diamonds'), findsOneWidget);
    });

    testWidgets('the crown is drawn above 1st only', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board()));
      expect(find.byKey(Podium.crownKey), findsOneWidget);
      final crown = t.getRect(find.byKey(Podium.crownKey));
      final first = t.getRect(find.byKey(Podium.barKey(1)));
      expect(crown.center.dx, closeTo(first.center.dx, 1));
      expect(crown.bottom, lessThan(first.top));
    });

    testWidgets('the bars grow up from the baseline unless motion is reduced', (t) async {
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: Podium(entries: _board().podium, image: (_) => null),
          ),
        ),
      );
      expect(t.getSize(find.byKey(Podium.barKey(1))).height, 0);
      await t.pump(const Duration(milliseconds: 300));
      final mid = t.getSize(find.byKey(Podium.barKey(1))).height;
      expect(mid, greaterThan(0));
      expect(mid, lessThan(Podium.barHeights[0]));
      await t.pumpAndSettle();
      expect(t.getSize(find.byKey(Podium.barKey(1))).height, Podium.barHeights[0]);
    });

    testWidgets('the list shows ranks 4 to 10', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board()));
      for (var r = 4; r <= 10; r++) {
        await t.scrollUntilVisible(find.text(_names[r - 1]), 100, scrollable: find.byType(Scrollable).first);
        expect(
          find.bySemanticsLabel(en.leaderboardRowSemantics(r, _names[r - 1], _fmt(_diamonds[r - 1]))),
          findsOneWidget,
        );
      }
      for (var r = 1; r <= 3; r++) {
        expect(find.bySemanticsLabel(RegExp('^Rank $r,')), findsNothing);
      }
    });

    testWidgets('the You row outside the top 10 nudges toward #10', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board()));
      expect(find.byType(YouRow), findsOneWidget);
      expect(find.text('#14'), findsOneWidget);
      expect(find.text('380'), findsOneWidget);
      expect(find.text('Earn 120 more to reach #10'), findsOneWidget);
      expect(find.bySemanticsLabel('You, rank 14, 380 diamonds today, Earn 120 more to reach #10'), findsOneWidget);
    });

    testWidgets('the You row inside the top 10 has no nudge', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board(me: {'rank': 2, 'diamonds': 1980, 'to_next': 360})));
      expect(find.text('#2'), findsOneWidget);
      expect(find.textContaining('more to reach'), findsNothing);
    });

    testWidgets('empty: nobody has earned today', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board(count: 0, me: {'rank': null, 'diamonds': 0, 'to_next': null})));
      expect(find.text(en.leaderboardEmptyTitle), findsOneWidget);
      expect(find.byType(Podium), findsNothing);
      expect(find.text(en.leaderboardUnranked), findsOneWidget);
    });

    testWidgets('error: Try again calls retry', (t) async {
      var retried = 0;
      await _pumpView(
        t,
        const LeaderboardFailed(ApiFailure(status: 500, code: 'SERVER_ERROR')),
        onRetry: () => retried++,
      );
      expect(find.text(en.leaderboardErrorTitle), findsOneWidget);
      await t.tap(find.text(en.leaderboardRetry));
      expect(retried, 1);
    });

    testWidgets('loading shows the skeleton', (t) async {
      await _pumpView(t, const LeaderboardLoading());
      expect(find.bySemanticsLabel(en.leaderboardLoading), findsOneWidget);
      expect(find.byType(Podium), findsNothing);
    });
  });

  testWidgets('screen: a failed load, then Try again loads the board', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = _Repo([const NetworkFailure(), _board()]);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          leaderboardRepositoryProvider.overrideWithValue(repo),
          shellRepositoryProvider.overrideWithValue(_ShellRepo()),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
            child: LeaderboardScreen(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(en.leaderboardErrorTitle), findsOneWidget);
    await t.tap(find.text(en.leaderboardRetry));
    await t.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.byType(Podium), findsOneWidget);
    expect(find.text(en.navLeaderboard), findsWidgets);
  });
}

String _fmt(int n) => n >= 1000 ? '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}' : '$n';
