import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_terms_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_screen.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/tutorial_video.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures/host_tutorial/host_tutorial_fixtures.dart';

class _FakeRepo extends Mock implements HostTermsRepository {}

class _FakeAuth extends Mock implements AuthRepository {}

/// The session after 11A: an approved host whose onboarding is done (the shell opens on 24).
const _approvedHost = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.host,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
);

class _FakePlayer implements TutorialVideoPlayer {
  // ignore: close_sinks, closed by the test that plays it (the others never listen)
  final progress = StreamController<double>();
  Uri? played;

  @override
  Stream<double> play(BuildContext context, Uri url) {
    played = url;
    return progress.stream;
  }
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
      body == null ? '' : jsonEncode(body),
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

ProviderContainer _container(
  HostTermsRepository repo, {
  TutorialVideoPlayer? player,
  bool online = true,
  AuthRepository? auth,
}) {
  final c = ProviderContainer(
    overrides: [
      onlineProvider.overrideWith((ref) => Stream.value(online)),
      hostTermsRepositoryProvider.overrideWithValue(repo),
      tutorialVideoPlayerProvider.overrideWithValue(player),
      authRepositoryProvider.overrideWithValue(auth ?? (_FakeAuth()..stubSession())),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

extension on _FakeAuth {
  void stubSession() => when(getSession).thenAnswer((_) async => _approvedHost);
}

/// Keeps the autoDispose controller alive and lets its first load finish.
Future<HostTutorialController> _loaded(ProviderContainer c) async {
  c.listen(hostTutorialControllerProvider, (_, _) {});
  await pumpEventQueue();
  return c.read(hostTutorialControllerProvider.notifier);
}

Future<void> _pumpApp(WidgetTester t, ProviderContainer c) async {
  t.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: '/screen/11A',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (context, state) => switch (state.pathParameters['id']!) {
          '11A' => const HostTutorialScreen(),
          final id => Text('screen $id ${state.uri.queryParameters['type'] ?? ''}'),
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

  group('HostTermsRemote', () {
    test('maps GET /host/tutorial', () async {
      final server = _Server(200, sampleTutorialJson(video: true, updated: true));
      final t = await HostTermsRemote(_dio(server)).tutorial();
      expect(server.last!.path, '/host/tutorial');
      expect(t.sections.map((s) => s.topic), TutorialTopic.values);
      expect(t.sections.first.title, 'Host guidelines');
      expect(t.termsVersion, '2.1');
      expect(t.termsType, 'host_terms');
      expect(t.termsUpdated, isTrue);
      expect(t.video!.url, Uri.parse('https://cdn.test/tutorial.mp4'));
      expect(t.video!.unlockAt, 0.9);
    });

    test('a null video is the static variant', () async {
      final t = await HostTermsRemote(_dio(_Server(200, sampleTutorialJson()))).tutorial();
      expect(t.video, isNull);
      expect(t.termsUpdated, isFalse);
    });

    Future<void> expectContract(Map<String, Object?> Function(Map<String, Object?> j) edit) async {
      final body = edit(jsonDecode(jsonEncode(sampleTutorialJson(video: true))) as Map<String, Object?>);
      await expectLater(HostTermsRemote(_dio(_Server(200, body))).tutorial(), throwsA(isA<ContractFailure>()));
    }

    test('missing or invalid fields -> ContractFailure', () async {
      await expectContract((j) => j..remove('sections'));
      await expectContract((j) => j..['sections'] = <Object?>[]);
      await expectContract((j) => j..remove('terms'));
      await expectContract((j) => j..['terms'] = {'type': 'host_terms', 'updated': false});
      await expectContract((j) => j..['terms'] = {'type': 'host_terms', 'version': '2.1'});
      await expectContract((j) => j..['terms'] = {'version': '2.1', 'updated': false});
      await expectContract((j) {
        ((j['sections']! as List).first as Map).remove('title');
        return j;
      });
      await expectContract((j) {
        ((j['sections']! as List).first as Map)['topic'] = 'OTHER';
        return j;
      });
      await expectContract((j) => j..['video'] = {'url': 'https://cdn.test/v.mp4'});
      await expectContract((j) => j..['video'] = {'url': 'https://cdn.test/v.mp4', 'unlock_at': 1.5});
      await expectContract((j) => j..['video'] = {'url': 'not a url', 'unlock_at': 0.9});
    });

    test('POST /host/terms/accept sends the version', () async {
      final server = _Server(204, null);
      await HostTermsRemote(_dio(server)).accept('2.1');
      expect(server.last!.method, 'POST');
      expect(server.last!.path, '/host/terms/accept');
      expect(server.last!.data, {'version': '2.1'});
    });

    test('a server error -> ApiFailure', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'x'},
      });
      await expectLater(HostTermsRemote(_dio(server)).accept('2.1'), throwsA(isA<ApiFailure>()));
    });
  });

  group('HostTutorialController', () {
    late _FakeRepo repo;
    setUp(() => repo = _FakeRepo());

    test('loads: static variant locked until the end is reached', () async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial());
      final c = _container(repo);
      final ctrl = await _loaded(c);
      var s = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(s.showVideo, isFalse);
      expect(s.unlocked, isFalse);
      ctrl.toggle(true);
      expect((c.read(hostTutorialControllerProvider) as TutorialReady).checked, isFalse);
      ctrl.reachedEnd();
      s = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(s.unlocked, isTrue);
      ctrl.toggle(true);
      s = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(s.checked, isTrue);
      expect(s.canAccept, isTrue);
    });

    test('a video without a player falls back to the static variant', () async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial(video: true));
      final c = _container(repo);
      await _loaded(c);
      expect((c.read(hostTutorialControllerProvider) as TutorialReady).showVideo, isFalse);
    });

    test('video: unlocks at 90% with a short highlight, progress only moves forward', () async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial(video: true));
      final c = _container(repo, player: _FakePlayer());
      final ctrl = await _loaded(c);
      TutorialReady read() => c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(read().showVideo, isTrue);
      ctrl.reachedEnd(); // ignored in the video variant
      expect(read().unlocked, isFalse);
      ctrl.watched(0.4);
      expect(read().watched, 0.4);
      ctrl.watched(0.2);
      expect(read().watched, 0.4);
      ctrl.toggle(true);
      expect(read().checked, isFalse);
      ctrl.watched(0.92);
      expect(read().unlocked, isTrue);
      expect(read().highlight, isTrue);
      await Future<void>.delayed(HostTutorialController.highlightFor + const Duration(milliseconds: 50));
      expect(read().highlight, isFalse);
      ctrl.toggle(true);
      expect(read().checked, isTrue);
    });

    test('a load failure -> TutorialFailed; retry loads again', () async {
      var calls = 0;
      when(repo.tutorial).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const NetworkFailure();
        return sampleTutorial();
      });
      final c = _container(repo);
      final ctrl = await _loaded(c);
      expect(c.read(hostTutorialControllerProvider), isA<TutorialFailed>());
      await ctrl.load();
      expect(c.read(hostTutorialControllerProvider), isA<TutorialReady>());
    });

    test('accept: saving, then saved with the API version', () async {
      final done = Completer<void>();
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial());
      when(() => repo.accept(any())).thenAnswer((_) => done.future);
      final c = _container(repo);
      final ctrl = await _loaded(c);
      expect(await ctrl.accept(), isFalse); // not checked yet
      ctrl
        ..reachedEnd()
        ..toggle(true);
      final saving = ctrl.accept();
      expect((c.read(hostTutorialControllerProvider) as TutorialReady).saving, isTrue);
      expect(await ctrl.accept(), isFalse); // a second tap while saving
      done.complete();
      expect(await saving, isTrue);
      verify(() => repo.accept('2.1')).called(1);
      expect((c.read(hostTutorialControllerProvider) as TutorialReady).saving, isFalse);
    });

    test('accept failure -> saveFailed, busy flag reset, retry clears it', () async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial());
      when(() => repo.accept(any())).thenThrow(const NetworkFailure());
      final c = _container(repo);
      final ctrl = await _loaded(c);
      ctrl
        ..reachedEnd()
        ..toggle(true);
      expect(await ctrl.accept(), isFalse);
      var s = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(s.saveFailed, isTrue);
      expect(s.saving, isFalse);
      expect(s.checked, isTrue);
      when(() => repo.accept(any())).thenAnswer((_) async {});
      expect(await ctrl.accept(), isTrue);
      s = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(s.saveFailed, isFalse);
    });

    test('a terms version conflict reloads the current tutorial and resets acceptance', () async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial());
      final c = _container(repo);
      final controller = await _loaded(c);
      controller.reachedEnd();
      controller.toggle(true);
      when(() => repo.accept(any())).thenThrow(const ApiFailure(status: 409, code: 'LEGAL_VERSION_MISMATCH'));
      expect(await controller.accept(), isFalse);
      final state = c.read(hostTutorialControllerProvider) as TutorialReady;
      expect(state.checked, isFalse);
      expect(state.reachedEnd, isFalse);
      verify(repo.tutorial).called(2);
    });
  });

  group('HostTutorialScreen', () {
    late _FakeRepo repo;
    setUp(() {
      repo = _FakeRepo();
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial());
      when(() => repo.accept(any())).thenAnswer((_) async {});
    });

    Future<void> scrollToEnd(WidgetTester t) async {
      await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
      await t.pumpAndSettle();
    }

    testWidgets('scroll to the end, tick, proceed -> 24', (t) async {
      final c = _container(repo);
      await _pumpApp(t, c);
      expect(find.text(en.tutorialLockedHint), findsOneWidget);
      await scrollToEnd(t);
      expect(find.text(en.tutorialLockedHint), findsNothing);
      await t.tap(find.bySemanticsLabel(RegExp('I accept the')));
      await t.pumpAndSettle();
      await t.tap(find.text(en.tutorialProceed));
      await t.pumpAndSettle();
      verify(() => repo.accept('2.1')).called(1);
      expect(find.text('screen 24 '), findsOneWidget);
    });

    testWidgets('a failed session reload preserves the tutorial with a retryable error', (t) async {
      final auth = _FakeAuth();
      when(auth.getSession).thenThrow(const NetworkFailure());
      final c = _container(repo, auth: auth);
      await _pumpApp(t, c);
      await scrollToEnd(t);
      await t.tap(find.bySemanticsLabel(RegExp('I accept the')));
      await t.pumpAndSettle();
      await t.tap(find.text(en.tutorialProceed));
      await t.pumpAndSettle();
      expect(find.byType(HostTutorialScreen), findsOneWidget);
      expect(find.bySemanticsLabel(en.failureConnectionBody), findsOneWidget);
    });

    testWidgets('a failed accept shows the error banner and stays', (t) async {
      when(() => repo.accept(any())).thenThrow(const NetworkFailure());
      final c = _container(repo);
      await _pumpApp(t, c);
      await scrollToEnd(t);
      await t.tap(find.bySemanticsLabel(RegExp('I accept the')));
      await t.pumpAndSettle();
      await t.tap(find.text(en.tutorialProceed));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(en.failureConnectionBody), findsOneWidget);
      expect(find.byType(HostTutorialScreen), findsOneWidget);
    });

    testWidgets('offline: banner and Proceed disabled', (t) async {
      final c = _container(repo, online: false);
      await _pumpApp(t, c);
      expect(find.bySemanticsLabel(en.offlineBanner), findsOneWidget);
      await scrollToEnd(t);
      await t.tap(find.bySemanticsLabel(RegExp('I accept the')));
      await t.pumpAndSettle();
      await t.tap(find.text(en.tutorialProceed));
      await t.pumpAndSettle();
      verifyNever(() => repo.accept(any()));
    });

    testWidgets('the terms link opens 68 with the type from the API', (t) async {
      final c = _container(repo);
      await _pumpApp(t, c);
      await scrollToEnd(t);
      await t.tapOnText(find.textRange.ofSubstring(en.tutorialTermsLink));
      await t.pumpAndSettle();
      expect(find.text('screen 68 host_terms'), findsOneWidget);
    });

    testWidgets('back does nothing (first-time gate)', (t) async {
      final c = _container(repo);
      await _pumpApp(t, c);
      final handled = await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(handled, isTrue);
      expect(find.byType(HostTutorialScreen), findsOneWidget);
    });

    testWidgets('video: play follows the player and unlocks at 90%', (t) async {
      when(repo.tutorial).thenAnswer((_) async => sampleTutorial(video: true));
      final player = _FakePlayer();
      final c = _container(repo, player: player);
      await _pumpApp(t, c);
      expect(find.text(en.tutorialVideoHint(90)), findsOneWidget);
      await t.tap(find.bySemanticsLabel(en.tutorialPlayVideo));
      await t.pump();
      expect(player.played, Uri.parse('https://cdn.test/tutorial.mp4'));
      player.progress.add(0.95);
      await t.pumpAndSettle();
      expect(find.text(en.tutorialVideoDone(95)), findsOneWidget);
      await t.pump(HostTutorialController.highlightFor);
      await player.progress.close();
    });
  });
}
