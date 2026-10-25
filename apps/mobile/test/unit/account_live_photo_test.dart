import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/config/remote_config.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/core/storage/secure_store.dart';
import 'package:frndu_mobile/features/account/restore/account_actions.dart';
import 'package:frndu_mobile/features/account/restore/account_restore_controller.dart';
import 'package:frndu_mobile/features/account/restore/data/account_api.dart';
import 'package:frndu_mobile/features/account/restore/data/account_deletion.dart';
import 'package:frndu_mobile/features/account/underage/underage_blocked_screen.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/live_camera.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/data/live_photo_api.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/live_photo_controller.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/live_photo_screen.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/data/uploads_api.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../support/frame_harness.dart';

class _FakeAccountApi extends Mock implements AccountApi {}

class _FakeLivePhotoApi extends Mock implements LivePhotoApi {}

class _FakeUploader extends Mock implements LivePhotoUploader {}

class _FakeUploads extends Mock implements UploadsApi {}

/// A camera that "sees" whatever the test pushes to [faces].
class _FakeCamera implements LiveCamera {
  // ignore: close_sinks, the fake lives for one test and the controller holds no resources.
  final presence = StreamController<FacePresence>.broadcast();
  bool opened = false;
  int closes = 0;
  bool failOpen = false;

  @override
  Future<void> open() async {
    if (failOpen) throw StateError('no camera');
    opened = true;
  }

  @override
  Widget buildPreview() => const SizedBox.shrink();

  @override
  Future<List<int>> capture() async => [0xff, 0xd8, 0xff, 0xd9];

  @override
  Future<void> close() async {
    opened = false;
    closes++;
  }

  @override
  Stream<FacePresence> get faces => presence.stream;
}

class _FakePermission implements CameraPermission {
  _FakePermission(this.next);

  CameraAccess next;
  int settingsOpened = 0;

  @override
  Future<CameraAccess> request() async => next;

  @override
  Future<CameraAccess> status() async => next;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// Answers every request with [respond] and records it.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];
  final bodies = <List<int>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        body.addAll(chunk);
      }
    }
    bodies.add(body);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

// Fixtures: sample data for the tests only.
const _nextSession = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.permissions,
  legalAcceptanceRequired: false,
  strikePending: false,
);
const _sessionJson = {
  'status': 'ACTIVE',
  'role': 'USER',
  'onboarding_step': 'PERMISSIONS',
  'legal_acceptance_required': false,
  'strike_pending': false,
};
const _deletionJson = {
  'delete_at': '2026-10-21T12:00:00Z',
  'days_left': 12,
  'diamond_balance': 1250,
  'approved_host': false,
  'pending_withdrawals': null,
  'can_restore': true,
};
final _deletion = AccountDeletion.fromJson(_deletionJson);
final _jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
const _ready = UploadStatus(uploadId: 'upl_1', state: UploadState.ready);

RemoteConfig _config({Map<String, String> links = const {}}) => RemoteConfig(
  minSupportedVersion: '1.0.0',
  maintenance: const Maintenance(active: false),
  features: const {'live_photo': true},
  otpLength: 6,
  links: links,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => registerFallbackValue(Uint8List(0)));

  group('03A deletion details (GET /account/deletion)', () {
    test('reads every field; the pending amount is the server display string', () {
      final d = AccountDeletion.fromJson({
        ..._deletionJson,
        'approved_host': true,
        'pending_withdrawals': {'amount': 1400, 'currency': 'INR', 'display': '₹ 1,400'},
      });
      expect(d.deleteAt, DateTime.utc(2026, 10, 21, 12));
      expect(
        [d.daysLeft, d.diamondBalance, d.approvedHost, d.pendingWithdrawals, d.canRestore],
        [12, 1250, true, '₹ 1,400', true],
      );
      expect(_deletion.pendingWithdrawals, isNull, reason: 'null means nothing pending');
    });

    test('missing or invalid fields are a ContractFailure, never a default', () {
      Map<String, Object?> without(String key) => Map.of(_deletionJson)..remove(key);
      for (final key in _deletionJson.keys) {
        expect(() => AccountDeletion.fromJson(without(key)), throwsA(isA<ContractFailure>()), reason: key);
      }
      expect(() => AccountDeletion.fromJson({..._deletionJson, 'days_left': 0}), throwsA(isA<ContractFailure>()));
      expect(
        () => AccountDeletion.fromJson({
          ..._deletionJson,
          'pending_withdrawals': {'amount': 1400},
        }),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('AccountApi: GET /account/deletion and POST /account/restore with the next session', () async {
      final adapter = _Adapter(
        (o) => o.path.endsWith('/account/deletion') ? _json(_deletionJson) : _json({'session': _sessionJson}),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test/v1'))..httpClientAdapter = adapter;
      final api = AccountApi(dio);
      expect((await api.getDeletion()).daysLeft, 12);
      expect((await api.restore()).onboardingStep, OnboardingStep.permissions);
      expect(adapter.requests.map((r) => '${r.method} ${r.uri.path}'), [
        'GET /v1/account/deletion',
        'POST /v1/account/restore',
      ]);
    });
  });

  group('03A controller', () {
    ProviderContainer container(_FakeAccountApi api) {
      final c = ProviderContainer(overrides: [accountApiProvider.overrideWithValue(api)], retry: (_, _) => null);
      addTearDown(c.dispose);
      c.listen(accountRestoreControllerProvider, (_, _) {});
      return c;
    }

    AccountRestoreController ctrl(ProviderContainer c) => c.read(accountRestoreControllerProvider.notifier);
    AccountRestoreState state(ProviderContainer c) => c.read(accountRestoreControllerProvider);

    test('loads the details; no restores left shows the limit and disables Restore', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer((_) async => _deletion);
      final c = container(api);
      expect(state(c).loading, isTrue);
      expect(ctrl(c).canRestore(online: true), isFalse, reason: 'nothing to restore before the details');
      await ctrl(c).load();
      expect(state(c).deletion, same(_deletion));
      expect(ctrl(c).canRestore(online: true), isTrue);
      expect(ctrl(c).canRestore(online: false), isFalse, reason: 'Offline disables Restore');

      when(api.getDeletion).thenAnswer((_) async => AccountDeletion.fromJson({..._deletionJson, 'can_restore': false}));
      await ctrl(c).load();
      expect(state(c).limitReached, isTrue);
      expect(ctrl(c).canRestore(online: true), isFalse);
    });

    test('a failed load is the Error state; Restore still works', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenThrow(const ContractFailure('"days_left" must be an integer'));
      final c = container(api);
      await ctrl(c).load();
      expect([state(c).failed, state(c).loading, state(c).deletion], [true, false, null]);
      expect(ctrl(c).canRestore(online: true), isTrue);
    });

    test('restore returns the next session; the limit and other failures map to their states', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer((_) async => _deletion);
      final c = container(api);
      await ctrl(c).load();

      when(api.restore).thenAnswer((_) async => _nextSession);
      expect(await ctrl(c).restore(online: true), same(_nextSession));
      expect(state(c).restoring, isFalse);

      when(api.restore).thenThrow(const NetworkFailure());
      expect(await ctrl(c).restore(online: true), isNull);
      expect(state(c).failed, isTrue);

      when(api.restore).thenThrow(const ApiFailure(status: 403, code: AccountApi.restoreLimitCode));
      expect(await ctrl(c).restore(online: true), isNull);
      expect([state(c).limitReached, state(c).failed], [true, false]);
      expect(await ctrl(c).restore(online: true), isNull, reason: 'no second try once the limit is reached');
      verify(api.restore).called(3);
    });
  });

  group('06A uploads', () {
    test('LivePhotoUploader: signs LIVE_PHOTO, sends the bytes with progress, completes and polls', () async {
      final uploads = _FakeUploads();
      const ticket = UploadTicket(
        uploadId: 'upl_1',
        url: 'https://storage.test/upl_1?signature=s',
        method: 'PUT',
        headers: {'Content-Type': 'image/jpeg'},
        expiresIn: Duration(seconds: 600),
      );
      when(
        () => uploads.sign(purpose: UploadPurpose.livePhoto, contentType: UploadMediaType.jpeg, size: 4),
      ).thenAnswer((_) async => ticket);
      when(
        () => uploads.complete('upl_1'),
      ).thenAnswer((_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.processing));
      var polls = 0;
      when(() => uploads.status('upl_1')).thenAnswer(
        (_) async => ++polls < 2 ? const UploadStatus(uploadId: 'upl_1', state: UploadState.processing) : _ready,
      );
      final storage = _Adapter((_) => ResponseBody.fromString('', 204));
      final waits = <Duration>[];
      final uploader = LivePhotoUploader(uploads, Dio()..httpClientAdapter = storage, wait: (d) async => waits.add(d));
      final progress = <double>[];

      final result = await uploader.upload(_jpeg, onProgress: progress.add);

      expect(result.state, UploadState.ready);
      expect(storage.requests.single.method, 'PUT');
      expect(storage.requests.single.uri.toString(), ticket.url);
      expect(storage.requests.single.headers['Content-Type'], 'image/jpeg');
      expect(storage.requests.single.headers.containsKey('Authorization'), isFalse, reason: 'no API token on storage');
      expect(storage.bodies.single, _jpeg);
      expect(progress.last, 1.0);
      expect(waits, Uploader.pollDelays.take(2).toList());
    });

    test('LivePhotoApi: POST /users/live-photo with the upload id, POST /users/live-photo/skip', () async {
      final adapter = _Adapter((_) => _json({'session': _sessionJson}));
      final api = LivePhotoApi(Dio(BaseOptions(baseUrl: 'http://api.test/v1'))..httpClientAdapter = adapter);
      expect((await api.submit('upl_1')).onboardingStep, OnboardingStep.permissions);
      expect((await api.skip()).onboardingStep, OnboardingStep.permissions);
      expect(adapter.requests.map((r) => '${r.method} ${r.uri.path}'), [
        'POST /v1/users/live-photo',
        'POST /v1/users/live-photo/skip',
      ]);
      expect(jsonDecode(utf8.decode(adapter.bodies.first)), {'upload_id': 'upl_1'});
    });
  });

  group('06A controller', () {
    late _FakeCamera camera;
    late _FakePermission permission;
    late _FakeUploader uploader;
    late _FakeLivePhotoApi api;

    setUp(() {
      camera = _FakeCamera();
      permission = _FakePermission(CameraAccess.granted);
      uploader = _FakeUploader();
      api = _FakeLivePhotoApi();
    });

    ProviderContainer container() {
      final c = ProviderContainer(
        overrides: [
          liveCameraProvider.overrideWithValue(camera),
          cameraPermissionProvider.overrideWithValue(permission),
          livePhotoUploaderProvider.overrideWithValue(uploader),
          livePhotoApiProvider.overrideWithValue(api),
        ],
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      c.listen(livePhotoControllerProvider, (_, _) {});
      return c;
    }

    LivePhotoController ctrl(ProviderContainer c) => c.read(livePhotoControllerProvider.notifier);
    LivePhotoState state(ProviderContainer c) => c.read(livePhotoControllerProvider);

    test('Take live photo opens the camera; a detector drives Face found and No-Face', () async {
      final c = container();
      await ctrl(c).openCamera();
      expect([state(c).step, state(c).cameraReady, camera.opened], [LivePhotoStep.camera, true, true]);
      expect(state(c).canCapture, isTrue, reason: 'no detector yet: the shutter works');

      camera.presence.add(FacePresence.missing);
      await pumpEventQueue();
      expect(state(c).canCapture, isFalse, reason: 'No-Face: shutter disabled');
      camera.presence.add(FacePresence.found);
      await pumpEventQueue();
      expect(state(c).canCapture, isTrue);
    });

    test('permission: refused stays on the Intro, off for good shows the dialog; Not now and settings', () async {
      permission.next = CameraAccess.denied;
      final c = container();
      await ctrl(c).openCamera();
      expect([state(c).step, state(c).busy], [LivePhotoStep.intro, false]);

      permission.next = CameraAccess.blocked;
      await ctrl(c).openCamera();
      expect([state(c).step, state(c).cameraBlocked, camera.opened], [LivePhotoStep.camera, true, false]);
      expect(state(c).canCapture, isFalse);
      ctrl(c).closeBlocked();
      expect([state(c).step, state(c).cameraBlocked], [LivePhotoStep.intro, false]);

      await ctrl(c).openCamera();
      await ctrl(c).openSettings();
      expect(permission.settingsOpened, 1);
      permission.next = CameraAccess.granted;
      await ctrl(c).resumed();
      expect(
        [state(c).cameraBlocked, state(c).cameraReady],
        [false, true],
        reason: 'allowed in the settings: the camera opens',
      );
    });

    test('capture, review, back and retake; the camera is released in the background', () async {
      final c = container();
      await ctrl(c).openCamera();
      await ctrl(c).capture();
      expect([state(c).step, state(c).photo, camera.opened], [LivePhotoStep.review, isNotNull, false]);

      expect(await ctrl(c).back(), isFalse);
      expect(
        [state(c).step, camera.opened, state(c).photo],
        [LivePhotoStep.camera, true, null],
        reason: 'Review back: camera',
      );
      await ctrl(c).paused();
      expect([state(c).cameraReady, camera.opened], [false, false]);
      await ctrl(c).resumed();
      expect(state(c).cameraReady, isTrue);
      expect(await ctrl(c).back(), isFalse);
      expect([state(c).step, camera.opened], [LivePhotoStep.intro, false], reason: 'Camera back: Intro');
      expect(await ctrl(c).back(), isTrue, reason: 'Intro back leaves the screen');
    });

    test('a camera that cannot open leaves the shutter off', () async {
      camera.failOpen = true;
      final c = container();
      await ctrl(c).openCamera();
      expect([state(c).step, state(c).cameraReady, state(c).canCapture], [LivePhotoStep.camera, false, false]);
    });

    test('Use photo uploads with progress and returns the next session', () async {
      when(() => uploader.upload(any(), onProgress: any(named: 'onProgress'))).thenAnswer((inv) async {
        (inv.namedArguments[#onProgress] as void Function(double))(0.6);
        return _ready;
      });
      when(() => api.submit('upl_1')).thenAnswer((_) async => _nextSession);
      final c = container();
      final progress = <double>[];
      c.listen(livePhotoControllerProvider.select((s) => s.progress), (_, p) => progress.add(p));
      await ctrl(c).openCamera();
      await ctrl(c).capture();
      expect(await ctrl(c).save(), same(_nextSession));
      expect(progress, contains(0.6));
      verify(
        () => uploader.upload(
          any(that: equals([0xff, 0xd8, 0xff, 0xd9])),
          onProgress: any(named: 'onProgress'),
        ),
      ).called(1);
    });

    test('a rejected photo or a failed request shows Upload-Failed; Try again sends it again', () async {
      when(() => uploader.upload(any(), onProgress: any(named: 'onProgress'))).thenAnswer(
        (_) async => const UploadStatus(uploadId: 'upl_1', state: UploadState.rejected, rejectReason: 'MODERATION'),
      );
      final c = container();
      await ctrl(c).openCamera();
      await ctrl(c).capture();
      expect(await ctrl(c).save(), isNull);
      expect(state(c).step, LivePhotoStep.failed);
      verifyNever(() => api.submit(any()));

      when(() => uploader.upload(any(), onProgress: any(named: 'onProgress'))).thenAnswer((_) async => _ready);
      when(() => api.submit(any())).thenThrow(const NetworkFailure());
      expect(await ctrl(c).save(), isNull);
      expect(state(c).step, LivePhotoStep.failed);
      expect(state(c).photo, isNotNull, reason: 'the photo is kept for Try again');
    });

    test('Skip for now returns the next session; a failed skip stays on the Intro', () async {
      when(api.skip).thenAnswer((_) async => _nextSession);
      final c = container();
      expect(await ctrl(c).skip(), same(_nextSession));
      when(api.skip).thenThrow(const ApiFailure(status: 500, code: 'SERVER_ERROR'));
      expect(await ctrl(c).skip(), isNull);
      expect([state(c).step, state(c).skipping], [LivePhotoStep.intro, false]);
    });
  });

  group('06A screen', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<(_FakeCamera, _FakePermission)> pumpLivePhoto(WidgetTester t, CameraAccess access) async {
      final camera = _FakeCamera();
      final permission = _FakePermission(access);
      await pumpFrame(
        t,
        const LivePhotoScreen(),
        overrides: [
          liveCameraProvider.overrideWithValue(camera),
          cameraPermissionProvider.overrideWithValue(permission),
          remoteConfigProvider.overrideWith((ref) async => _config()),
        ],
      );
      await t.tap(find.text(en.livePhotoTake));
      await t.pumpAndSettle();
      return (camera, permission);
    }

    testWidgets('a camera that is off for good shows the dialog over the camera; Not now goes to the Intro', (t) async {
      await pumpLivePhoto(t, CameraAccess.blocked);
      expect(find.text(en.livePhotoCameraOffTitle), findsOneWidget);
      expect(find.text(en.livePhotoCameraTitle), findsOneWidget);
      await t.tap(find.text(en.livePhotoNotNow));
      await t.pumpAndSettle();
      expect(find.text(en.livePhotoCameraOffTitle), findsNothing);
      expect(find.text(en.livePhotoIntroTitle), findsOneWidget);
    });

    testWidgets('Open Settings keeps the dialog; allowed there, the camera opens on return', (t) async {
      final (camera, permission) = await pumpLivePhoto(t, CameraAccess.blocked);
      await t.tap(find.text(en.livePhotoOpenSettings));
      await t.pumpAndSettle();
      expect(permission.settingsOpened, 1);
      expect(find.text(en.livePhotoCameraOffTitle), findsOneWidget);

      permission.next = CameraAccess.granted;
      // The lifecycle listener only accepts the real sequence: inactive, hidden, paused, then back.
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await t.pumpAndSettle();
      expect(find.text(en.livePhotoCameraOffTitle), findsNothing);
      expect(camera.opened, isTrue);
      expect(find.bySemanticsLabel(en.livePhotoShutter), findsOneWidget);
    });
  });

  group('06.1 and sign-out', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({'frndu.access_token': 'a', 'frndu.refresh_token': 'r'}));

    final en = lookupAppLocalizations(const Locale('en'));

    testWidgets('06.1 cannot be popped and opens the age verification help from the config', (t) async {
      await pumpFrame(
        t,
        const UnderageBlockedScreen(),
        overrides: [
          remoteConfigProvider.overrideWith(
            (ref) async => _config(links: {'age_verification': 'https://help.test/age'}),
          ),
        ],
      );
      expect(find.byWidgetPredicate((w) => w is PopScope && !w.canPop), findsOneWidget, reason: 'no back');
      expect(find.text(en.underageReadPolicy), findsOneWidget);
      expect(find.text(en.underageContactSupport), findsOneWidget);
      expect(find.text(en.underageLogOut), findsOneWidget);
    });

    testWidgets('06.1 without an age verification link hides Contact Support', (t) async {
      await pumpFrame(
        t,
        const UnderageBlockedScreen(),
        overrides: [remoteConfigProvider.overrideWith((ref) async => _config())],
      );
      expect(find.text(en.underageReadPolicy), findsOneWidget);
      expect(find.text(en.underageContactSupport), findsNothing);
    });

    testWidgets('signOutToWelcome clears the tokens and the session and opens 01', (t) async {
      final router = GoRouter(
        initialLocation: '/gate',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
          GoRoute(
            path: '/gate',
            builder: (_, _) => Consumer(
              builder: (context, ref, _) => GestureDetector(
                key: const ValueKey('sign-out'),
                behavior: HitTestBehavior.opaque,
                onTap: () => signOutToWelcome(context, ref),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      final c = ProviderContainer(overrides: [secureStoreProvider.overrideWithValue(SecureStore())]);
      addTearDown(c.dispose);
      c.read(sessionProvider.notifier).set(_nextSession);

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sign-out')));
      await t.pumpAndSettle();

      expect(await c.read(secureStoreProvider).readTokens(), isNull);
      expect(c.read(sessionProvider), isNull);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
    });
  });
}
