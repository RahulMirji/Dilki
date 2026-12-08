import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_reference_style.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_screen.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/l10n/app_localizations_en.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart' show pumpFrame, settleAssets;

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
const _earningsPaise = [2340, 1980, 1725, 1410, 1205, 980, 860, 720, 610, 500];

Map<String, Object?> _json({int count = 10, Map<String, Object?>? me}) => {
  'period': 'DAILY',
  'currency': 'INR',
  'reporting_timezone': 'Asia/Kolkata',
  'from': '2026-12-05T18:30:00Z',
  'to': '2026-12-06T18:30:00Z',
  'as_of': '2026-12-06T12:00:00Z',
  'entries': [
    for (var i = 0; i < count; i++)
      {'rank': i + 1, 'host_id': 'HST-$i', 'name': _names[i], 'photo_url': null, 'earnings_paise': _earningsPaise[i]},
  ],
  'me': {
    'host_id': 'me',
    'visible': true,
    ...(me ?? {'rank': 14, 'earnings_paise': 380, 'to_next_paise': 120}),
  },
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
  Future<void> setVisibility(bool visible) async {}

  @override
  Future<Leaderboard> load(LeaderboardPeriod period) async {
    final a = answers[calls < answers.length ? calls : answers.length - 1];
    calls++;
    if (a is AppFailure) throw a;
    return a as Leaderboard;
  }
}

class _PendingRepo implements LeaderboardRepository {
  final requests = <(LeaderboardPeriod, Completer<Leaderboard>)>[];
  final visibility = Completer<void>();
  @override
  Future<Leaderboard> load(LeaderboardPeriod period) {
    final c = Completer<Leaderboard>();
    requests.add((period, c));
    return c.future;
  }

  @override
  Future<void> setVisibility(bool visible) => visibility.future;
}

Leaderboard _periodBoard(LeaderboardPeriod period) {
  final data = _json()..['period'] = period.value;
  return Leaderboard.fromJson(Json(data));
}

Future<void> _tick() async {
  await Future<void>.delayed(Duration.zero);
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
      final b = await LeaderboardRemote(_dio(server)).load(LeaderboardPeriod.daily);
      expect(server.last!.path, '/host/leaderboard');
      expect(server.last!.method, 'GET');
      expect(b.entries.map((e) => e.rank), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      expect(b.entries.first.name, 'Priya');
      expect(b.entries.first.earningsPaise, 2340);
      expect(b.entries.first.hostId, 'HST-0');
      expect(b.podium.map((e) => e.rank), [1, 2, 3]);
      expect(b.rest.map((e) => e.rank), [4, 5, 6, 7, 8, 9, 10]);
      expect([b.me.rank, b.me.earningsPaise, b.me.toNext], [14, 380, 120]);
    });

    test('an empty board with no rank parses', () async {
      final b = await LeaderboardRemote(
        _dio(_Server(200, _json(count: 0, me: {'rank': null, 'earnings_paise': 0, 'to_next_paise': null}))),
      ).load(LeaderboardPeriod.daily);
      expect(b.entries, isEmpty);
      expect(b.me.rank, isNull);
    });

    Future<void> expectContract(Map<String, Object?> body) => expectLater(
      LeaderboardRemote(_dio(_Server(200, body))).load(LeaderboardPeriod.daily),
      throwsA(isA<ContractFailure>()),
    );

    test('a missing rank is a ContractFailure', () async {
      final body = _json();
      ((body['entries']! as List)[0] as Map).remove('rank');
      await expectContract(body);
    });

    test('negative diamonds are a ContractFailure', () async {
      final body = _json();
      ((body['entries']! as List)[1] as Map)['earnings_paise'] = -5;
      await expectContract(body);
      await expectContract(_json(me: {'rank': 14, 'earnings_paise': -1, 'to_next_paise': 120}));
    });

    test('entries out of order and a missing me are ContractFailures', () async {
      final body = _json();
      ((body['entries']! as List)[0] as Map)['rank'] = 2;
      await expectContract(body);
      await expectContract(_json()..remove('me'));
    });

    test('a 500 is an ApiFailure', () async {
      await expectLater(
        LeaderboardRemote(_dio(_Server(500, {'code': 'SERVER_ERROR', 'message': 'x'}))).load(LeaderboardPeriod.daily),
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
      expect(find.bySemanticsLabel('1st place, Priya, ₹23.40 earned'), findsOneWidget);
      expect(find.bySemanticsLabel('2nd place, Ananya, ₹19.80 earned'), findsOneWidget);
      expect(find.bySemanticsLabel('3rd place, Kavya, ₹17.25 earned'), findsOneWidget);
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
          find.bySemanticsLabel(en.leaderboardRowEarnings(r, _names[r - 1], _fmt(_earningsPaise[r - 1]))),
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
      expect(find.text('₹3.80'), findsOneWidget);
      expect(find.text('₹1.20 to move ahead'), findsOneWidget);
      expect(find.bySemanticsLabel('You, rank 14, ₹3.80 earned, ₹1.20 to move ahead'), findsOneWidget);
    });

    testWidgets('the You row inside the top 10 has no nudge', (t) async {
      await _pumpView(t, LeaderboardLoaded(_board(me: {'rank': 2, 'earnings_paise': 1980, 'to_next_paise': 360})));
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('₹3.60 to move ahead'), findsOneWidget);
    });

    testWidgets('empty: nobody has earned today', (t) async {
      await _pumpView(
        t,
        LeaderboardLoaded(_board(count: 0, me: {'rank': null, 'earnings_paise': 0, 'to_next_paise': null})),
      );
      expect(find.text(en.leaderboardEmptyTitle), findsOneWidget);
      expect(find.byType(Podium), findsNothing);
      expect(find.text(en.leaderboardUnranked), findsOneWidget);
    });

    testWidgets('production-disabled leaderboard shows availability copy without a failed request or privacy action', (
      t,
    ) async {
      final data = _json(count: 0);
      data['available'] = false;
      await _pumpView(t, LeaderboardLoaded(Leaderboard.fromJson(Json.of(data))));
      expect(find.text(en.leaderboardUnavailableTitle), findsOneWidget);
      expect(find.text(en.leaderboardUnavailableBody), findsOneWidget);
      expect(find.text(en.leaderboardErrorTitle), findsNothing);
      expect(find.text(en.leaderboardRetry), findsNothing);
      expect(find.byType(YouRow), findsNothing);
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
    expect(find.bySemanticsLabel(en.navLeaderboard), findsWidgets);
  });
  test('period selection and account changes ignore stale responses', () async {
    final repo = _PendingRepo();
    final c = ProviderContainer(
      overrides: [
        leaderboardRepositoryProvider.overrideWithValue(repo),
        chatAccountProvider.overrideWithValue('account-a'),
      ],
    );
    addTearDown(c.dispose);
    c.listen(leaderboardControllerProvider, (_, _) {});
    await _tick();
    final ctrl = c.read(leaderboardControllerProvider.notifier);
    unawaited(ctrl.select(LeaderboardPeriod.weekly));
    unawaited(ctrl.select(LeaderboardPeriod.monthly));
    repo.requests[2].$2.complete(_periodBoard(LeaderboardPeriod.monthly));
    await _tick();
    repo.requests[0].$2.complete(_board());
    repo.requests[1].$2.complete(_periodBoard(LeaderboardPeriod.weekly));
    await _tick();
    expect((c.read(leaderboardControllerProvider) as LeaderboardLoaded).board.period, LeaderboardPeriod.monthly);
    unawaited(ctrl.select(LeaderboardPeriod.weekly));
    c.updateOverrides([
      leaderboardRepositoryProvider.overrideWithValue(repo),
      chatAccountProvider.overrideWithValue('account-b'),
    ]);
    c.read(leaderboardControllerProvider);
    await _tick();
    repo.requests[4].$2.complete(_board());
    await _tick();
    repo.requests[3].$2.complete(_periodBoard(LeaderboardPeriod.weekly));
    await _tick();
    expect((c.read(leaderboardControllerProvider) as LeaderboardLoaded).board.period, LeaderboardPeriod.daily);
  });
  test('confirmed hidden preference survives a failed refresh and blocks overlapping period changes', () async {
    final repo = _PendingRepo();
    final c = ProviderContainer(overrides: [leaderboardRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(c.dispose);
    c.listen(leaderboardControllerProvider, (_, _) {});
    await _tick();
    final raw = _json(me: {'host_id': 'HST-0', 'rank': 1, 'earnings_paise': 2340, 'to_next_paise': null});
    repo.requests[0].$2.complete(Leaderboard.fromJson(Json(raw)));
    await _tick();
    final ctrl = c.read(leaderboardControllerProvider.notifier), save = ctrl.setVisibility(false);
    await ctrl.select(LeaderboardPeriod.monthly);
    expect(repo.requests.length, 1);
    repo.visibility.complete();
    await _tick();
    repo.requests[1].$2.completeError(const NetworkFailure());
    await save;
    final state = c.read(leaderboardControllerProvider) as LeaderboardLoaded;
    expect(state.board.me.visible, isFalse);
    expect(state.board.me.rank, isNull);
    expect(state.board.entries.any((e) => e.hostId == 'HST-0'), isFalse);
    expect(state.failure, isA<NetworkFailure>());
  });
  testWidgets('tied ranks keep every podium host and equal bar heights', (t) async {
    final raw = _json();
    final entries = raw['entries']! as List;
    (entries[1] as Map)['earnings_paise'] = 2340;
    (entries[1] as Map)['rank'] = 1;
    await _pumpView(t, LeaderboardLoaded(Leaderboard.fromJson(Json(raw))));
    expect(find.text('Priya'), findsOneWidget);
    expect(find.text('Ananya'), findsOneWidget);
    expect(t.getSize(find.byKey(Podium.barKey(1))).height, t.getSize(find.byKey(Podium.barKey(2))).height);
    expect(t.takeException(), isNull);
  });
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('settled earnings leaderboard fits small ${locale.languageCode} screens with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpFrame(
        t,
        LeaderboardView(state: LeaderboardLoaded(_board()), image: (_) => null, onRetry: () {}, onRefresh: () async {}),
        size: const Size(320, 568),
        locale: locale,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(find.text('Neha'), 160, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('unavailable leaderboard photos show the profile fallback without an image error', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Center(child: LeaderboardRankAvatar(size: 62, image: MemoryImage(Uint8List.fromList([0, 1, 2])))),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets('Flutter preview of the settled rupee leaderboard', (t) async {
    const key = ValueKey('leaderboard-preview');
    final previous = debugDisableShadows;
    debugDisableShadows = false;
    try {
      final raw = _json()
        ..['entries'] = [
          {
            'rank': 1,
            'host_id': 'h1',
            'name': 'Priya',
            'photo_url': 'https://cdn.test/priya.jpg',
            'earnings_paise': 284500,
          },
          {
            'rank': 2,
            'host_id': 'h2',
            'name': 'Ananya',
            'photo_url': 'https://cdn.test/ananya.jpg',
            'earnings_paise': 231800,
          },
          {
            'rank': 3,
            'host_id': 'h3',
            'name': 'Kavya',
            'photo_url': 'https://cdn.test/priya_alt.jpg',
            'earnings_paise': 197250,
          },
          {
            'rank': 4,
            'host_id': 'h4',
            'name': 'Meera',
            'photo_url': 'https://cdn.test/ananya_alt.jpg',
            'earnings_paise': 185600,
          },
          {
            'rank': 5,
            'host_id': 'h5',
            'name': 'Sneha',
            'photo_url': 'https://cdn.test/priya_full.jpg',
            'earnings_paise': 142000,
          },
        ]
        ..['me'] = {'host_id': 'me', 'rank': 14, 'earnings_paise': 88400, 'to_next_paise': 12001, 'visible': true};
      await pumpFrame(
        t,
        RepaintBoundary(
          key: key,
          child: AppShellView(
            tab: ShellTab.hostLeaderboard,
            unreadChats: 0,
            onTab: (_) {},
            child: LeaderboardView(
              state: LeaderboardLoaded(Leaderboard.fromJson(Json(raw))),
              image: (url) => url == null
                  ? null
                  : MemoryImage(File('test/fixtures/home/${Uri.parse(url).pathSegments.last}').readAsBytesSync()),
              onRetry: () {},
              onRefresh: () async {},
              onVisibility: (_) {},
              onPeriod: (_) {},
            ),
          ),
        ),
      );
      await settleAssets(t);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      for (final avatar in t.widgetList<LeaderboardRankAvatar>(find.byType(LeaderboardRankAvatar))) {
        expect(avatar.image, isNotNull);
      }
      expect(find.text('P'), findsNothing);
      expect(find.text('A'), findsNothing);
      if (Platform.environment['LEADERBOARD_PREVIEW_DIR'] case final directory?) {
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
          final scale = double.tryParse(Platform.environment['LEADERBOARD_PREVIEW_SCALE'] ?? '') ?? 3;
          final image = await boundary.toImage(pixelRatio: scale),
              data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$directory/leaderboard.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
    } finally {
      debugDisableShadows = previous;
    }
  });
}

String _fmt(int n) => rupeeAmount(n, locale: 'en');
