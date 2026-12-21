import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/account/restore/data/account_api.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart' show Gender;
import 'package:dilki_mobile/features/onboarding/profile/avatar_choice_sheet.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_controller.dart' show avatarEncoderProvider;
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/settings/data/deletion_repository.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_controller.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_screen.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_controller.dart';
import 'package:dilki_mobile/features/settings/edit/edit_profile_screen.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_screen.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_avatar_picker.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

Map<String, Object?> _meJson() => {
  'nickname': 'Aarav',
  'public_id': '4821930',
  'phone_masked': '+91******1234',
  'avatar_url': null,
  'date_of_birth': '1998-03-12',
  'gender': 'MALE',
  'state': 'KA',
  'languages': ['hi', 'en'],
};

MyProfile _me() => MyProfile.fromJson(_meJson());

class _ProfileRepo implements MyProfileRepository {
  @override
  bool get canUpdate => supportsUpdate;
  bool supportsUpdate = true;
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

final _optionsJson = File('test/fixtures/profile/options.json').readAsStringSync();

class _OptionsApi implements ProfileApi {
  AppFailure? failure;
  int calls = 0;

  @override
  Future<ProfileOptions> options() async {
    calls++;
    if (failure != null) throw failure!;
    return ProfileOptions.fromJson(jsonDecode(_optionsJson));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _AvatarApi implements UploadsApi {
  @override
  Future<Uint8List> avatarBytes(String id) async => File('assets/avatars/v1-male-01.webp').readAsBytesSync();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Dashboard extends DashboardController {
  int refreshes = 0;
  @override
  DashboardState build() => const DashboardLoading();
  @override
  Future<void> refresh({bool renewOwnedLease = false}) async {
    refreshes++;
  }
}

class _Uploader implements Uploader {
  UploadState result = UploadState.ready;
  AppFailure? failure;

  @override
  Future<UploadStatus> upload({
    required UploadPurpose purpose,
    required Uint8List bytes,
    required String contentType,
    ValueChanged<double>? onProgress,
  }) async {
    if (failure != null) throw failure!;
    return UploadStatus(uploadId: 'upl_1', state: result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _PhotoPicker implements PhotoPicker {
  PhotoSource? source;

  @override
  Future<Uint8List?> pick(PhotoSource source, {required int maxDimension, bool rearCamera = false}) async {
    this.source = source;
    return File('assets/avatars/v1-male-01.webp').readAsBytesSync();
  }
}

Map<String, Object?> _deletionJson({bool pending = false}) => {
  'delete_at': '2026-11-04T12:00:00.000Z',
  'days_left': 14,
  'diamond_balance': 1250,
  'approved_host': pending,
  'pending_withdrawals': pending ? {'amount': 1400, 'currency': 'INR', 'display': '₹ 1,400'} : null,
  'can_restore': true,
};

class _AccountApi implements AccountApi {
  _AccountApi({this.pending = false, this.unpaid = false, this.canRestore = true});

  bool pending;
  bool unpaid;
  bool canRestore;
  AppFailure? failure;

  @override
  Future<AccountDeletion> getDeletion() async {
    if (failure != null) throw failure!;
    return AccountDeletion.fromJson({
      ..._deletionJson(pending: pending),
      'can_restore': canRestore,
      'financial_reference': unpaid ? 'ACCOUNT-REF-1' : null,
      'unpaid_host_earnings': unpaid ? {'display': '₹1.48'} : null,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// The shared step-up (purpose ACCOUNT_DELETION) and `POST /account/delete` of 42.
class _DeletionRepo implements DeletionRepository, StepUpApi {
  AppFailure? sendFailure;
  AppFailure? verifyFailure;
  AppFailure? deleteFailure;
  int sends = 0;
  final codes = <String>[];
  final tokens = <String>[];

  @override
  Future<StepUpChallenge> send() async {
    sends++;
    if (sendFailure != null) throw sendFailure!;
    return StepUpChallenge.fromJson(
      Json.of({
        'challenge_id': 'SU-$sends',
        'masked_destination': '+91 98765 43210',
        'code_length': 6,
        'resend_after_seconds': 42,
      }),
    );
  }

  @override
  Future<String> verify(String challengeId, String code) async {
    codes.add(code);
    if (verifyFailure != null) throw verifyFailure!;
    return 'tok-$code';
  }

  @override
  Future<DeletionScheduled> delete({required String stepUpToken}) async {
    tokens.add(stepUpToken);
    if (deleteFailure != null) throw deleteFailure!;
    return DeletionScheduled.fromJson({'delete_at': '2026-11-04T12:00:00.000Z'});
  }
}

class _ShellRepo implements ShellRepository {
  _ShellRepo({this.balanceSubunits});

  int? balanceSubunits;

  @override
  Future<ShellSummary> summary() async => ShellSummary(
    nickname: 'Aarav',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: balanceSubunits == null ? 1250 : balanceSubunits! ~/ 300,
    balanceSubunits: balanceSubunits,
    subunitsPerDiamond: balanceSubunits == null ? 1 : 300,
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

    test('nullable values remain unavailable; missing required fields and malformed values fail', () {
      final nulls = MyProfile.fromJson({..._meJson(), 'gender': null, 'state': null});
      expect(nulls.gender, isNull);
      expect(nulls.stateCode, isNull);
      expect(() => MyProfile.fromJson({..._meJson()}..remove('public_id')), returnsNormally);
      expect(() => MyProfile.fromJson({..._meJson(), 'languages': null}), throwsA(isA<ContractFailure>()));
      for (final key in ['nickname', 'avatar_url', 'date_of_birth', 'gender', 'state', 'languages', 'phone_masked']) {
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
      _OptionsApi? api,
      _ShellRepo? shell,
    }) => [
      myProfileRepositoryProvider.overrideWithValue(repo),
      profileApiProvider.overrideWithValue(api ?? _OptionsApi()),
      shellRepositoryProvider.overrideWithValue(shell ?? _ShellRepo()),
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
      expect(find.text('ID: 4821930'), findsNothing);
      expect(find.text('Dilki v1.0.0'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget, reason: 'unsupported components stay visible');

      await t.ensureVisible(find.text('Blocked users'));
      await t.pumpAndSettle();
      await t.tap(find.text('Blocked users'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 41'), findsOneWidget);
    });

    testWidgets('the user wallet leads the sections and purchase history opens below Wallet', (t) async {
      final router = await pump(t, overrides(_ProfileRepo(_me())));
      final wallet = find.byKey(const ValueKey('profile-wallet'));
      final personal = find.byKey(const ValueKey('profile-personal-details'));
      expect(t.getRect(wallet).top, lessThan(t.getRect(personal).top));
      expect(find.text('Activity'), findsNothing);
      final openWallet = find.descendant(of: wallet, matching: find.text('Wallet'));
      final history = find.descendant(of: wallet, matching: find.text('Purchase history'));
      expect(t.getRect(openWallet).bottom, lessThan(t.getRect(history).top));
      await t.ensureVisible(openWallet);
      await t.pumpAndSettle();
      await t.tap(openWallet);
      await t.pumpAndSettle();
      expect(find.textContaining('screen 30'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(history);
      await t.pumpAndSettle();
      await t.tap(history);
      await t.pumpAndSettle();
      expect(find.textContaining('screen 31'), findsOneWidget);
    });

    testWidgets('profile shows fractional wallet balance and refreshes after returning from Wallet', (t) async {
      final shell = _ShellRepo(balanceSubunits: 6200);
      final router = await pump(t, overrides(_ProfileRepo(_me()), shell: shell));
      final wallet = find.byKey(const ValueKey('profile-wallet'));
      expect(find.descendant(of: wallet, matching: find.text('≈20.67')), findsOneWidget);
      await t.tap(find.descendant(of: wallet, matching: find.text('Wallet')));
      await t.pumpAndSettle();
      shell.balanceSubunits = 6500;
      router.pop();
      await t.pumpAndSettle();
      expect(find.descendant(of: wallet, matching: find.text('≈21.67')), findsOneWidget);
      expect(find.text('≈20.67'), findsNothing);
    });

    testWidgets('Edit opens 40.1 and the card reloads on the way back', (t) async {
      final repo = _ProfileRepo(_me());
      final router = await pump(t, overrides(repo));
      expect(repo.loads, 1);
      await t.tap(find.bySemanticsLabel('Edit profile'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 40.1'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(repo.loads, 2);
    });

    testWidgets('Terms and Privacy open 68 with their type', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.scrollUntilVisible(find.text('Privacy Policy'), 200);
      await t.pumpAndSettle();
      await t.tap(find.text('Privacy Policy'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 68 {type: privacy}'), findsOneWidget);
    });

    testWidgets('the Theme row shows with the flag and the sheet saves the choice', (t) async {
      await pump(t, overrides(_ProfileRepo(_me()), theme: true));
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      await t.ensureVisible(find.text('Theme'));
      await t.pumpAndSettle();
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
      await t.pumpAndSettle();
      await t.tap(find.text('Log Out'));
      await t.pumpAndSettle();
      expect(find.text('Log out of Dilki?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Log out of Dilki?'), findsNothing);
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
      expect(find.bySemanticsLabel('Edit profile'), findsOneWidget, reason: 'the menu still works');
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Aarav'), findsOneWidget);
    });

    testWidgets('Try again recovers failed reference options as well as the profile', (t) async {
      final api = _OptionsApi()..failure = const NetworkFailure();
      await pump(t, overrides(_ProfileRepo(_me()), api: api));
      expect(find.text("Couldn't load your profile."), findsOneWidget);
      expect(find.text('KA'), findsOneWidget);
      final calls = api.calls;
      api.failure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(api.calls, greaterThan(calls));
      expect(find.text('Karnataka'), findsOneWidget);
      expect(find.text("Couldn't load your profile."), findsNothing);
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
    test('saved profile takes precedence over a previously started read', () async {
      final repo = _ProfileRepo(_me())..gate = Completer<void>();
      final c = ProviderContainer(overrides: [myProfileRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(settingsProfileControllerProvider, (_, _) {});
      await pumpEventQueue();
      final saved = MyProfile.fromJson({..._meJson(), 'nickname': 'Saved_Name'});
      c.read(settingsProfileControllerProvider.notifier).acceptSaved(saved);
      repo.gate!.complete();
      await pumpEventQueue();
      expect((c.read(settingsProfileControllerProvider) as SettingsProfileLoaded).profile.nickname, 'Saved_Name');
    });
  });

  group('EditProfileController', () {
    ProviderContainer container(_ProfileRepo repo, {_OptionsApi? api, _Uploader? uploader}) {
      final c = ProviderContainer(
        overrides: [
          myProfileRepositoryProvider.overrideWithValue(repo),
          profileApiProvider.overrideWithValue(api ?? _OptionsApi()),
          uploaderProvider.overrideWithValue(uploader ?? _Uploader()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(editProfileControllerProvider, (_, _) {});
      return c;
    }

    EditProfileReady ready(ProviderContainer c) => c.read(editProfileControllerProvider) as EditProfileReady;
    EditProfileController ctrl(ProviderContainer c) => c.read(editProfileControllerProvider.notifier);

    test('preset edits retain drafts on failure, reject other genders and become pristine when reverted', () async {
      final repo = _ProfileRepo(MyProfile.fromJson({..._meJson(), 'avatar_preset_id': 'v1-male-01'}));
      final c = container(repo);
      await pumpEventQueue();
      final original = AvatarPalette.presets.first;
      final next = AvatarPalette.presets[1];
      ctrl(c).selectPreset(AvatarPalette.presets.last);
      expect(ready(c).dirty, isFalse);
      ctrl(c).selectPreset(next);
      expect(ready(c).change.toJson(), {'avatar_preset_id': next.id});
      repo.updateFailure = const NetworkFailure();
      expect(await ctrl(c).save(), SaveOutcome.failed);
      expect(ready(c).photo, isA<EditPhotoPreset>());
      expect(ready(c).canSave, isTrue);
      ctrl(c).selectPreset(original);
      expect(ready(c).dirty, isFalse);
      expect(ready(c).change.isEmpty, isTrue);
    });

    test('loads the account with the options; nothing to save until something changes', () async {
      final c = container(_ProfileRepo(_me()));
      expect(c.read(editProfileControllerProvider), isA<EditProfileLoading>());
      await pumpEventQueue();
      final r = ready(c);
      expect(r.nickname, 'Aarav');
      expect(r.stateCode, 'KA');
      expect(r.dirty, isFalse);
      expect(r.canSave, isFalse);
    });

    test('reserved profile saving preserves the draft without issuing a write', () async {
      final repo = _ProfileRepo(_me())..supportsUpdate = false;
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).setNickname('Updated name');
      expect(ready(c).dirty, isTrue);
      expect(ready(c).canPersist, isFalse);
      expect(ready(c).canSave, isFalse);
      expect(await ctrl(c).save(), isNull);
      expect(repo.changes, isEmpty);
      expect(ready(c).nickname, 'Updated name');
    });

    test('a failure of either load fails the page; Try again recovers', () async {
      final api = _OptionsApi()..failure = const NetworkFailure();
      final c = container(_ProfileRepo(_me()), api: api);
      await pumpEventQueue();
      expect(c.read(editProfileControllerProvider), isA<EditProfileFailed>());
      api.failure = null;
      await ctrl(c).load();
      expect(c.read(editProfileControllerProvider), isA<EditProfileReady>());

      final repo = _ProfileRepo(_me())..loadFailure = const NetworkFailure();
      final c2 = container(repo);
      await pumpEventQueue();
      expect(c2.read(editProfileControllerProvider), isA<EditProfileFailed>());
    });

    test('a failed save retains every changed field and locks the draft during the request', () async {
      final repo = _ProfileRepo(_me())..updateFailure = const NetworkFailure();
      final c = container(repo);
      await pumpEventQueue();
      final editor = ctrl(c);
      editor.setNickname('Saved_Name');
      editor.setStateCode('MH');
      editor.toggleLanguage('kn');
      expect(await editor.uploadPhoto(Uint8List.fromList([1, 2, 3])), isTrue);
      final change = ready(c).change.toJson();
      repo.gate = Completer<void>();
      final pending = editor.save();
      expect(ready(c).saving, isTrue);
      editor.setNickname('IgnoredWhileSaving');
      editor.setStateCode('KA');
      editor.toggleLanguage('hi');
      editor.removePhoto();
      expect(ready(c).change.toJson(), change);
      repo.gate!.complete();
      expect(await pending, SaveOutcome.failed);
      expect(ready(c).dirty, isTrue);
      expect(ready(c).saving, isFalse);
      expect(ready(c).change.toJson(), change);
      repo.gate = null;
      repo.updateFailure = null;
      repo.profile = MyProfile.fromJson({
        ..._meJson(),
        'nickname': 'Saved_Name',
        'state': 'MH',
        'languages': ['hi', 'en', 'kn'],
      });
      expect(await editor.save(), SaveOutcome.saved);
      expect(ready(c).dirty, isFalse);
      expect(ready(c).profile.nickname, 'Saved_Name');
      expect(repo.changes, [change, change]);
    });

    test('the nickname is checked as typed: 3 to 20 letters, numbers, underscores or spaces', () async {
      final c = container(_ProfileRepo(_me()));
      await pumpEventQueue();
      ctrl(c).setNickname('Aa');
      expect(ready(c).nicknameProblem, NicknameProblem.invalid);
      expect(ready(c).canSave, isFalse);
      ctrl(c).setNickname('Aarav!');
      expect(ready(c).nicknameProblem, NicknameProblem.invalid);
      ctrl(c).setNickname('A' * 21);
      expect(ready(c).nicknameProblem, NicknameProblem.invalid);
      ctrl(c).setNickname('आरव_K');
      expect(ready(c).nicknameProblem, isNull);
      expect(ready(c).canSave, isTrue);
      ctrl(c).setNickname('Aarav');
      expect(ready(c).dirty, isFalse, reason: 'typing it back is no change');
    });

    test('languages stay within the limits; an unknown state is ignored', () async {
      final c = container(_ProfileRepo(_me()));
      await pumpEventQueue();
      ctrl(c).toggleLanguage('hi');
      ctrl(c).toggleLanguage('en');
      expect(ready(c).languageCodes, isEmpty);
      expect(ready(c).canSave, isFalse, reason: 'at least one language');
      for (final code in ['hi', 'en', 'kn', 'ta', 'te', 'mr']) {
        ctrl(c).toggleLanguage(code);
      }
      expect(ready(c).languageCodes, ['hi', 'en', 'kn', 'ta', 'te'], reason: 'at most 5');
      ctrl(c).setStateCode('XX');
      expect(ready(c).stateCode, 'KA');
      ctrl(c).setStateCode('MH');
      expect(ready(c).stateCode, 'MH');
    });

    test('language toggles preserve unlisted saved languages and count them toward the limit', () async {
      final repo = _ProfileRepo(
        MyProfile.fromJson({
          ..._meJson(),
          'languages': ['en', 'mr'],
        }),
      );
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).setNickname('Aarav_K');
      expect(ready(c).change.toJson(), {'nickname': 'Aarav_K'});
      ctrl(c).toggleLanguage('mr');
      expect(ready(c).languageCodes, ['en', 'mr']);
      ctrl(c).toggleLanguage('kn');
      expect(ready(c).languageCodes, ['en', 'mr', 'kn']);
      ctrl(c).toggleLanguage('hi');
      ctrl(c).toggleLanguage('ta');
      ctrl(c).toggleLanguage('te');
      expect(ready(c).languageCodes, ['en', 'mr', 'kn', 'hi', 'ta']);
    });

    test('Save sends only the changed fields and takes the saved profile as the new base', () async {
      final repo = _ProfileRepo(_me());
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).setNickname('Aarav_K');
      ctrl(c).setStateCode('MH');
      repo.profile = MyProfile.fromJson({..._meJson(), 'nickname': 'Aarav_K', 'state': 'MH'});
      expect(await ctrl(c).save(), SaveOutcome.saved);
      expect(repo.changes, [
        {'nickname': 'Aarav_K', 'state': 'MH'},
      ]);
      expect(ready(c).dirty, isFalse);
      expect(ready(c).nickname, 'Aarav_K');
      expect(await ctrl(c).save(), isNull, reason: 'nothing left to save');
    });

    test('the nickname is compared and sent without the spaces around it', () async {
      final repo = _ProfileRepo(_me());
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).setNickname('  Aarav ');
      expect(ready(c).dirty, isFalse, reason: 'the saved nickname is Aarav');
      ctrl(c).setNickname('Aarav_K ');
      expect(await ctrl(c).save(), SaveOutcome.saved);
      expect(repo.changes, [
        {'nickname': 'Aarav_K'},
      ]);
    });

    test('a refused nickname shows on the field; another failure keeps the draft', () async {
      final repo = _ProfileRepo(_me())
        ..updateFailure = const ApiFailure(status: 422, code: MyProfileRepository.nicknameRejected, message: 'no');
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).setNickname('Aarav_K');
      expect(await ctrl(c).save(), SaveOutcome.invalid);
      expect(ready(c).nicknameProblem, NicknameProblem.rejected);
      expect(ready(c).saving, isFalse);

      repo.updateFailure = const NetworkFailure();
      ctrl(c).setNickname('Aarav_R');
      expect(await ctrl(c).save(), SaveOutcome.failed);
      expect(ready(c).nickname, 'Aarav_R');
      expect(ready(c).dirty, isTrue);
    });

    test('a ready upload replaces the avatar; a failed one goes back to the photo before', () async {
      final uploader = _Uploader();
      final repo = _ProfileRepo(_me());
      final c = container(repo, uploader: uploader);
      await pumpEventQueue();
      final jpeg = Uint8List.fromList([1, 2, 3]);
      expect(await ctrl(c).uploadPhoto(jpeg), isTrue);
      expect(ready(c).change.toJson(), {'avatar_upload_id': 'upl_1'});

      uploader.result = UploadState.rejected;
      expect(await ctrl(c).uploadPhoto(jpeg), isFalse);
      expect(ready(c).photo, isA<EditPhotoReady>());
      expect(ready(c).photoIssue, EditPhotoIssue.rejected);
      expect(ready(c).photoFailure, isNull);

      uploader.failure = const NetworkFailure();
      expect(await ctrl(c).uploadPhoto(jpeg), isFalse);
      expect(ready(c).photo, isA<EditPhotoReady>());
      expect(ready(c).photoFailure, same(uploader.failure));
      expect(ready(c).failedPhotoBytes, same(jpeg));
      expect(ready(c).photoIssue, isNull);
      uploader.failure = null;
      uploader.result = UploadState.ready;
      expect(await ctrl(c).retryPhoto(), isTrue);
      expect(ready(c).photoFailure, isNull);
      expect(ready(c).failedPhotoBytes, isNull);
    });

    test('removing a photo the account has sends a null upload id; with none it is no change', () async {
      final c = container(_ProfileRepo(MyProfile.fromJson({..._meJson(), 'avatar_url': 'https://x/a.jpg'})));
      await pumpEventQueue();
      ctrl(c).removePhoto();
      expect(ready(c).change.toJson(), {'avatar_upload_id': null});

      final c2 = container(_ProfileRepo(_me()));
      await pumpEventQueue();
      ctrl(c2).removePhoto();
      expect(ready(c2).dirty, isFalse);
    });

    test('previewing a character can return to the saved or newly uploaded personal photo', () async {
      final repo = _ProfileRepo(MyProfile.fromJson({..._meJson(), 'avatar_url': 'https://x/photo'}));
      final c = container(repo);
      await pumpEventQueue();
      ctrl(c).selectPreset(AvatarPalette.presets[2]);
      ctrl(c).restorePersonalPhoto();
      expect(ready(c).photo, isA<EditPhotoCurrent>());
      expect(ready(c).dirty, isFalse);
      await ctrl(c).uploadPhoto(Uint8List.fromList([1, 2]));
      ctrl(c).selectPreset(AvatarPalette.presets[3]);
      ctrl(c).restorePersonalPhoto();
      expect(ready(c).photo, isA<EditPhotoReady>());
      expect(ready(c).change.toJson(), {'avatar_upload_id': 'upl_1'});
    });
  });

  group('EditProfileScreen', () {
    List<Override> overrides(_ProfileRepo repo, {bool online = true, _OptionsApi? api}) => [
      myProfileRepositoryProvider.overrideWithValue(repo),
      profileApiProvider.overrideWithValue(api ?? _OptionsApi()),
      uploaderProvider.overrideWithValue(_Uploader()),
      shellRepositoryProvider.overrideWithValue(_ShellRepo()),
      onlineProvider.overrideWith((ref) => Stream.value(online)),
    ];

    /// 40 (a stub) with 40.1 pushed on top, as the app opens it.
    Future<GoRouter> pump(WidgetTester t, List<Override> o) async {
      final router = await _pumpApp(t, initial: '40', screens: {'40.1': () => const EditProfileScreen()}, overrides: o);
      unawaited(router.push('/screen/40.1'));
      await t.pumpAndSettle();
      return router;
    }

    Finder save() => find.byType(ProfileEditButton);
    bool saveEnabled(WidgetTester t) => t.widget<ProfileEditButton>(save()).canSave;

    testWidgets('an empty saved avatar shows the initial, not a falsely selected first character', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      final holder = find.byKey(const ValueKey('profile-avatar-holder'));
      expect(find.descendant(of: holder, matching: find.byType(Image)), findsNothing);
      expect(find.descendant(of: holder, matching: find.text('A')), findsOneWidget);
      expect(saveEnabled(t), isFalse);
    });

    testWidgets('swiping away from a personal photo and back restores it without other draft loss', (t) async {
      final repo = _ProfileRepo(
        MyProfile.fromJson({
          ..._meJson(),
          'avatar_url': 'https://api.test/v1/uploads/11111111-1111-4111-8111-111111111111/image',
        }),
      );
      await pump(t, [...overrides(repo), uploadsApiProvider.overrideWithValue(_AvatarApi())]);
      final carousel = find.byKey(const ValueKey('profile-avatar-presets'));
      final gesture = await t.startGesture(t.getCenter(carousel));
      await gesture.moveBy(const Offset(-45, 0));
      await t.pump();
      await gesture.moveBy(const Offset(-45, 0));
      await t.pump();
      await gesture.moveBy(const Offset(-55, 0));
      await gesture.up();
      await t.pumpAndSettle();
      expect(saveEnabled(t), isTrue);
      final back = await t.startGesture(t.getCenter(carousel));
      await back.moveBy(const Offset(45, 0));
      await t.pump();
      await back.moveBy(const Offset(45, 0));
      await t.pump();
      await back.moveBy(const Offset(55, 0));
      await back.up();
      await t.pumpAndSettle();
      expect(saveEnabled(t), isFalse);
      final holder = find.byKey(const ValueKey('profile-avatar-holder'));
      expect(find.descendant(of: holder, matching: find.byType(Image)), findsOneWidget);
      expect(repo.changes, isEmpty);
    });

    testWidgets('Remove photo clears a saved personal photo and sends an explicit null', (t) async {
      final repo = _ProfileRepo(
        MyProfile.fromJson({
          ..._meJson(),
          'avatar_url': 'https://api.test/v1/uploads/11111111-1111-4111-8111-111111111111/image',
        }),
      );
      await pump(t, [...overrides(repo), uploadsApiProvider.overrideWithValue(_AvatarApi())]);
      await t.tap(find.bySemanticsLabel('Change photo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove photo'));
      await t.pumpAndSettle();
      final holder = find.byKey(const ValueKey('profile-avatar-holder'));
      expect(find.descendant(of: holder, matching: find.byType(Image)), findsNothing);
      await t.tap(save());
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(repo.changes, [
        {'avatar_upload_id': null},
      ]);
    });

    testWidgets('successful save locks the toast window, blocks back and does not start unused account reads', (
      t,
    ) async {
      final repo = _ProfileRepo(_me());
      await pump(t, overrides(repo));
      final container = ProviderScope.containerOf(t.element(find.byType(EditProfileScreen)));
      expect(container.read(settingsProfileControllerProvider.exists), isFalse);
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      await t.tap(save());
      await t.pump();
      await t.pump();
      expect(find.text('Profile updated'), findsOneWidget);
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      final statePicker = t.widget<DilkiPickerField>(find.byType(DilkiPickerField));
      expect(statePicker.look, DilkiInputLook.disabled);
      expect(statePicker.onTap, isNull);
      expect(container.read(settingsProfileControllerProvider.exists), isFalse);
      expect(repo.loads, 1);
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.textContaining('screen 40'), findsOneWidget);
    });

    testWidgets('saving host languages refreshes an already mounted dashboard without creating one', (t) async {
      final dashboard = _Dashboard();
      final repo = _ProfileRepo(_me());
      await pump(t, [...overrides(repo), dashboardControllerProvider.overrideWith(() => dashboard)]);
      final container = ProviderScope.containerOf(t.element(find.byType(EditProfileScreen)));
      final subscription = container.listen(dashboardControllerProvider, (_, _) {});
      await t.tap(find.text('Kannada'));
      await t.pump();
      await t.tap(save());
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(dashboard.refreshes, 1);
      subscription.close();
    });

    testWidgets('a host editor opened as a root returns to host Profile after saving', (t) async {
      await _pumpApp(
        t,
        initial: '40.1',
        screens: {'40.1': () => const EditProfileScreen()},
        overrides: [
          ...overrides(_ProfileRepo(_me())),
          sessionProvider.overrideWith(() => _FixedSession(UserRole.host)),
        ],
      );
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      await t.tap(save());
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(find.textContaining('screen 26'), findsOneWidget);
    });

    testWidgets('only the header saves; locked labels sit above their fields and age is at the right', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      expect(find.byType(ProfileEditButton), findsOneWidget);
      expect(find.widgetWithText(DilkiButton, 'Save'), findsNothing);
      final dob = find.text('12 / 03 / 1998');
      final gender = find.text('Male');
      final dobField = find.ancestor(of: dob, matching: find.byType(Glass));
      final genderField = find.ancestor(of: gender, matching: find.byType(Glass));
      expect(dobField, findsOneWidget);
      expect(genderField, findsOneWidget);
      for (final field in [find.byType(DilkiTextInput), find.byType(DilkiPickerField), dobField, genderField]) {
        expect(t.getSize(field).height, closeTo(50.4, 0.01));
      }
      for (final label in ['Nickname', 'State', 'Date of birth', 'Gender', 'Languages you speak']) {
        expect(t.widget<Text>(find.text(label)).style!.fontSize, closeTo(15.4, 0.01));
      }
      expect(t.getRect(find.text('Date of birth')).bottom, lessThanOrEqualTo(t.getRect(dobField).top));
      expect(t.getRect(find.text('Gender')).bottom, lessThanOrEqualTo(t.getRect(genderField).top));
      expect(t.getRect(dobField).left, t.getRect(genderField).left);
      final age = find.textContaining(RegExp(r'^Age \d+$'));
      expect(t.getCenter(age).dx, greaterThan(t.getCenter(dobField).dx));
      expect(t.getRect(dobField).right - t.getRect(age).right, closeTo(58, 1));
      for (final name in ['Hindi', 'English', 'Kannada', 'Tamil', 'Telugu', 'Bengali']) {
        expect(find.text(name), findsOneWidget);
      }
      for (final name in ['Odia', 'Urdu', 'Punjabi', 'Gujarati', 'Malayalam', 'Marathi']) {
        expect(find.text(name), findsNothing);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('locked fields and the header save remain usable on a small phone with large text', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      t.view.physicalSize = const Size(320, 568);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      for (final (label, value) in [('Date of birth', '12 / 03 / 1998'), ('Gender', 'Male')]) {
        final field = find.ancestor(of: find.text(value), matching: find.byType(Glass));
        await t.ensureVisible(field);
        await t.pumpAndSettle();
        await t.pump();
        expect(t.getRect(find.text(label)).bottom, lessThanOrEqualTo(t.getRect(field).top));
        expect(t.takeException(), isNull);
      }
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      expect(saveEnabled(t), isTrue);
      expect(t.getRect(save()).bottom, lessThan(200));
    });

    for (final gender in ['MALE', 'FEMALE']) {
      testWidgets('$gender edit profile reuses the onboarding carousel and saves a preset on swipe', (t) async {
        final repo = _ProfileRepo(MyProfile.fromJson({..._meJson(), 'gender': gender}));
        await pump(t, overrides(repo));
        final picker = t.widget<ProfileAvatarPicker>(find.byType(ProfileAvatarPicker));
        expect(picker.gender, gender);
        expect(find.text('Change photo'), findsNothing);
        expect(find.byKey(const ValueKey('profile-avatar-presets')), findsOneWidget);
        expect(saveEnabled(t), isFalse);
        final gesture = await t.startGesture(t.getCenter(find.byKey(const ValueKey('profile-avatar-presets'))));
        await gesture.moveBy(const Offset(-45, 0));
        await t.pump();
        await gesture.moveBy(const Offset(-45, 0));
        await t.pump();
        await gesture.moveBy(const Offset(-55, 0));
        await gesture.up();
        await t.pumpAndSettle();
        expect(
          t.widget<PageView>(find.byType(PageView)).controller!.page,
          greaterThan(10000),
          reason: 'The carousel should settle on the next portrait',
        );
        final selected = t.widget<ProfileAvatarPicker>(find.byType(ProfileAvatarPicker)).selectedPresetId;
        expect(selected, isNotNull, reason: 'Settling a swipe must select its centered portrait');
        expect(saveEnabled(t), isTrue);
        expect(AvatarPalette.presets.singleWhere((preset) => preset.id == selected).gender, gender);
        await t.ensureVisible(save());
        await t.pumpAndSettle();
        await t.tap(save());
        await t.pumpAndSettle(const Duration(seconds: 2));
        expect(repo.changes, [
          {'avatar_preset_id': selected},
        ]);
      });
    }

    testWidgets('the pencil uses onboarding photo actions and gallery processing without the old sheet', (t) async {
      final repo = _ProfileRepo(MyProfile.fromJson({..._meJson(), 'avatar_preset_id': 'v1-male-01'}));
      final picker = _PhotoPicker();
      await pump(t, [
        ...overrides(repo),
        photoPickerProvider.overrideWithValue(picker),
        avatarEncoderProvider.overrideWithValue((bytes, rules) async => bytes),
      ]);
      await t.tap(find.bySemanticsLabel('Add photo'));
      await t.pumpAndSettle();
      expect(find.byType(AvatarChoiceSheet), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
      final l = lookupAppLocalizations(const Locale('en'));
      await t.tap(find.bySemanticsLabel(l.profileChoosePhoto));
      await t.pumpAndSettle();
      expect(picker.source, PhotoSource.gallery);
      expect(saveEnabled(t), isTrue);
      expect(t.widget<ProfileAvatarPicker>(find.byType(ProfileAvatarPicker)).selectedPresetId, isNull);
      await t.ensureVisible(save());
      await t.pumpAndSettle();
      await t.tap(save());
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(repo.changes, [
        {'avatar_upload_id': 'upl_1'},
      ]);
    });

    testWidgets('removing a pending personal photo restores the saved character without choosing preset 01', (t) async {
      final repo = _ProfileRepo(MyProfile.fromJson({..._meJson(), 'avatar_preset_id': 'v1-male-03'}));
      await pump(t, overrides(repo));
      final container = ProviderScope.containerOf(t.element(find.byType(EditProfileScreen)));
      await container
          .read(editProfileControllerProvider.notifier)
          .uploadPhoto(File('assets/avatars/v1-male-03.webp').readAsBytesSync());
      await t.pumpAndSettle();
      expect(saveEnabled(t), isTrue);
      await t.tap(find.bySemanticsLabel('Change photo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove photo'));
      await t.pumpAndSettle();
      expect(t.widget<ProfileAvatarPicker>(find.byType(ProfileAvatarPicker)).selectedPresetId, 'v1-male-03');
      expect(saveEnabled(t), isFalse);
      expect(repo.changes, isEmpty);
    });

    testWidgets('unavailable editing keeps fields visible without enabled mutation controls', (t) async {
      final repo = _ProfileRepo(_me())..supportsUpdate = false;
      await pump(t, overrides(repo));
      expect(find.text('Profile editing is not available yet.'), findsOneWidget);
      expect(find.text('Aarav'), findsOneWidget);
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(t.widget<DilkiPickerField>(find.byType(DilkiPickerField)).look, DilkiInputLook.disabled);
      expect(saveEnabled(t), isFalse);
      expect(repo.changes, isEmpty);
    });

    testWidgets('saved unlisted languages count toward the visible language selection limit', (t) async {
      final repo = _ProfileRepo(
        MyProfile.fromJson({
          ..._meJson(),
          'languages': ['en', 'mr', 'ml', 'gu', 'pa'],
        }),
      );
      await pump(t, overrides(repo));
      await t.ensureVisible(find.text('Hindi'));
      await t.pumpAndSettle();
      await t.tap(find.text('Hindi'));
      await t.pump();
      final container = ProviderScope.containerOf(t.element(find.byType(EditProfileScreen)));
      expect((container.read(editProfileControllerProvider) as EditProfileReady).languageCodes, [
        'en',
        'mr',
        'ml',
        'gu',
        'pa',
      ]);
      expect(saveEnabled(t), isFalse);
    });

    testWidgets('shows the account; Save turns on with a change, saves, toasts and goes back', (t) async {
      final repo = _ProfileRepo(_me());
      await pump(t, overrides(repo));
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('Karnataka'), findsOneWidget);
      expect(find.text('12 / 03 / 1998'), findsOneWidget);
      expect(find.text('Male'), findsOneWidget);
      expect(saveEnabled(t), isFalse);
      expect(find.byKey(ProfileEditButton.filledKey), findsNothing);

      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      expect(find.text('7/20'), findsOneWidget);
      expect(saveEnabled(t), isTrue);
      final surface = t.widget<DecoratedBox>(find.byKey(ProfileEditButton.filledKey));
      expect((surface.decoration as BoxDecoration).color, HostDashboardColors.blue);
      await t.tap(find.byKey(ProfileEditButton.filledKey));
      await t.pump();
      await t.pump();
      expect(repo.changes, [
        {'nickname': 'Aarav_K'},
      ]);
      expect(find.text('Profile updated'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(find.textContaining('screen 40'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('reverting a small edit restores the disabled pale Save check', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      expect(find.byKey(ProfileEditButton.filledKey), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'Aarav');
      await t.pump();
      expect(find.byKey(ProfileEditButton.filledKey), findsNothing);
      final action = t.widget<ProfileEditButton>(find.byType(ProfileEditButton));
      expect(action.saveMode, isTrue);
      expect(action.changed, isFalse);
      expect(action.canSave, isFalse);
      expect(saveEnabled(t), isFalse);
    });

    testWidgets('a short nickname shows the rule and keeps Save off', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.enterText(find.byType(EditableText), 'Aa');
      await t.pump();
      expect(find.text('Use 3 to 20 letters, numbers or underscores.'), findsOneWidget);
      expect(saveEnabled(t), isFalse);
    });

    testWidgets('a locked row explains itself with a toast', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.tap(find.text('12 / 03 / 1998'));
      await t.pump();
      expect(find.text("Date of birth can't be changed"), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text("Date of birth can't be changed"), findsNothing);
      await t.tap(find.text('Male'));
      await t.pump();
      expect(find.text("Gender can't be changed"), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets('the State field opens the picker and a pick changes the draft', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.tap(find.text('Karnataka'));
      await t.pumpAndSettle();
      expect(find.text('Choose your state'), findsOneWidget);
      expect(find.text('Karnataka'), findsNWidgets(2), reason: 'the list opens on the current state');
      // The focused search field blinks its caret: pump fixed steps instead of settling.
      await t.enterText(find.byType(EditableText).last, 'Maha');
      await t.pump();
      await t.tap(find.text('Maharashtra'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Maharashtra'), findsOneWidget);
      expect(saveEnabled(t), isTrue);
    });

    testWidgets('back with unsaved edits asks; Keep editing stays, Discard leaves', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await t.tap(find.text('Keep editing'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(find.text('Aarav_K'), findsOneWidget);

      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('back while a save is in flight does nothing; the save then closes the page', (t) async {
      final repo = _ProfileRepo(_me());
      await pump(t, overrides(repo));
      repo.gate = Completer<void>();
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      await t.tap(save());
      await t.pump();
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pump();
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      repo.gate!.complete();
      await t.pump();
      await t.pump();
      expect(find.text('Profile updated'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(repo.changes, [
        {'nickname': 'Aarav_K'},
      ]);
    });

    testWidgets('back without edits leaves at once', (t) async {
      await pump(t, overrides(_ProfileRepo(_me())));
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('a failed save keeps the form and says so', (t) async {
      final repo = _ProfileRepo(_me())..updateFailure = const NetworkFailure();
      await pump(t, overrides(repo));
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      await t.tap(save());
      await t.pump();
      await t.pump();
      expect(find.text("Changes not saved"), findsOneWidget);
      expect(find.text("We couldn’t reach Dilki. Please try again."), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets('a failed load offers Try again and Go back', (t) async {
      final repo = _ProfileRepo(_me())..loadFailure = const NetworkFailure();
      await pump(t, overrides(repo));
      expect(find.text("We couldn't load your profile."), findsOneWidget);
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Aarav'), findsOneWidget);

      repo.loadFailure = const NetworkFailure();
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('offline shows the banner and keeps Save off', (t) async {
      await pump(t, overrides(_ProfileRepo(_me()), online: false));
      expect(find.text("You're offline. Check your connection and try again."), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'Aarav_K');
      await t.pump();
      expect(saveEnabled(t), isFalse);
    });
  });

  group('Deletion contract', () {
    test('the scheduled date maps; a missing one is a ContractFailure', () {
      expect(DeletionScheduled.fromJson({'delete_at': '2026-11-04T12:00:00.000Z'}).deleteAt.isUtc, isTrue);
      expect(() => DeletionScheduled.fromJson(<String, Object?>{}), throwsA(isA<ContractFailure>()));
    });
  });

  group('DeletionController', () {
    var now = DateTime.utc(2026, 10, 21, 9);

    ProviderContainer container(_AccountApi api, _DeletionRepo repo) {
      now = DateTime.utc(2026, 10, 21, 9);
      final c = ProviderContainer(
        overrides: [
          accountApiProvider.overrideWithValue(api),
          deletionRepositoryProvider.overrideWithValue(repo),
          stepUpApiProvider(StepUpPurpose.accountDeletion).overrideWithValue(repo),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      c.listen(deletionControllerProvider, (_, _) {});
      return c;
    }

    DeletionReady ready(ProviderContainer c) => c.read(deletionControllerProvider) as DeletionReady;
    DeletionController ctrl(ProviderContainer c) => c.read(deletionControllerProvider.notifier);

    test('loads the details; Delete waits for the box; a failed load retries', () async {
      final api = _AccountApi()..failure = const NetworkFailure();
      final c = container(api, _DeletionRepo());
      await pumpEventQueue();
      expect(c.read(deletionControllerProvider), isA<DeletionFailed>());
      api.failure = null;
      await ctrl(c).load();
      expect(ready(c).details.diamondBalance, 1250);
      expect(ready(c).canDelete, isFalse);
      ctrl(c).setChecked(true);
      expect(ready(c).canDelete, isTrue);
    });

    test('a pending payout blocks deletion', () async {
      final repo = _DeletionRepo();
      final c = container(_AccountApi(pending: true), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      expect(ready(c).payoutPending, isTrue);
      expect(ready(c).canDelete, isFalse);
      expect(await ctrl(c).requestCode(), isNull);
      expect(repo.sends, 0);
    });

    test('unpaid host earnings stay visible without blocking deletion or inventing a pending withdrawal', () async {
      final repo = _DeletionRepo();
      final c = container(_AccountApi(unpaid: true), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      expect(ready(c).details.unpaidHostEarnings, '₹1.48');
      expect(ready(c).payoutPending, isFalse);
      expect(ready(c).earningsPending, isTrue);
      expect(ready(c).canDelete, isTrue);
      await ctrl(c).requestCode();
      expect(repo.sends, 1);
    });

    test('unpaid earnings arriving after OTP close the sheet onto the earnings warning', () async {
      final repo = _DeletionRepo()
        ..deleteFailure = const ApiFailure(status: 409, code: DeletionRepository.earningsUnpaid);
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();
      expect(await ctrl(c).confirm('482913'), isFalse);
      expect(ready(c).otp, isNull);
      expect(ready(c).earningsPending, isTrue);
      expect(ready(c).payoutPending, isFalse);
      expect(ready(c).canDelete, isFalse);
    });

    test('the code opens the sheet; a right code schedules the deletion', () async {
      final repo = _DeletionRepo();
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      expect(await ctrl(c).requestCode(), isNull);
      final otp = ready(c).otp!;
      expect(otp.challenge.codeLength, 6);
      expect(otp.resendAt, now.add(const Duration(seconds: 42)));
      expect(await ctrl(c).confirm('123'), isFalse, reason: 'too short');
      expect(await ctrl(c).confirm('482913'), isTrue);
      expect(repo.codes, ['482913']);
      expect(repo.tokens, ['tok-482913'], reason: 'the delete carries the step-up token, not the code');
      expect((c.read(deletionControllerProvider) as DeletionDone).deleteAt, DateTime.utc(2026, 11, 4, 12));
    });

    test('a failed send stays on the page and reports the failure', () async {
      final repo = _DeletionRepo()..sendFailure = const NetworkFailure();
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      expect(await ctrl(c).requestCode(), isA<NetworkFailure>());
      expect(ready(c).otp, isNull);
      expect(ready(c).sendingCode, isFalse);
    });

    test('wrong, expired and locked codes; typing clears a wrong code, not a lock', () async {
      final repo = _DeletionRepo();
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();

      repo.verifyFailure = const ApiFailure(status: 422, code: 'AUTH_OTP_INVALID', attemptsLeft: 4);
      expect(await ctrl(c).confirm('111111'), isFalse);
      expect(ready(c).otp!.problem, isA<DeletionOtpWrong>());
      ctrl(c).editCode();
      expect(ready(c).otp!.problem, isNull);

      repo.verifyFailure = const ApiFailure(status: 410, code: 'AUTH_OTP_EXPIRED');
      await ctrl(c).confirm('222222');
      expect(ready(c).otp!.problem, isA<DeletionOtpExpired>());

      repo.verifyFailure = const ApiFailure(status: 429, code: 'AUTH_OTP_LOCKED', retryAfter: Duration(seconds: 899));
      await ctrl(c).confirm('333333');
      expect(ready(c).otp!.lockedAt(now), isTrue);
      ctrl(c).editCode();
      expect(ready(c).otp!.problem, isA<DeletionOtpLocked>());
      expect(await ctrl(c).confirm('482913'), isFalse);
      expect(repo.codes, hasLength(3), reason: 'no request while locked');
      now = now.add(const Duration(seconds: 900));
      expect(ready(c).otp!.lockedAt(now), isFalse);
    });

    test('a payout the details did not list closes the sheet onto the warning', () async {
      final repo = _DeletionRepo()
        ..deleteFailure = const ApiFailure(status: 409, code: DeletionRepository.payoutPending);
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();
      expect(await ctrl(c).confirm('482913'), isFalse);
      expect(ready(c).otp, isNull);
      expect(ready(c).payoutPending, isTrue);
    });

    test('a code that passed is not asked again when only the delete call failed', () async {
      final repo = _DeletionRepo()..deleteFailure = const NetworkFailure();
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();
      expect(await ctrl(c).confirm('482913'), isFalse);
      expect(ready(c).otp!.problem, isA<DeletionOtpFailed>());
      repo.deleteFailure = null;
      expect(await ctrl(c).confirm('482913'), isTrue);
      expect(repo.codes, ['482913'], reason: 'the code is used once');
      expect(repo.tokens, ['tok-482913', 'tok-482913']);
    });

    test('a token refused by the delete (STEP_UP_INVALID) needs a new code', () async {
      final repo = _DeletionRepo()
        ..deleteFailure = const ApiFailure(status: 403, code: DeletionRepository.stepUpInvalid);
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();
      expect(await ctrl(c).confirm('482913'), isFalse);
      expect(ready(c).otp!.problem, isA<DeletionOtpExpired>());
      repo.deleteFailure = null;
      expect(await ctrl(c).confirm('482913'), isTrue);
      expect(repo.codes, hasLength(2), reason: 'verified again for a fresh token');
    });

    test('resend waits for the countdown, then sends a new code', () async {
      final repo = _DeletionRepo();
      final c = container(_AccountApi(), repo);
      await pumpEventQueue();
      ctrl(c).setChecked(true);
      await ctrl(c).requestCode();
      await ctrl(c).resend();
      expect(repo.sends, 1);
      now = now.add(const Duration(seconds: 43));
      await ctrl(c).resend();
      expect(repo.sends, 2);
      expect(ready(c).otp!.resendAt, now.add(const Duration(seconds: 42)));
    });
  });

  group('DeletionScreen', () {
    List<Override> overrides(
      _AccountApi api,
      _DeletionRepo repo, {
      bool online = true,
      Future<void> Function()? signOut,
    }) => [
      accountApiProvider.overrideWithValue(api),
      deletionRepositoryProvider.overrideWithValue(repo),
      stepUpApiProvider(StepUpPurpose.accountDeletion).overrideWithValue(repo),
      onlineProvider.overrideWith((ref) => Stream.value(online)),
      if (signOut != null) signOutProvider.overrideWithValue(signOut),
    ];

    Future<GoRouter> pump(WidgetTester t, List<Override> o) async {
      final router = await _pumpApp(t, initial: '40', screens: {'42': () => const DeletionScreen()}, overrides: o);
      unawaited(router.push('/screen/42'));
      await t.pumpAndSettle();
      return router;
    }

    Finder deleteButton() => find.widgetWithText(DilkiButton, 'Permanently Delete Account');
    bool enabled(WidgetTester t, Finder f) => t.widget<DilkiButton>(f).onPressed != null;

    testWidgets('tick, code, delete, Deleted with the date, OK signs out', (t) async {
      var signOuts = 0;
      final repo = _DeletionRepo();
      await pump(t, overrides(_AccountApi(), repo, signOut: () async => signOuts++));
      expect(find.text('Your balance of 1,250 diamonds will be forfeited. This cannot be refunded.'), findsOneWidget);
      expect(enabled(t, deleteButton()), isFalse);
      await t.tap(find.textContaining('I understand'));
      await t.pump();
      expect(enabled(t, deleteButton()), isTrue);
      await t.tap(deleteButton());
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Confirm deletion'), findsOneWidget);
      expect(find.text('Enter the 6-digit code we sent to +91 98765 43210.'), findsOneWidget);
      expect(find.text('Resend code in 0:42'), findsOneWidget);

      await t.enterText(find.byType(EditableText).last, '482913');
      await t.pump();
      await t.tap(find.widgetWithText(DilkiButton, 'Delete account'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(repo.codes, ['482913']);
      expect(find.text('Your account is scheduled\u00a0for deletion'), findsOneWidget);
      expect(find.textContaining('It will be deleted on 4 Nov 2026'), findsOneWidget);
      // The sheet closes itself once the account is scheduled.
      await t.pumpAndSettle();
      expect(find.text('Confirm deletion'), findsNothing);
      await t.tap(find.text('OK'));
      await t.pump();
      expect(signOuts, 1);
    });

    testWidgets('a wrong code shows the message and clears the boxes', (t) async {
      final repo = _DeletionRepo()
        ..verifyFailure = const ApiFailure(status: 422, code: 'AUTH_OTP_INVALID', attemptsLeft: 4);
      await pump(t, overrides(_AccountApi(), repo));
      await t.tap(find.textContaining('I understand'));
      await t.pump();
      await t.tap(deleteButton());
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.enterText(find.byType(EditableText).last, '111111');
      await t.pump();
      await t.tap(find.widgetWithText(DilkiButton, 'Delete account'));
      await t.pump();
      await t.pump();
      expect(find.text("That code isn't right. Try again."), findsOneWidget);
      expect(t.widget<EditableText>(find.byType(EditableText).last).controller.text, isEmpty);
      await t.tap(find.bySemanticsLabel('Close'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Confirm deletion'), findsNothing);
    });

    testWidgets('exhausted restores show a warning and require explicit irreversible-deletion acknowledgement', (
      t,
    ) async {
      await pump(t, overrides(_AccountApi(canRestore: false), _DeletionRepo()));
      expect(
        find.text(
          'You have used all three restores allowed in twelve months. You cannot restore this account after requesting deletion.',
        ),
        findsOneWidget,
      );
      expect(enabled(t, deleteButton()), isFalse);
      final acknowledgement = find.text('I understand that I cannot restore this account after requesting deletion.');
      await t.ensureVisible(acknowledgement);
      await t.tap(acknowledgement);
      await t.pump();
      expect(enabled(t, deleteButton()), isTrue);
    });

    testWidgets('unpaid earnings retain a settlement reference while deletion remains available', (t) async {
      await pump(t, overrides(_AccountApi(unpaid: true), _DeletionRepo()));
      expect(
        find.text('Unpaid host earnings remain payable after deletion. Financial records are kept for settlement.'),
        findsOneWidget,
      );
      expect(find.text('Save this account reference for settlement: ACCOUNT-REF-1'), findsOneWidget);
    });

    testWidgets('a pending payout shows the warning and keeps Delete off', (t) async {
      await pump(t, overrides(_AccountApi(pending: true), _DeletionRepo()));
      expect(
        find.text('You have a pending withdrawal of ₹ 1,400. Wait for it to finish before deleting.'),
        findsOneWidget,
      );
      await t.tap(find.textContaining('I understand'));
      await t.pump();
      expect(enabled(t, deleteButton()), isFalse);
    });

    testWidgets('a failed send shows a toast and stays', (t) async {
      final repo = _DeletionRepo()..sendFailure = const NetworkFailure();
      await pump(t, overrides(_AccountApi(), repo));
      await t.tap(find.textContaining('I understand'));
      await t.pump();
      await t.tap(deleteButton());
      await t.pump();
      expect(find.textContaining("We couldn’t reach Dilki. Please try again."), findsOneWidget);
      expect(find.text('Confirm deletion'), findsNothing);
      await t.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('Keep my account goes back; a failed load offers Try again', (t) async {
      final api = _AccountApi()..failure = const NetworkFailure();
      await pump(t, overrides(api, _DeletionRepo()));
      expect(find.text("We couldn't load your account details."), findsOneWidget);
      api.failure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      await t.tap(find.text('Keep my account'));
      await t.pumpAndSettle();
      expect(find.byType(DeletionScreen), findsNothing);
    });

    testWidgets('offline shows the banner and keeps Delete off', (t) async {
      await pump(t, overrides(_AccountApi(), _DeletionRepo(), online: false));
      expect(find.text("You're offline. Check your connection and try again."), findsOneWidget);
      await t.tap(find.textContaining('I understand'));
      await t.pump();
      expect(enabled(t, deleteButton()), isFalse);
    });
  });
}
