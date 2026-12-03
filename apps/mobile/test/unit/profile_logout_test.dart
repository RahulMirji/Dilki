import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_routes.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_screen.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/shell/side_drawer_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

enum _ProfileState { loaded, failed, loading }

class _Auth implements AuthRepository {
  final revoke = Completer<void>();
  final calls = <(String, String?)>[];

  @override
  Future<void> logout(String accessToken, {String? refreshToken}) async {
    calls.add((accessToken, refreshToken));
    await revoke.future;
    throw const NetworkFailure();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _UserProfile implements MyProfileRepository {
  @override
  bool get canUpdate => true;
  _UserProfile(this.mode);
  final _ProfileState mode;
  final pending = Completer<MyProfile>();

  @override
  Future<MyProfile> load() async {
    if (mode == _ProfileState.loading) return pending.future;
    if (mode == _ProfileState.failed) throw const NetworkFailure();
    return MyProfile(
      nickname: 'Test user',
      publicId: '12345678',
      avatarUrl: null,
      dateOfBirth: DateTime(1998, 1, 1),
      gender: null,
      stateCode: null,
      languageCodes: const ['en'],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Shell implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Test account',
    publicId: '12345678',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: null,
    isApprovedHost: true,
    unreadChats: 0,
  );
}

class _ThemeStore implements ThemeChoiceStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String value) async {}
}

Future<(ProviderContainer, GoRouter, _Auth)> _pump(
  WidgetTester t,
  UserRole role,
  _ProfileState mode, {
  Size size = const Size(390, 844),
}) async {
  FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'access', 'dilki.refresh_token': 'refresh'});
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final auth = _Auth();
  final container = ProviderContainer(
    overrides: [
      secureStoreProvider.overrideWithValue(SecureStore()),
      appVersionProvider.overrideWithValue('1.0.0'),
      authRepositoryProvider.overrideWithValue(auth),
      myProfileRepositoryProvider.overrideWithValue(_UserProfile(mode)),
      profileOptionsProvider.overrideWith(
        (ref) async => const ProfileOptions(
          nicknameMaxLength: 20,
          minAge: 18,
          maxAge: 100,
          languagesMin: 1,
          languagesMax: 8,
          languages: [],
          states: [],
        ),
      ),
      shellRepositoryProvider.overrideWithValue(_Shell()),
      onlineProvider.overrideWith((ref) => Stream.value(false)),
      themeChoiceStoreProvider.overrideWithValue(_ThemeStore()),
      remoteConfigProvider.overrideWith(
        (ref) async => const RemoteConfig(
          minSupportedVersion: '1',
          maintenance: Maintenance(active: false),
          features: {},
          otpLength: 6,
        ),
      ),
    ],
  );
  final host = role == UserRole.host;
  container
      .read(sessionProvider.notifier)
      .set(
        SessionInfo(
          status: AccountStatus.active,
          role: role,
          onboardingStep: OnboardingStep.done,
          legalAcceptanceRequired: false,
          strikePending: false,
          hostStage: host ? HostOnboardingStage.active : null,
        ),
      );
  final refresh = ValueNotifier<int>(0);
  final listener = container.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: AppRoutes.screen(host ? '24' : '13'),
    refreshListenable: refresh,
    redirect: (_, state) => sessionRedirect(container.read(sessionProvider), state.uri),
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Signed out')),
      ),
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) => switch (state.pathParameters['id']) {
          '40' => const SettingsProfileScreen(),
          '26' => const SettingsProfileScreen(hostTabRoot: true),
          '40.1' => const Scaffold(body: Text('Edit account')),
          _ => AppShell(tab: host ? ShellTab.hostDashboard : ShellTab.explore, child: const SizedBox.expand()),
        },
      ),
    ],
  );
  addTearDown(() {
    if (!auth.revoke.isCompleted) auth.revoke.complete();
    listener.close();
    router.dispose();
    refresh.dispose();
    container.dispose();
  });
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(find.byTooltip(lookupAppLocalizations(const Locale('en')).navProfile));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  return (container, router, auth);
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  test('host Profile route opens account settings directly', () {
    final page = hostOpsScreens['26']!({});
    expect(page, isA<SettingsProfileScreen>());
    expect((page as SettingsProfileScreen).hostTabRoot, isTrue);
  });

  for (final role in UserRole.values) {
    testWidgets('${role.name} Profile hides IDs and opens editing from the name-line pencil', (t) async {
      final (_, router, _) = await _pump(t, role, _ProfileState.loaded);
      expect(find.text(role == UserRole.host ? en.settingsHostTitle : en.settingsTitle), findsWidgets);
      expect(find.text('12345678'), findsNothing);
      expect(find.text('ID: 12345678'), findsNothing);
      expect(find.text(en.drawerSwitchToUser), findsNothing);
      expect(find.byKey(const ValueKey('profile-cover')), findsNothing);
      expect(find.byKey(const ValueKey('profile-greeting')), findsNothing);
      expect(find.byKey(const ValueKey('profile-intro-audio')), findsNothing);
      expect(find.byKey(const ValueKey('profile-rates')), findsNothing);
      expect(find.text(en.settingsEditProfile), findsNothing);
      await t.tap(find.byKey(ProfileIdentityCard.editKey));
      await t.pump(const Duration(milliseconds: 400));
      expect(router.canPop(), isTrue);
      expect(find.text('Edit account'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final role in UserRole.values) {
    testWidgets('${role.name} drawer hides IDs and opens editing from its pencil', (t) async {
      final (_, router, _) = await _pump(t, role, _ProfileState.loaded);
      AppShell.openDrawer(t.element(find.byKey(ProfileIdentityCard.editKey)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(SideDrawerView), findsOneWidget);
      expect(find.textContaining('12345678'), findsNothing);
      expect(find.text(en.drawerSwitchToUser), findsNothing);
      expect(find.bySemanticsLabel(en.drawerCopyId), findsNothing);
      await t.tap(
        find.descendant(of: find.byType(SideDrawerView), matching: find.bySemanticsLabel(en.drawerEditProfile)),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(router.canPop(), isTrue);
      expect(find.text('Edit account'), findsOneWidget);
      expect(find.byType(SideDrawerView), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final mode in [_ProfileState.failed, _ProfileState.loading, _ProfileState.loaded]) {
    testWidgets('host logout remains above navigation and opens one dialog at compact size in ${mode.name}', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(t, UserRole.host, mode, size: const Size(320, 568));
      final logout = find.byWidgetPredicate((w) => w is DilkiButton && w.label == en.settingsLogOut);
      await t.ensureVisible(logout);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.getRect(logout).bottom, lessThanOrEqualTo(t.getRect(find.byType(DilkiBottomNav)).top));
      final action = t.widget<DilkiButton>(logout).onPressed!;
      action();
      action();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(SettingsLogOutDialog), findsOneWidget);
      await t.tap(find.text(en.settingsCancel));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final role in UserRole.values) {
    for (final mode in _ProfileState.values) {
      testWidgets('${role.name} bottom-nav Profile can cancel or log out while profile is ${mode.name}', (t) async {
        final (container, router, auth) = await _pump(t, role, mode);
        final logout = find.text(en.settingsLogOut);
        await t.ensureVisible(logout);
        await t.pump(const Duration(milliseconds: 100));
        await t.tap(logout);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text(en.settingsLogOutTitle), findsOneWidget);
        await t.tap(find.text(en.settingsCancel));
        await t.pump(const Duration(milliseconds: 300));
        expect(container.read(sessionProvider)?.role, role);
        expect(auth.calls, isEmpty);
        expect(await container.read(secureStoreProvider).readTokens(), isNotNull);

        await t.tap(logout);
        await t.pump(const Duration(milliseconds: 300));
        final confirm = find.descendant(of: find.byType(SettingsLogOutDialog), matching: logout);
        await t.tap(confirm);
        await t.tap(confirm, warnIfMissed: false);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(router.routerDelegate.currentConfiguration.uri.path, AppRoutes.splash);
        expect(container.read(sessionProvider), isNull);
        expect(await container.read(secureStoreProvider).readTokens(), isNull);
        expect(await SecureStore().readTokens(), isNull, reason: 'tokens must remain cleared after reopening');
        expect(auth.calls, [('access', 'refresh')]);
        expect(auth.revoke.isCompleted, isFalse, reason: 'network revocation must not delay local logout');
        router.go(AppRoutes.screen(role == UserRole.host ? '26' : '40'));
        await t.pump(const Duration(milliseconds: 400));
        expect(router.routerDelegate.currentConfiguration.uri.path, AppRoutes.splash);
        auth.revoke.complete();
        await t.pump();
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
