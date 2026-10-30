import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/core/storage/account_caches.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/features/shell/shell_controller.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/features/shell/side_drawer_view.dart';
import 'package:frndu_mobile/l10n/app_localizations_en.dart';
import 'package:frndu_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
);

final _json = <String, Object?>{
  'nickname': 'Aarav',
  'public_id': '4821930',
  'avatar_url': null,
  'diamond_balance': 1250,
  'available_earnings': null,
  'is_approved_host': false,
  'unread_chats': 3,
};

class _FakeRepo implements ShellRepository {
  final results = <FutureOr<ShellSummary> Function()>[];
  var calls = 0;

  @override
  Future<ShellSummary> summary() async {
    calls++;
    return results.removeAt(0)();
  }
}

void main() {
  group('ShellSummary', () {
    test('parses the contract', () {
      final s = ShellSummary.fromJson(Json.of(_json));
      expect(s.nickname, 'Aarav');
      expect(s.unreadChats, 3);
      expect(s.availableEarnings, isNull);
    });
    for (final key in [
      'nickname',
      'public_id',
      'avatar_url',
      'diamond_balance',
      'available_earnings',
      'unread_chats',
    ]) {
      test('missing $key is a ContractFailure', () {
        final j = Map.of(_json)..remove(key);
        expect(() => ShellSummary.fromJson(Json.of(j)), throwsA(isA<ContractFailure>()));
      });
    }
  });

  group('ShellController', () {
    late _FakeRepo repo;
    late ProviderContainer c;
    setUp(() {
      repo = _FakeRepo();
      c = ProviderContainer(overrides: [shellRepositoryProvider.overrideWithValue(repo)], retry: (_, _) => null);
      addTearDown(c.dispose);
    });

    test('loading, then loaded', () async {
      repo.results.add(() => ShellSummary.fromJson(Json.of(_json)));
      expect(c.read(shellControllerProvider), isA<ShellLoading>());
      await pumpEventQueue();
      expect(c.read(shellControllerProvider), isA<ShellLoaded>());
    });

    test('failure, then retry loads', () async {
      repo.results
        ..add(() => throw const NetworkFailure())
        ..add(() => ShellSummary.fromJson(Json.of(_json)));
      c.read(shellControllerProvider);
      await pumpEventQueue();
      expect(c.read(shellControllerProvider), isA<ShellFailed>());
      await c.read(shellControllerProvider.notifier).refresh();
      expect(c.read(shellControllerProvider), isA<ShellLoaded>());
    });

    test('a failed reload keeps the loaded summary', () async {
      repo.results
        ..add(() => ShellSummary.fromJson(Json.of(_json)))
        ..add(() => throw const NetworkFailure());
      c.read(shellControllerProvider);
      await pumpEventQueue();
      await c.read(shellControllerProvider.notifier).refresh();
      expect(c.read(shellControllerProvider), isA<ShellLoaded>());
      expect(repo.calls, 2);
    });

    test("signing out and in starts over: the next account never gets the last one's summary", () async {
      ShellSummary of(String id) => ShellSummary.fromJson(Json.of({..._json, 'public_id': id}));
      final slowA = Completer<ShellSummary>();
      repo.results
        ..add(() => of('A'))
        ..add(() => slowA.future)
        ..add(() => throw const NetworkFailure())
        ..add(() => of('B'));
      // As in the app: the shell is first read once the session is known.
      c.read(sessionProvider.notifier).set(_session);
      c.listen(shellControllerProvider, (_, _) {});
      await pumpEventQueue();
      expect((c.read(shellControllerProvider) as ShellLoaded).summary.publicId, 'A');

      // A drawer reload for A is still on its way when A signs out.
      unawaited(c.read(shellControllerProvider.notifier).refresh());
      await pumpEventQueue();
      c.read(sessionProvider.notifier).clear();
      await pumpEventQueue();
      expect(c.read(shellControllerProvider), isNot(isA<ShellLoaded>()));

      c.read(sessionProvider.notifier).set(_session);
      slowA.complete(of('A'));
      await pumpEventQueue();
      expect((c.read(shellControllerProvider) as ShellLoaded).summary.publicId, 'B');
    });
  });

  group('account caches', () {
    test('clearAccountCaches removes the per-account copies only', () async {
      SharedPreferences.setMockInitialValues({
        'frndu.chats.4821930': '{}',
        'frndu.hostcalls.4821930.all': '{}',
        'frndu.locale': 'hi',
        'frndu.theme': 'light',
      });
      await clearAccountCaches(SharedPreferences.getInstance);
      final keys = (await SharedPreferences.getInstance()).getKeys();
      expect(keys, {'frndu.locale', 'frndu.theme'});
    });

    test('the guard clears them when the session ends, not when it starts', () async {
      var clears = 0;
      final c = ProviderContainer(
        overrides: [accountCachesCleanerProvider.overrideWithValue(() async => clears++)],
      );
      addTearDown(c.dispose);
      c.listen(accountCachesGuardProvider, (_, _) {});
      c.read(sessionProvider.notifier).set(_session);
      await pumpEventQueue();
      expect(clears, 0);
      c.read(sessionProvider.notifier).expired();
      await pumpEventQueue();
      expect(clears, 1);
    });
  });

  group('bar and menu', () {
    final l = AppLocalizationsEn();
    test('badge text', () {
      expect(AppShellView.badgeText(l, null), isNull);
      expect(AppShellView.badgeText(l, 0), isNull);
      expect(AppShellView.badgeText(l, 7), '7');
      expect(AppShellView.badgeText(l, 99), '99');
      expect(AppShellView.badgeText(l, 140), '99+');
    });
    test('tab targets', () {
      expect(ShellTab.userTabs.map((t) => t.screenId), ['13', '27', '30', '40']);
      expect(ShellTab.hostTabs.map((t) => t.screenId), ['24', '27', '25', '32', '26']);
    });
    test('menu groups', () {
      final user = DrawerEntry.groups(host: false, canSwitchToHost: false).expand((g) => g).map((e) => e.screenId);
      expect(user, ['40', '30', '31', '41', '60', '01.1', '59', '65', '63']);
      expect(DrawerEntry.groups(host: false, canSwitchToHost: true).first, [DrawerEntry.switchToHost]);
      final host = DrawerEntry.groups(host: true, canSwitchToHost: true).expand((g) => g).map((e) => e.screenId);
      expect(host, ['13', '40', '32', '25', '60', '01.1', '59', '65', '63']);
    });
  });

  testWidgets('the bar is hidden while the keyboard is open', (t) async {
    Widget app(double keyboard) => MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: keyboard)),
        child: AppShellView(tab: ShellTab.explore, unreadChats: 3, onTab: (_) {}, child: const SizedBox.expand()),
      ),
    );
    await t.pumpWidget(app(0));
    await t.pump();
    expect(find.byType(FrnduBottomNav), findsOneWidget);
    await t.pumpWidget(app(300));
    await t.pump();
    expect(find.byType(FrnduBottomNav), findsNothing);
  });

  testWidgets('a tab tap reports the tab', (t) async {
    ShellTab? tapped;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: AppShellView(
          tab: ShellTab.explore,
          unreadChats: null,
          onTab: (v) => tapped = v,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.text('Wallet'));
    expect(tapped, ShellTab.wallet);
  });

  group('AppShell leave guard', () {
    Future<(GoRouter, _FakeRepo)> pumpShell(WidgetTester t, {Future<bool> Function()? confirmLeave}) async {
      final repo = _FakeRepo()..results.add(() => ShellSummary.fromJson(Json(_json)));
      final router = GoRouter(
        initialLocation: '/screen/13',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '13' => AppShell(tab: ShellTab.explore, confirmLeave: confirmLeave, child: const SizedBox.expand()),
              final id => Text('screen $id'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [shellRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp.router(routerConfig: router, localizationsDelegates: appLocalizationsDelegates),
        ),
      );
      await t.pump();
      await t.pump();
      return (router, repo);
    }

    testWidgets('a tab tap goes straight through when the tab has nothing to protect', (t) async {
      await pumpShell(t);
      await t.tap(find.text('Wallet'));
      await t.pumpAndSettle();
      expect(find.text('screen 30'), findsOneWidget);
    });

    testWidgets('a tab tap asks first, and stays when the answer is no', (t) async {
      var asked = 0;
      await pumpShell(
        t,
        confirmLeave: () async {
          asked++;
          return false;
        },
      );
      await t.tap(find.text('Wallet'));
      await t.pumpAndSettle();
      expect(asked, 1);
      expect(find.text('screen 30'), findsNothing);
      expect(find.byType(FrnduBottomNav), findsOneWidget);
    });

    testWidgets('a tab tap leaves when the answer is yes', (t) async {
      await pumpShell(t, confirmLeave: () async => true);
      await t.tap(find.text('Wallet'));
      await t.pumpAndSettle();
      expect(find.text('screen 30'), findsOneWidget);
    });

    testWidgets('tapping the tab you are on never asks', (t) async {
      var asked = 0;
      await pumpShell(
        t,
        confirmLeave: () async {
          asked++;
          return true;
        },
      );
      await t.tap(find.text('Explore'));
      await t.pumpAndSettle();
      expect(asked, 0);
    });
  });
}
