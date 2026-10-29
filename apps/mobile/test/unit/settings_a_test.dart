import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/config/remote_config.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/features/auth/data/auth_repository.dart';
import 'package:frndu_mobile/features/onboarding/gender/data/gender_api.dart' show Gender;
import 'package:frndu_mobile/features/settings/data/my_profile.dart';
import 'package:frndu_mobile/features/settings/data/theme_choice.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:frndu_mobile/features/settings/profile/settings_profile_screen.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

Map<String, Object?> _meJson() => {
  'nickname': 'Aarav',
  'public_id': '4821930',
  'avatar_url': null,
  'date_of_birth': '1998-03-12',
  'gender': 'MALE',
  'state': 'KA',
  'languages': ['hi', 'en'],
};

MyProfile _me() => MyProfile.fromJson(_meJson());

class _ProfileRepo implements MyProfileRepository {
  _ProfileRepo(this.profile);

  MyProfile profile;
  AppFailure? loadFailure;
  AppFailure? updateFailure;
  int loads = 0;
  final changes = <Map<String, Object?>>[];
  Completer<void>? gate;

  @override
  Future<MyProfile> load() async {
    loads++;
    await gate?.future;
    if (loadFailure != null) throw loadFailure!;
    return profile;
  }

  @override
  Future<MyProfile> update(ProfileChange change) async {
    changes.add(change.toJson());
    await gate?.future;
    if (updateFailure != null) throw updateFailure!;
    return profile;
  }
}

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Aarav',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 1250,
    availableEarnings: 0,
    isApprovedHost: false,
    unreadChats: 0,
  );
}

class _MemoryThemeStore implements ThemeChoiceStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

class _FixedSession extends SessionController {
  _FixedSession(this.role);

  final UserRole role;

  @override
  SessionInfo? build() => SessionInfo(
    status: AccountStatus.active,
    role: role,
    onboardingStep: OnboardingStep.done,
    legalAcceptanceRequired: false,
    strikePending: false,
  );
}

RemoteConfig _config({bool theme = false}) => RemoteConfig(
  minSupportedVersion: '1.0.0',
  maintenance: const Maintenance(active: false),
  features: {ThemeChoice.featureFlag: theme},
  otpLength: 6,
);

/// A phone-sized app with the screen at [initial] and every other id as a text stub.
Future<GoRouter> _pumpApp(
  WidgetTester t, {
  required String initial,
  required Map<String, Widget Function()> screens,
  required List<Override> overrides,
}) async {
  await loadAppFonts();
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: '/screen/$initial',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          final build = screens[id];
          return build == null ? Scaffold(body: Text('screen $id ${state.uri.queryParameters}')) : build();
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
  await t.pumpAndSettle();
  return router;
}

void main() {
  group('MyProfile JSON (GET /users/me)', () {
    test('maps every field; the date of birth is a calendar date', () {
      final p = _me();
      expect(p.nickname, 'Aarav');
      expect(p.publicId, '4821930');
      expect(p.avatarUrl, isNull);
      expect(p.dateOfBirth, DateTime(1998, 3, 12));
      expect(p.gender, Gender.male);
      expect(p.stateCode, 'KA');
      expect(p.languageCodes, ['hi', 'en']);
    });

    test('a nullable key may be null; a missing or malformed required field is a ContractFailure', () {
      final nulls = MyProfile.fromJson({..._meJson(), 'gender': null, 'state': null});
      expect(nulls.gender, isNull);
      expect(nulls.stateCode, isNull);
      for (final key in ['nickname', 'public_id', 'avatar_url', 'date_of_birth', 'gender', 'state', 'languages']) {
        expect(() => MyProfile.fromJson({..._meJson()}..remove(key)), throwsA(isA<ContractFailure>()), reason: key);
      }
      expect(() => MyProfile.fromJson({..._meJson(), 'nickname': '  '}), throwsA(isA<ContractFailure>()));
      expect(() => MyProfile.fromJson({..._meJson(), 'date_of_birth': '12/03/1998'}), throwsA(isA<ContractFailure>()));
      expect(() => MyProfile.fromJson({..._meJson(), 'date_of_birth': '1998-02-31'}), throwsA(isA<ContractFailure>()));
      expect(() => MyProfile.fromJson({..._meJson(), 'gender': 'OTHER'}), throwsA(isA<ContractFailure>()));
      expect(() => MyProfile.fromJson('nope'), throwsA(isA<ContractFailure>()));
    });

    test('a change sends only what is set; the avatar can be replaced or removed', () {
      expect(const ProfileChange().isEmpty, isTrue);
      expect(const ProfileChange(nickname: 'Aarav_K').toJson(), {'nickname': 'Aarav_K'});
      expect(const ProfileChange(stateCode: 'MH', languageCodes: ['hi']).toJson(), {
        'state': 'MH',
        'languages': ['hi'],
      });
      expect(const ProfileChange(avatar: AvatarReplace('upl_1')).toJson(), {'avatar_upload_id': 'upl_1'});
      expect(const ProfileChange(avatar: AvatarRemove()).toJson(), {'avatar_upload_id': null});
    });
  });

  group('SettingsProfileController', () {
    ProviderContainer container(_ProfileRepo repo) {
      final c = ProviderContainer(overrides: [myProfileRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(settingsProfileControllerProvider, (_, _) {});
      return c;
    }

    test('loads the account; a failure is the failed state, and Try again recovers', () async {
      final repo = _ProfileRepo(_me())..loadFailure = const NetworkFailure();
      final c = container(repo);
      expect(c.read(settingsProfileControllerProvider), isA<SettingsProfileLoading>());
      await pumpEventQueue();
      expect(c.read(settingsProfileControllerProvider), isA<SettingsProfileFailed>());
      repo.loadFailure = null;
      await c.read(settingsProfileControllerProvider.notifier).load();
      final s = c.read(settingsProfileControllerProvider);
      expect(s, isA<SettingsProfileLoaded>());
      expect((s as SettingsProfileLoaded).profile.nickname, 'Aarav');
    });

    test('a failed refresh keeps the card it has', () async {
      final repo = _ProfileRepo(_me());
      final c = container(repo);
      await pumpEventQueue();
      repo.loadFailure = const NetworkFailure();
      await c.read(settingsProfileControllerProvider.notifier).load();
      expect(c.read(settingsProfileControllerProvider), isA<SettingsProfileLoaded>());
    });
  });

  group('ThemeChoiceController', () {
    test('restores the stored choice and saves a new one', () async {
      final store = _MemoryThemeStore()..value = 'dark';
      final c = ProviderContainer(overrides: [themeChoiceStoreProvider.overrideWithValue(store)]);
      addTearDown(c.dispose);
      c.listen(themeChoiceProvider, (_, _) {});
      expect(c.read(themeChoiceProvider), ThemeChoice.system);
      await pumpEventQueue();
      expect(c.read(themeChoiceProvider), ThemeChoice.dark);
      await c.read(themeChoiceProvider.notifier).set(ThemeChoice.light);
      expect(store.value, 'light');
      expect(c.read(themeChoiceProvider), ThemeChoice.light);
    });

    test('an unknown stored value stays System', () async {
      final store = _MemoryThemeStore()..value = 'sepia';
      final c = ProviderContainer(overrides: [themeChoiceStoreProvider.overrideWithValue(store)]);
      addTearDown(c.dispose);
      c.listen(themeChoiceProvider, (_, _) {});
      await pumpEventQueue();
      expect(c.read(themeChoiceProvider), ThemeChoice.system);
    });
  });

  group('SettingsProfileScreen', () {
    List<Override> overrides(
      _ProfileRepo repo, {
      UserRole role = UserRole.user,
      bool theme = false,
      bool online = true,
      Future<void> Function()? signOut,
    }) => [
      myProfileRepositoryProvider.overrideWithValue(repo),
      shellRepositoryProvider.overrideWithValue(_ShellRepo()),
      sessionProvider.overrideWith(() => _FixedSession(role)),
      remoteConfigProvider.overrideWith((ref) async => _config(theme: theme)),
      appVersionProvider.overrideWithValue('1.0.0'),
      onlineProvider.overrideWith((ref) => Stream.value(online)),
      themeChoiceStoreProvider.overrideWithValue(_MemoryThemeStore()),
      if (signOut != null) signOutProvider.overrideWithValue(signOut),
    ];

    Future<GoRouter> pump(WidgetTester t, List<Override> o) =>
        _pumpApp(t, initial: '40', screens: {'40': () => const SettingsProfileScreen()}, overrides: o);

    testWidgets('shows the account and opens the rows by design ID', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('ID: 4821930'), findsOneWidget);
      expect(find.text('Frndu v1.0.0'), findsOneWidget);
      expect(find.text('Theme'), findsNothing, reason: 'the theme_picker flag is off');

      await t.tap(find.text('Blocked users'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 41'), findsOneWidget);
    });

    testWidgets('Edit opens 40.1 and the card reloads on the way back', (t) async {
      final repo = _ProfileRepo(_me());
      final router = await pump(t, overrides(repo));
      expect(repo.loads, 1);
      await t.tap(find.text('Edit'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 40.1'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(repo.loads, 2);
    });

    testWidgets('Terms and Privacy open 68 with their type', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.scrollUntilVisible(find.text('Privacy Policy'), 200);
      await t.tap(find.text('Privacy Policy'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 68 {type: privacy}'), findsOneWidget);
    });

    testWidgets('the Theme row shows with the flag and the sheet saves the choice', (t) async {
      await pump(t, overrides(_ProfileRepo(_me()), theme: true));
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      await t.tap(find.text('Theme'));
      await t.pumpAndSettle();
      await t.tap(find.text('Light'));
      await t.pumpAndSettle();
      expect(find.text('Light'), findsOneWidget, reason: 'the row shows the new choice');
    });

    testWidgets('Log Out asks first; Cancel keeps the session, Log Out signs out once', (t) async {
      var signOuts = 0;
      final gate = Completer<void>();
      await pump(
        t,
        overrides(
          _ProfileRepo(_me()),
          signOut: () async {
            signOuts++;
            await gate.future;
          },
        ),
      );
      await t.scrollUntilVisible(find.text('Log Out'), 200);
      await t.tap(find.text('Log Out'));
      await t.pumpAndSettle();
      expect(find.text('Log out of Frndu?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Log out of Frndu?'), findsNothing);
      expect(signOuts, 0);

      await t.tap(find.text('Log Out'));
      await t.pumpAndSettle();
      await t.tap(find.text('Log Out').last);
      await t.pump();
      // A second tap while it runs does nothing.
      await t.tap(find.byType(GestureDetector).last, warnIfMissed: false);
      await t.pump();
      expect(signOuts, 1);
      gate.complete();
      await t.pumpAndSettle();
    });

    testWidgets('a failed load shows the card error; Try again loads it', (t) async {
      final repo = _ProfileRepo(_me())..loadFailure = const NetworkFailure();
      await pump(t, overrides(repo));
      expect(find.text("Couldn't load your profile."), findsOneWidget);
      expect(find.text('Edit profile'), findsOneWidget, reason: 'the menu still works');
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Aarav'), findsOneWidget);
    });

    testWidgets('offline shows the banner above the card', (t) async {
      await pump(t, overrides(_ProfileRepo(_me()), online: false));
      expect(find.text("You're offline. Check your connection and try again."), findsOneWidget);
    });

    testWidgets('a host gets the pushed page: no Purchase history, a back button', (t) async {
      await pump(t, overrides(_ProfileRepo(_me()), role: UserRole.host));
      expect(find.text('Account settings'), findsOneWidget);
      expect(find.text('Purchase history'), findsNothing);
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 26'), findsOneWidget);
    });
  });
}
