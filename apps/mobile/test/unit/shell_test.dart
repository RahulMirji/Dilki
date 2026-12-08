import 'dart:async';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/account_caches.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/shell/side_drawer_view.dart';
import 'package:dilki_mobile/l10n/app_localizations_en.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
    test('keeps fractional diamond subunits and rejects an invalid denomination', () {
      final json = {..._json, 'diamond_balance': 20, 'diamond_balance_subunits': 6200, 'subunits_per_diamond': 300};
      final s = ShellSummary.fromJson(Json(json));
      expect(s.balanceSubunits, 6200);
      expect(s.subunitsPerDiamond, 300);
      expect(() => ShellSummary.fromJson(Json({...json, 'subunits_per_diamond': 0})), throwsA(isA<ContractFailure>()));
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
    test('a refresh requested during an older read runs once more for the unread badge', () async {
      final old = Completer<ShellSummary>();
      repo.results
        ..add(() => old.future)
        ..add(() => ShellSummary.fromJson(Json.of({..._json, 'unread_chats': 9})));
      c.listen(shellControllerProvider, (_, _) {});
      await pumpEventQueue();
      await c.read(shellControllerProvider.notifier).refresh();
      await c.read(shellControllerProvider.notifier).refresh();
      old.complete(ShellSummary.fromJson(Json.of(_json)));
      await pumpEventQueue();
      expect(repo.calls, 2);
      expect((c.read(shellControllerProvider) as ShellLoaded).summary.unreadChats, 9);
    });

    test('saved identity wins over an older summary and survives an offline refresh', () async {
      final stale = Completer<ShellSummary>();
      repo.results
        ..add(() => ShellSummary.fromJson(Json.of(_json)))
        ..add(() => stale.future)
        ..add(() => throw const NetworkFailure());
      c.listen(shellControllerProvider, (_, _) {});
      await pumpEventQueue();
      final ctrl = c.read(shellControllerProvider.notifier);
      final oldLoad = ctrl.refresh();
      await pumpEventQueue();
      ctrl.acceptProfileIdentity(nickname: 'Saved account', avatarUrl: 'https://api.test/new-avatar');
      expect((c.read(shellControllerProvider) as ShellLoaded).summary.nickname, 'Saved account');
      await ctrl.refresh(force: true);
      stale.complete(ShellSummary.fromJson(Json.of(_json)));
      await oldLoad;
      final summary = (c.read(shellControllerProvider) as ShellLoaded).summary;
      expect(summary.nickname, 'Saved account');
      expect(summary.avatarUrl, 'https://api.test/new-avatar');
      expect(summary.diamondBalance, 1250);
      expect(summary.unreadChats, 3);
      ctrl.acceptProfileIdentity(nickname: 'Saved account', avatarUrl: null);
      expect((c.read(shellControllerProvider) as ShellLoaded).summary.avatarUrl, isNull);
    });
  });

  group('account caches', () {
    test('clearAccountCaches removes the per-account copies only', () async {
      SharedPreferences.setMockInitialValues({
        'dilki.chats.4821930': '{}',
        'dilki.hostcalls.4821930.all': '{}',
        'dilki.locale': 'hi',
        'dilki.theme': 'light',
      });
      await clearAccountCaches(SharedPreferences.getInstance);
      final keys = (await SharedPreferences.getInstance()).getKeys();
      expect(keys, {'dilki.locale', 'dilki.theme'});
    });

    test('the guard also clears copies on direct account replacement', () async {
      var clears = 0;
      final c = ProviderContainer(overrides: [accountCachesCleanerProvider.overrideWithValue(() async => clears++)]);
      addTearDown(c.dispose);
      c.listen(accountCachesGuardProvider, (_, _) {});
      SessionInfo session(String id) => SessionInfo(
        status: AccountStatus.active,
        role: UserRole.user,
        onboardingStep: OnboardingStep.done,
        legalAcceptanceRequired: false,
        strikePending: false,
        raw: {'account_id': id},
      );
      c.read(sessionProvider.notifier).set(session('account-a'));
      await pumpEventQueue();
      c.read(sessionProvider.notifier).set(session('account-b'));
      await pumpEventQueue();
      expect(clears, 1);
    });

    test('the guard clears them when the session ends, not when it starts', () async {
      var clears = 0;
      final c = ProviderContainer(overrides: [accountCachesCleanerProvider.overrideWithValue(() async => clears++)]);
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
      expect(ShellTab.hostTabs.map((t) => t.screenId), ['24', '27', '69', '32', '26']);
    });
    test('menu groups', () {
      final user = DrawerEntry.groups(host: false, canSwitchToHost: false).expand((g) => g).map((e) => e.screenId);
      expect(user, ['40', '30', '31', '60', '01.1', '59', '65']);
      expect(DrawerEntry.groups(host: false, canSwitchToHost: true).first, [DrawerEntry.switchToHost]);
      final host = DrawerEntry.groups(host: true, canSwitchToHost: true).expand((g) => g).map((e) => e.screenId);
      expect(host, ['40', '32', '25', '60', '01.1', '59', '65']);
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
    expect(find.byType(DilkiBottomNav), findsOneWidget);
    await t.pumpWidget(app(300));
    await t.pump();
    expect(find.byType(DilkiBottomNav), findsNothing);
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
    await t.tap(find.byTooltip('Wallet'));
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
      await t.tap(find.byTooltip('Wallet'));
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
      await t.tap(find.byTooltip('Wallet'));
      await t.pumpAndSettle();
      expect(asked, 1);
      expect(find.text('screen 30'), findsNothing);
      expect(find.byType(DilkiBottomNav), findsOneWidget);
    });

    testWidgets('a tab tap leaves when the answer is yes', (t) async {
      await pumpShell(t, confirmLeave: () async => true);
      await t.tap(find.byTooltip('Wallet'));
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
      await t.tap(find.byTooltip('Explore'));
      await t.pumpAndSettle();
      expect(asked, 0);
    });
  });
}
