import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/onboarding/gender/data/gender_api.dart';
import 'package:dilki_mobile/features/onboarding/gender/gender_controller.dart';
import 'package:dilki_mobile/features/onboarding/gender/gender_screen.dart';
import 'package:dilki_mobile/features/onboarding/permissions/data/permissions_api.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_controller.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_primer_screen.dart';
import 'package:dilki_mobile/features/onboarding/role/data/role_api.dart';
import 'package:dilki_mobile/features/onboarding/role/role_controller.dart';
import 'package:dilki_mobile/features/onboarding/role/role_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _FakeGenderApi extends Mock implements GenderApi {}

class _FakeAuthApi extends Mock implements AuthRepository {}

class _FakeRoleApi extends Mock implements RoleApi {}

class _FakePermissionsApi extends Mock implements PermissionsApi {}

/// The device's permission answers, scripted per permission; records every call.
class _FakeDevice implements DevicePermissions {
  _FakeDevice({this.requests = const {}, this.statuses = const {}});

  final Map<AppPermission, PermissionAnswer> requests;
  final Map<AppPermission, PermissionAnswer> statuses;
  final log = <String>[];

  @override
  Future<PermissionAnswer> request(AppPermission permission) async {
    log.add('request ${permission.name}');
    return requests[permission]!;
  }

  @override
  Future<PermissionAnswer> status(AppPermission permission) async {
    log.add('status ${permission.name}');
    return statuses[permission]!;
  }

  @override
  Future<void> openSettings() async => log.add('settings');
}

/// A Dio adapter that answers every request with [status] and the JSON [body].
class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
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

Dio _dio(_Server server) => Dio(BaseOptions(baseUrl: 'http://mock.test/v1'))..httpClientAdapter = server;

// Fixtures: sample data for the tests only.
SessionInfo _session(OnboardingStep step) => SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: step,
  legalAcceptanceRequired: false,
  strikePending: false,
);
const _sessionJson = {
  'status': 'ACTIVE',
  'role': 'USER',
  'onboarding_step': 'ROLE',
  'legal_acceptance_required': false,
  'strike_pending': false,
};

ProviderContainer _container({
  SessionInfo? session,
  GenderApi? gender,
  AuthRepository? auth,
  RoleApi? role,
  PermissionsApi? permissions,
  DevicePermissions? device,
}) {
  final c = ProviderContainer(
    overrides: [
      onlineProvider.overrideWith((ref) => Stream.value(true)),
      if (gender != null) genderApiProvider.overrideWithValue(gender),
      if (auth != null) authRepositoryProvider.overrideWithValue(auth),
      if (role != null) roleApiProvider.overrideWithValue(role),
      if (permissions != null) permissionsApiProvider.overrideWithValue(permissions),
      if (device != null) devicePermissionsProvider.overrideWithValue(device),
    ],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  if (session != null) c.read(sessionProvider.notifier).set(session);
  return c;
}

/// The app's screens 04, 05 and 12 under a router; any other ID shows its name.
Future<void> _pumpApp(WidgetTester t, ProviderContainer c, String start) async {
  t.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: '/screen/$start',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (context, state) => switch (state.pathParameters['id']!) {
          '04' => const GenderScreen(),
          '05' => const RoleScreen(),
          '12' => const PermissionsPrimerScreen(),
          final id => Text('screen $id'),
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(Gender.female);
    registerFallbackValue(IntendedRole.user);
    registerFallbackValue(<AppPermission>{});
  });

  group('onboarding API', () {
    test('POST /users/gender sends FEMALE or MALE and reads the next session', () async {
      final server = _Server(200, {'session': _sessionJson});
      final session = await GenderApi(_dio(server)).save(Gender.female);
      expect(
        [server.last!.method, server.last!.path, server.last!.data],
        [
          'POST',
          '/users/gender',
          {'gender': 'FEMALE'},
        ],
      );
      expect(session.onboardingStep, OnboardingStep.role);
      expect(server.last!.extra['auth'], isTrue);
      await expectLater(GenderApi(_dio(_Server(200, {}))).save(Gender.male), throwsA(isA<ContractFailure>()));
    });
    test('GET /users/me: the saved gender, null before it is saved, a contract error otherwise', () async {
      Future<Gender?> saved(Object body) => GenderApi(_dio(_Server(200, body))).savedGender();
      expect(await saved({'gender': 'MALE'}), Gender.male);
      expect(await saved({'gender': null}), isNull);
      await expectLater(saved({}), throwsA(isA<ContractFailure>()));
      await expectLater(saved({'gender': 'OTHER'}), throwsA(isA<ContractFailure>()));
    });
    test('POST /users/role sends USER or HOST', () async {
      final server = _Server(200, {'session': _sessionJson});
      await RoleApi(_dio(server)).save(IntendedRole.host);
      expect(
        [server.last!.path, server.last!.data],
        [
          '/users/role',
          {'role': 'HOST'},
        ],
      );
    });
    test('POST /users/permissions sends one flag per permission', () async {
      final server = _Server(200, {'session': _sessionJson});
      await PermissionsApi(_dio(server)).save({AppPermission.camera, AppPermission.notifications});
      expect(
        [server.last!.path, server.last!.data],
        [
          '/users/permissions',
          {'camera': true, 'microphone': false, 'notifications': true},
        ],
      );
    });
    test('an error envelope is an ApiFailure with its code', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'Something went wrong.'},
      });
      await expectLater(
        RoleApi(_dio(server)).save(IntendedRole.user),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'SERVER_ERROR')),
      );
    });
  });

  group('04 Gender', () {
    GenderController ctrl(ProviderContainer c) {
      c.listen(genderControllerProvider, (_, _) {});
      return c.read(genderControllerProvider.notifier);
    }

    GenderState state(ProviderContainer c) => c.read(genderControllerProvider);

    test('a new account picks a card, then saves it and gets the next session', () async {
      final api = _FakeGenderApi();
      final pending = Completer<SessionInfo>();
      when(() => api.save(Gender.female)).thenAnswer((_) => pending.future);
      final c = _container(session: _session(OnboardingStep.gender), gender: api);
      expect(ctrl(c).state.canContinue, isFalse);
      ctrl(c)
        ..select(Gender.male)
        ..select(Gender.female);
      expect([state(c).selected, state(c).locked, state(c).canContinue], [Gender.female, false, true]);
      final saving = ctrl(c).save();
      expect(state(c).busy, isTrue, reason: 'Saving');
      pending.complete(_session(OnboardingStep.role));
      expect((await saving)?.onboardingStep, OnboardingStep.role);
      expect(state(c).busy, isFalse);
      expect(state(c).locked, isTrue, reason: 'a successful confirmation cannot be submitted again');
      verifyNever(api.savedGender);
    });
    test('a failed save keeps the choice and shows the error until the next pick', () async {
      final api = _FakeGenderApi();
      when(() => api.save(any())).thenThrow(const ApiFailure(status: 500, code: 'SERVER_ERROR'));
      final c = _container(session: _session(OnboardingStep.gender), gender: api);
      ctrl(c).select(Gender.male);
      expect(await ctrl(c).save(), isNull);
      expect([state(c).selected, state(c).failed, state(c).canContinue], [Gender.male, true, true]);
      ctrl(c).select(Gender.female);
      expect(state(c).failed, isFalse);
    });
    test('back on 04 after the gender is saved: it is loaded and locked, Continue does not save again', () async {
      final api = _FakeGenderApi();
      when(api.savedGender).thenAnswer((_) async => Gender.female);
      final auth = _FakeAuthApi();
      when(auth.getSession).thenAnswer((_) async => _session(OnboardingStep.role));
      final c = _container(session: _session(OnboardingStep.role), gender: api, auth: auth);
      ctrl(c);
      expect([state(c).locked, state(c).busy, state(c).selected], [true, true, null]);
      await pumpEventQueue();
      expect([state(c).locked, state(c).busy, state(c).selected], [true, false, Gender.female]);
      ctrl(c).select(Gender.male);
      expect(state(c).selected, Gender.female, reason: 'the saved gender cannot change');
      expect(await ctrl(c).save(), isNull);
      expect((await ctrl(c).resume())?.onboardingStep, OnboardingStep.role);
      verifyNever(() => api.save(any()));
    });

    test('a confirmation on another device reloads the stored gender and locks both cards', () async {
      final api = _FakeGenderApi();
      when(() => api.save(Gender.male)).thenThrow(const ApiFailure(status: 409, code: 'USER_GENDER_LOCKED'));
      when(api.savedGender).thenAnswer((_) async => Gender.female);
      final auth = _FakeAuthApi();
      when(auth.getSession).thenAnswer((_) async => _session(OnboardingStep.role));
      final c = _container(session: _session(OnboardingStep.gender), gender: api, auth: auth);
      ctrl(c).select(Gender.male);
      expect(await ctrl(c).save(), isNull);
      expect([state(c).selected, state(c).locked, state(c).failed], [Gender.female, true, false]);
      ctrl(c).select(Gender.male);
      expect(state(c).selected, Gender.female);
      expect(screenForSession((await ctrl(c).resume())!), '05');
      verify(() => api.save(Gender.male)).called(1);
      verifyNever(() => api.save(Gender.female));
    });

    test('a gender conflict with an offline read stays locked without guessing a value', () async {
      final api = _FakeGenderApi();
      when(() => api.save(Gender.male)).thenThrow(const ApiFailure(status: 409, code: 'USER_GENDER_LOCKED'));
      when(api.savedGender).thenThrow(const NetworkFailure());
      final c = _container(session: _session(OnboardingStep.gender), gender: api);
      ctrl(c).select(Gender.male);
      expect(await ctrl(c).save(), isNull);
      expect([state(c).selected, state(c).locked, state(c).failed], [null, true, true]);
      ctrl(c).select(Gender.female);
      expect(state(c).selected, isNull);
    });

    test('new legal terms redirect through the server session without confirming gender', () async {
      final api = _FakeGenderApi();
      when(() => api.save(Gender.female)).thenThrow(const ApiFailure(status: 403, code: 'LEGAL_ACCEPTANCE_REQUIRED'));
      final auth = _FakeAuthApi();
      when(auth.getSession).thenAnswer(
        (_) async => const SessionInfo(
          status: AccountStatus.active,
          role: UserRole.user,
          onboardingStep: OnboardingStep.gender,
          legalAcceptanceRequired: true,
          strikePending: false,
        ),
      );
      final c = _container(session: _session(OnboardingStep.gender), gender: api, auth: auth);
      ctrl(c).select(Gender.female);
      final session = await ctrl(c).save();
      expect(screenForSession(session!), '68');
      expect(state(c).locked, isFalse);
      verifyNever(api.savedGender);
    });

    test('male confirmation opens profile and female confirmation opens role selection', () async {
      for (final entry in [(Gender.male, OnboardingStep.profile, '06'), (Gender.female, OnboardingStep.role, '05')]) {
        final api = _FakeGenderApi();
        when(() => api.save(entry.$1)).thenAnswer((_) async => _session(entry.$2));
        final c = _container(session: _session(OnboardingStep.gender), gender: api);
        ctrl(c).select(entry.$1);
        expect(screenForSession((await ctrl(c).save())!), entry.$3);
      }
    });

    test('disposing the screen during save never reloads a conflict into a dead provider', () async {
      final api = _FakeGenderApi();
      final pending = Completer<SessionInfo>();
      when(() => api.save(Gender.male)).thenAnswer((_) => pending.future);
      final c = ProviderContainer(overrides: [genderApiProvider.overrideWithValue(api)]);
      c.read(sessionProvider.notifier).set(_session(OnboardingStep.gender));
      final subscription = c.listen(genderControllerProvider, (_, _) {});
      final controller = c.read(genderControllerProvider.notifier)..select(Gender.male);
      final saving = controller.save();
      subscription.close();
      c.dispose();
      pending.completeError(const ApiFailure(status: 409, code: 'USER_GENDER_LOCKED'));
      expect(await saving, isNull);
      verifyNever(api.savedGender);
    });
    test('the saved gender failing to load shows the error; Continue still goes on', () async {
      final api = _FakeGenderApi();
      when(api.savedGender).thenThrow(const NetworkFailure());
      final c = _container(session: _session(OnboardingStep.profile), gender: api);
      ctrl(c);
      await pumpEventQueue();
      expect([state(c).locked, state(c).failed, state(c).selected, state(c).canContinue], [true, true, null, true]);
    });
    test('the server has no gender yet: the cards are open', () async {
      final api = _FakeGenderApi();
      when(api.savedGender).thenAnswer((_) async => null);
      final c = _container(gender: api);
      ctrl(c);
      await pumpEventQueue();
      expect([state(c).locked, state(c).busy, state(c).selected], [false, false, null]);
    });
  });

  group('05 Role Select', () {
    RoleController ctrl(ProviderContainer c) {
      c.listen(roleControllerProvider, (_, _) {});
      return c.read(roleControllerProvider.notifier);
    }

    RoleState state(ProviderContainer c) => c.read(roleControllerProvider);

    test('Continue saves the picked role; a failure keeps it and shows the error', () async {
      final api = _FakeRoleApi();
      when(() => api.save(IntendedRole.host)).thenThrow(const NetworkFailure());
      final c = _container(role: api);
      expect(ctrl(c).state.canContinue, isFalse);
      ctrl(c).select(IntendedRole.host);
      expect(await ctrl(c).save(), isNull);
      expect([state(c).selected, state(c).failed, state(c).saving], [IntendedRole.host, true, false]);
      when(() => api.save(IntendedRole.user)).thenAnswer((_) async => _session(OnboardingStep.profile));
      ctrl(c).select(IntendedRole.user);
      expect(state(c).failed, isFalse);
      expect((await ctrl(c).save())?.onboardingStep, OnboardingStep.profile);
    });
  });

  group('12 Permissions Primer', () {
    PermissionsController ctrl(ProviderContainer c) {
      c.listen(permissionsControllerProvider, (_, _) {});
      return c.read(permissionsControllerProvider.notifier);
    }

    PermissionsState state(ProviderContainer c) => c.read(permissionsControllerProvider);

    Set<AppPermission> sent(_FakePermissionsApi api) =>
        verify(() => api.save(captureAny())).captured.single as Set<AppPermission>;

    _FakePermissionsApi okApi() {
      final api = _FakePermissionsApi();
      when(() => api.save(any())).thenAnswer((_) async => _session(OnboardingStep.done));
      return api;
    }

    test('Grant asks for camera, microphone and notifications in turn, then reports the answers', () async {
      final device = _FakeDevice(
        requests: {
          AppPermission.camera: PermissionAnswer.granted,
          AppPermission.microphone: PermissionAnswer.denied,
          AppPermission.notifications: PermissionAnswer.granted,
        },
      );
      final api = okApi();
      final c = _container(permissions: api, device: device);
      final blocked = <AppPermission>[];
      final next = await ctrl(c).grant(
        onBlocked: (p) async {
          blocked.add(p);
          return false;
        },
      );
      expect(next?.onboardingStep, OnboardingStep.done);
      expect(device.log, ['request camera', 'request microphone', 'request notifications']);
      expect(blocked, isEmpty);
      expect(sent(api), {AppPermission.camera, AppPermission.notifications});
    });
    test('a permanently denied permission shows its dialog; Open Settings reads it again', () async {
      final device = _FakeDevice(
        requests: {
          AppPermission.camera: PermissionAnswer.blocked,
          AppPermission.microphone: PermissionAnswer.blocked,
          AppPermission.notifications: PermissionAnswer.granted,
        },
        statuses: {AppPermission.camera: PermissionAnswer.granted},
      );
      final api = okApi();
      final c = _container(permissions: api, device: device);
      final asked = <AppPermission>[];
      await ctrl(c).grant(
        onBlocked: (p) async {
          asked.add(p);
          return p == AppPermission.camera;
        },
      );
      expect(asked, [AppPermission.camera, AppPermission.microphone]);
      expect(device.log, [
        'request camera',
        'settings',
        'status camera',
        'request microphone',
        'request notifications',
      ]);
      expect(sent(api), {AppPermission.camera, AppPermission.notifications});
    });
    test('Not now asks for nothing and reports what is already granted', () async {
      final device = _FakeDevice(
        statuses: {
          AppPermission.camera: PermissionAnswer.granted,
          AppPermission.microphone: PermissionAnswer.denied,
          AppPermission.notifications: PermissionAnswer.blocked,
        },
      );
      final api = okApi();
      final c = _container(permissions: api, device: device);
      expect((await ctrl(c).notNow())?.onboardingStep, OnboardingStep.done);
      expect(device.log, ['status camera', 'status microphone', 'status notifications']);
      expect(sent(api), {AppPermission.camera});
    });
    test('the button shows the spinner while reporting; a failed report says why and can be retried', () async {
      final device = _FakeDevice(statuses: {for (final p in AppPermission.values) p: PermissionAnswer.denied});
      final api = _FakePermissionsApi();
      final pending = Completer<SessionInfo>();
      when(() => api.save(any())).thenAnswer((_) => pending.future);
      final c = _container(permissions: api, device: device);
      final first = ctrl(c).notNow();
      await pumpEventQueue();
      expect(state(c).sending, PermissionsChoice.notNow);
      expect(await ctrl(c).grant(onBlocked: (_) async => false), isNull, reason: 'one flow at a time');
      pending.completeError(const NetworkFailure());
      expect(await first, isNull);
      expect(state(c).failure, PermissionsFailure.offline);
      when(() => api.save(any())).thenThrow(const ApiFailure(status: 500, code: 'SERVER_ERROR'));
      expect(await ctrl(c).notNow(), isNull);
      expect(state(c).failure, PermissionsFailure.error);
      expect(state(c).busy, isFalse);
    });
  });

  group('screens', () {
    testWidgets('04: Continue asks to confirm; the scrim does not close it; Confirm saves and opens the next screen', (
      t,
    ) async {
      final api = _FakeGenderApi();
      when(() => api.save(Gender.female)).thenAnswer((_) async => _session(OnboardingStep.role));
      final c = _container(session: _session(OnboardingStep.gender), gender: api);
      await _pumpApp(t, c, '04');
      await t.tap(find.text(en.genderFemale));
      await t.pump();
      await t.tap(find.text(en.genderContinue));
      await t.pumpAndSettle();
      expect(find.text(en.genderConfirmFemale), findsOneWidget);
      await t.tapAt(const Offset(195, 60));
      await t.pumpAndSettle();
      expect(find.text(en.genderConfirmFemale), findsOneWidget, reason: 'a scrim tap does not dismiss');
      await t.tap(find.text(en.genderGoBack));
      await t.pumpAndSettle();
      expect(find.text(en.genderConfirmFemale), findsNothing);
      await t.tap(find.text(en.genderContinue));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text(en.genderConfirmFemale), findsNothing, reason: 'system back closes it like Go back');
      verifyNever(() => api.save(any()));
      await t.tap(find.text(en.genderContinue));
      await t.pumpAndSettle();
      await t.tap(find.text(en.genderConfirm));
      await t.pumpAndSettle();
      verify(() => api.save(Gender.female)).called(1);
      expect(find.byType(RoleScreen), findsOneWidget, reason: 'the session says ROLE');
    });
    testWidgets('04: a cross-device confirmation shows the stored gender and the existing lock notice', (t) async {
      final gender = _FakeGenderApi();
      when(() => gender.save(Gender.male)).thenThrow(const ApiFailure(status: 409, code: 'USER_GENDER_LOCKED'));
      when(gender.savedGender).thenAnswer((_) async => Gender.female);
      final c = _container(session: _session(OnboardingStep.gender), gender: gender);
      await _pumpApp(t, c, '04');
      await t.tap(find.text(en.genderMale));
      await t.pump();
      await t.tap(find.text(en.genderContinue));
      await t.pumpAndSettle();
      await t.tap(find.text(en.genderConfirm));
      await t.pumpAndSettle();
      expect(find.text(en.genderLocked), findsOneWidget);
      expect(c.read(genderControllerProvider).selected, Gender.female);
      expect(c.read(genderControllerProvider).locked, isTrue);
      await t.tap(find.text(en.genderMale));
      expect(c.read(genderControllerProvider).selected, Gender.female);
      verify(() => gender.save(Gender.male)).called(1);
    });

    testWidgets('05: Back opens 04 locked on the saved gender; its Continue goes on by the session', (t) async {
      final gender = _FakeGenderApi();
      when(gender.savedGender).thenAnswer((_) async => Gender.female);
      final auth = _FakeAuthApi();
      when(auth.getSession).thenAnswer((_) async => _session(OnboardingStep.role));
      final c = _container(session: _session(OnboardingStep.role), gender: gender, auth: auth);
      await _pumpApp(t, c, '05');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text(en.genderLocked), findsOneWidget);
      await t.tap(find.text(en.genderMale));
      await t.tap(find.text(en.genderContinue));
      await t.pumpAndSettle();
      expect(find.text(en.genderConfirmMale), findsNothing, reason: 'no confirm dialog when locked');
      expect(find.byType(RoleScreen), findsOneWidget, reason: 'the session says ROLE');
      verifyNever(() => gender.save(any()));
    });
    testWidgets('05: Continue saves the role and opens the screen of the session', (t) async {
      final role = _FakeRoleApi();
      when(() => role.save(IntendedRole.host)).thenAnswer((_) async => _session(OnboardingStep.profile));
      final c = _container(session: _session(OnboardingStep.role), role: role);
      await _pumpApp(t, c, '05');
      await t.tap(find.text(en.roleHost));
      await t.pump();
      await t.tap(find.text(en.roleContinue));
      await t.pumpAndSettle();
      expect(find.text('screen 06'), findsOneWidget);
    });
    testWidgets('12: a blocked permission shows its dialog (not closed by the scrim); then the next screen', (t) async {
      final device = _FakeDevice(
        requests: {
          AppPermission.camera: PermissionAnswer.blocked,
          AppPermission.microphone: PermissionAnswer.granted,
          AppPermission.notifications: PermissionAnswer.granted,
        },
      );
      final api = _FakePermissionsApi();
      when(() => api.save(any())).thenAnswer((_) async => _session(OnboardingStep.done));
      final c = _container(session: _session(OnboardingStep.permissions), permissions: api, device: device);
      await _pumpApp(t, c, '12');
      await t.tap(find.text(en.permissionsGrant));
      await t.pumpAndSettle();
      expect(find.text(en.permissionsCameraOffTitle), findsOneWidget);
      await t.tapAt(const Offset(195, 60));
      await t.pumpAndSettle();
      expect(find.text(en.permissionsCameraOffTitle), findsOneWidget, reason: 'a scrim tap does not dismiss');
      await t.tap(find.text(en.permissionsNotNow).last);
      await t.pumpAndSettle();
      expect(device.log, isNot(contains('settings')));
      expect(find.text('screen 13'), findsOneWidget);
    });
  });
}
