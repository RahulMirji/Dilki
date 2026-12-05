import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_controller.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_screen.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_view.dart';
import 'package:dilki_mobile/features/match/radar/radar_controller.dart';
import 'package:dilki_mobile/features/match/radar/radar_screen.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

QuickMatchResult result(MatchMode mode, {CallStatus status = CallStatus.ringing}) => QuickMatchResult(
  result: 'FALLBACK',
  call: CallSession(
    id: 'call-1',
    kind: mode == MatchMode.voice ? CallKind.voice : CallKind.video,
    status: status,
    peer: const CallPeer(id: 'host-1', name: 'Host'),
    ringTimeout: const Duration(seconds: 30),
    nonBillable: true,
  ),
);

class Matches implements MatchRepository {
  MatchPreferences defaults = const MatchPreferences(enabled: true, languages: ['hi']);
  final starts = <({MatchMode mode, String id, List<String> languages})>[];
  final cancellations = <String>[];
  Completer<QuickMatchResult>? gate;
  Completer<void>? cancelGate;
  AppFailure? startFailure, cancelFailure, preferencesFailure;
  @override
  Future<MatchPreferences> preferences() async {
    if (preferencesFailure case final error?) throw error;
    return defaults;
  }

  @override
  Future<QuickMatchResult> start(MatchMode mode, {required String attemptId, required List<String> languages}) async {
    starts.add((mode: mode, id: attemptId, languages: languages));
    if (startFailure case final error?) throw error;
    return gate == null ? result(mode) : gate!.future;
  }

  @override
  Future<void> cancel(String id) async {
    cancellations.add(id);
    if (cancelFailure case final error?) throw error;
    if (cancelGate case final pending?) await pending.future;
  }
}

class Permissions implements DevicePermissions {
  final checked = <AppPermission>[];
  final answers = <AppPermission, PermissionAnswer>{};
  Completer<PermissionAnswer>? gate;
  @override
  Future<PermissionAnswer> status(AppPermission p) async {
    checked.add(p);
    return gate == null ? answers[p] ?? PermissionAnswer.granted : gate!.future;
  }

  @override
  Future<PermissionAnswer> request(AppPermission p) async => answers[p] ?? PermissionAnswer.granted;
  @override
  Future<void> openSettings() async {}
}

ProviderContainer setup(Matches matches, Permissions permissions, {bool online = true}) {
  final c = ProviderContainer(
    overrides: [
      appEnvironmentProvider.overrideWithValue(
        const AppEnvironment(flavor: 'dev', apiBaseUrl: 'https://api.test/v1', voiceCalls: true),
      ),
      matchRepositoryProvider.overrideWithValue(matches),
      devicePermissionsProvider.overrideWithValue(permissions),
      onlineProvider.overrideWith((_) => Stream.value(online)),
    ],
    retry: (_, _) => null,
  );
  addTearDown(c.dispose);
  return c;
}

const voice = (mode: MatchMode.voice, languages: 'kn,hi');
const video = (mode: MatchMode.video, languages: 'kn');

class Transport implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions r, Stream<Uint8List>? stream, Future<void>? cancel) async {
    requests.add(r);
    Object body;
    if (r.path == '/calls/active') {
      body = {'enabled': true, 'call': null};
    } else if (r.path == '/users/me') {
      body = {
        'languages': ['kn'],
      };
    } else if (r.path.endsWith('/cancel')) {
      body = {'cancelled': true};
    } else {
      body = {
        'attempt_id': r.headers['Idempotency-Key'],
        'match_result': 'FALLBACK',
        'call': {
          'id': 'call-1',
          'mode': (r.data as Map)['mode'],
          'status': 'RINGING',
          'peer': {
            'id': 'host-1',
            'name': 'Host',
            'languages': ['hi'],
          },
          'ring_timeout_s': 30,
          'billing_mode': 'NON_BILLABLE',
          'role': 'USER',
        },
      };
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<({GoRouter router, ProviderContainer container})> mountRadar(
  WidgetTester t,
  Matches matches,
  Permissions permissions, {
  String? mode = 'voice',
  bool online = true,
}) async {
  final container = setup(matches, permissions, online: online);
  final router = GoRouter(
    initialLocation: '/screen/15${mode == null ? '' : '?mode=$mode'}',
    routes: [
      GoRoute(
        path: '/screen/13',
        builder: (_, _) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: '/screen/15',
        builder: (_, state) => RadarScreen(params: state.uri.queryParameters),
      ),
    ],
  );
  addTearDown(router.dispose);
  await loadAppFonts();
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: buildAppTheme(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
      ),
    ),
  );
  await t.pumpAndSettle();
  return (router: router, container: container);
}

void main() {
  for (final systemBack in [false, true]) {
    testWidgets('offline ${systemBack ? 'system back' : 'Back to home'} leaves and queues cleanup', (t) async {
      final matches = Matches()
        ..startFailure = const NetworkFailure()
        ..cancelFailure = const NetworkFailure();
      final h = await mountRadar(t, matches, Permissions(), online: false);
      final id = matches.starts.single.id;
      if (systemBack) {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.text('Back to home'));
      }
      await t.pumpAndSettle();
      expect(h.router.state.uri.path, '/screen/13');
      expect(h.container.read(pendingQuickMatchCancellationsProvider), contains(id));
      expect(h.container.read(pendingQuickMatchesProvider), contains(id));
      expect(matches.cancellations, [id]);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final mode in <String?>[null, 'invalid']) {
    testWidgets('missing or unknown mode $mode defaults to voice without camera access', (t) async {
      final matches = Matches()..startFailure = const NetworkFailure();
      final permissions = Permissions();
      await mountRadar(t, matches, permissions, mode: mode);
      expect(matches.starts.single.mode, MatchMode.voice);
      expect(permissions.checked, [AppPermission.microphone]);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('still looking appears only while allocation is pending', (t) async {
    final matches = Matches()..gate = Completer<QuickMatchResult>();
    final h = await mountRadar(t, matches, Permissions());
    const args = (mode: MatchMode.voice, languages: null);
    expect(h.container.read(radarControllerProvider(args)).phase, RadarPhase.searching);
    await t.pump(const Duration(seconds: 4));
    expect(h.container.read(radarControllerProvider(args)).phase, RadarPhase.stillLooking);
    h.container.read(radarControllerProvider(args).notifier).leave();
    await t.pumpAndSettle();
    matches.gate!.complete(result(MatchMode.voice));
    await t.pump();
    await t.pump(const Duration(seconds: 4));
    expect(h.router.state.uri.path, '/screen/13');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('picker passes the latest mode and language switch through the real Radar route', (t) async {
    final matches = Matches();
    final permissions = Permissions();
    final router = GoRouter(
      initialLocation: '/screen/13',
      routes: [
        GoRoute(
          path: '/screen/13',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(onPressed: () => showQuickMatch(context), child: const Text('Open match')),
            ),
          ),
        ),
        GoRoute(
          path: '/screen/15',
          builder: (_, state) => RadarScreen(params: state.uri.queryParameters),
        ),
        GoRoute(
          path: '/screen/17',
          builder: (_, state) => Scaffold(body: Text('Ringing ${state.uri.queryParameters['call']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await loadAppFonts();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(
            const AppEnvironment(flavor: 'dev', apiBaseUrl: 'https://api.test/v1', voiceCalls: true),
          ),
          matchRepositoryProvider.overrideWithValue(matches),
          devicePermissionsProvider.overrideWithValue(permissions),
          onlineProvider.overrideWith((_) => Stream.value(true)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildAppTheme(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Open match'));
    await t.pumpAndSettle();
    final picker = t.widget<QuickMatchSheetView>(find.byType(QuickMatchSheetView));
    picker.onSelect(MatchMode.video);
    picker.onMatchLanguages(false);
    picker.onStart();
    await t.pumpAndSettle();
    expect(matches.starts.single.mode, MatchMode.video);
    expect(matches.starts.single.languages, isEmpty);
    expect(permissions.checked, [AppPermission.microphone, AppPermission.camera]);
    expect(router.state.uri.path, '/screen/17');
    expect(router.state.uri.queryParameters['match_result'], 'FALLBACK');
    expect(find.text('Ringing call-1'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in [const Size(320, 568), frameSize]) {
      testWidgets('real picker stays reachable in ${locale.languageCode} at $size', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 1.8;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final l = lookupAppLocalizations(locale);
        var started = false;
        await pumpFrame(
          t,
          Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                child: QuickMatchSheetView(
                  selected: MatchMode.voice,
                  loading: false,
                  offline: false,
                  matchLanguages: true,
                  onRetry: () {},
                  onSelect: (_) {},
                  onMatchLanguages: (_) {},
                  onStart: () => started = true,
                ),
              ),
            ),
          ),
          locale: locale,
          size: size,
        );
        final start = find.widgetWithText(DilkiButton, l.qmStart);
        await t.ensureVisible(start);
        await t.tap(start);
        expect(started, isTrue);
        expect(t.takeException(), isNull);
      });
    }
  }

  test('transport sends actual language codes and idempotency to the call endpoint', () async {
    final t = Transport();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'))..httpClientAdapter = t;
    final remote = MatchRemote(dio);
    expect((await remote.preferences()).languages, ['kn']);
    expect((await remote.start(MatchMode.video, attemptId: 'attempt-1', languages: ['kn'])).call.kind, CallKind.video);
    expect(t.requests.last.path, '/calls/quick-match');
    expect(t.requests.last.data, {
      'mode': 'video',
      'languages': ['kn'],
    });
    expect(t.requests.last.headers['Idempotency-Key'], 'attempt-1');
    await remote.cancel('attempt-1');
    expect(t.requests.last.path, '/calls/quick-match/attempt-1/cancel');
    expect(t.requests.any((r) => r.path.startsWith('/match')), isFalse);
  });
  for (final explicit in [true, false]) {
    test('preferences use ${explicit ? 'Home filters' : 'saved languages'}', () async {
      final c = setup(Matches(), Permissions());
      if (explicit) c.read(feedFiltersProvider.notifier).apply(const FeedFilters(languages: ['kn']));
      final sub = c.listen(quickMatchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(c.read(quickMatchControllerProvider).languages, explicit ? ['kn'] : ['hi']);
      expect(c.read(quickMatchControllerProvider).canStart, isTrue);
      c.read(quickMatchControllerProvider.notifier).setMatchLanguages(false);
      expect(c.read(quickMatchControllerProvider).matchLanguages, isFalse);
    });
  }
  for (final args in [voice, video]) {
    test('${args.mode.name} checks permissions then allocates', () async {
      final m = Matches();
      final p = Permissions();
      final c = setup(m, p);
      final sub = c.listen(radarControllerProvider(args), (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(p.checked, [AppPermission.microphone, if (args.mode == MatchMode.video) AppPermission.camera]);
      expect(m.starts.single.languages, args.languages.split(','));
      expect(c.read(radarControllerProvider(args)).phase, RadarPhase.matched);
      expect(c.read(pendingQuickMatchesProvider), isEmpty);
    });
  }
  test('revoked permission cancels a previous uncertain allocation before retrying', () async {
    final m = Matches()..startFailure = const NetworkFailure();
    final p = Permissions();
    final c = setup(m, p);
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final id = m.starts.single.id;
    p.answers[AppPermission.microphone] = PermissionAnswer.blocked;
    await c.read(radarControllerProvider(voice).notifier).start();
    expect(m.starts, hasLength(1));
    expect(m.cancellations.single, id);
    expect(c.read(pendingQuickMatchesProvider), isEmpty);
  });
  test('an uncertain response contract keeps the same attempt on retry', () async {
    final m = Matches()..startFailure = const ContractFailure('Uncertain create response');
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final id = m.starts.single.id;
    m.startFailure = null;
    await c.read(radarControllerProvider(voice).notifier).start();
    expect(m.starts.last.id, id);
  });
  test('disabled client calling never allocates a host', () async {
    final m = Matches();
    final c = ProviderContainer(
      overrides: [
        matchRepositoryProvider.overrideWithValue(m),
        devicePermissionsProvider.overrideWithValue(Permissions()),
        appEnvironmentProvider.overrideWithValue(
          const AppEnvironment(flavor: 'dev', apiBaseUrl: 'https://api.test/v1'),
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(m.starts, isEmpty);
    expect((c.read(radarControllerProvider(voice)).failure as ApiFailure).code, 'CALL_FEATURE_UNAVAILABLE');
  });
  test('blocked microphone never allocates', () async {
    final m = Matches();
    final p = Permissions()..answers[AppPermission.microphone] = PermissionAnswer.blocked;
    final c = setup(m, p);
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(m.starts, isEmpty);
    expect((c.read(radarControllerProvider(voice)).failure as ApiFailure).code, 'QUICK_MATCH_MICROPHONE_REQUIRED');
  });
  test('cancel before permission resolves prevents late start', () async {
    final m = Matches();
    final p = Permissions()..gate = Completer<PermissionAnswer>();
    final c = setup(m, p);
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    await c.read(radarControllerProvider(voice).notifier).cancel();
    p.gate!.complete(PermissionAnswer.granted);
    await pumpEventQueue();
    expect(m.starts, isEmpty);
    expect(m.cancellations, hasLength(1));
    expect(c.read(radarControllerProvider(voice)).phase, RadarPhase.cancelled);
  });
  test('late response cannot hand off after cancellation', () async {
    final m = Matches()..gate = Completer<QuickMatchResult>();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    await c.read(radarControllerProvider(voice).notifier).cancel();
    expect(m.cancellations.single, m.starts.single.id);
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
    expect(c.read(radarControllerProvider(voice)).phase, RadarPhase.cancelled);
  });
  test('failed cancellation waits for server confirmation', () async {
    final m = Matches()
      ..gate = Completer<QuickMatchResult>()
      ..cancelFailure = const NetworkFailure();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final ctrl = c.read(radarControllerProvider(voice).notifier);
    await ctrl.cancel();
    expect(c.read(radarControllerProvider(voice)).cancelPending, isTrue);
    expect(c.read(radarControllerProvider(voice)).phase, RadarPhase.failed);
    m.cancelFailure = null;
    await ctrl.cancel();
    expect(c.read(radarControllerProvider(voice)).phase, RadarPhase.cancelled);
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
  });
  for (final noHosts in [false, true]) {
    test(noHosts ? 'no hosts uses a new attempt' : 'uncertain retry retains its attempt', () async {
      final m = Matches()
        ..startFailure = noHosts
            ? const ApiFailure(status: 409, code: 'QUICK_MATCH_NO_HOSTS_AVAILABLE')
            : const NetworkFailure();
      final c = setup(m, Permissions());
      final sub = c.listen(radarControllerProvider(voice), (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      final id = m.starts.single.id;
      expect(c.read(radarControllerProvider(voice)).phase, noHosts ? RadarPhase.noHosts : RadarPhase.failed);
      m.startFailure = null;
      await c.read(radarControllerProvider(voice).notifier).start();
      expect(m.starts.last.id == id, !noHosts);
    });
  }
  test('leaving during explicit cancellation shares the in-flight request', () async {
    final m = Matches()
      ..gate = Completer<QuickMatchResult>()
      ..cancelGate = Completer<void>();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    await pumpEventQueue();
    final ctrl = c.read(radarControllerProvider(voice).notifier);
    final cancelling = ctrl.cancel();
    ctrl.leave();
    sub.close();
    await pumpEventQueue();
    expect(m.cancellations, hasLength(1));
    m.cancelGate!.complete();
    await cancelling;
    await pumpEventQueue();
    expect(c.read(pendingQuickMatchCancellationsProvider), isEmpty);
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
  });
  test('confirmed cancellation is not repeated on disposal', () async {
    final m = Matches()..gate = Completer<QuickMatchResult>();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    await pumpEventQueue();
    await c.read(radarControllerProvider(voice).notifier).cancel();
    sub.close();
    await pumpEventQueue();
    expect(m.cancellations, hasLength(1));
    expect(c.read(pendingQuickMatchCancellationsProvider), isEmpty);
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
  });
  test('ended retry result stays on recovery and next retry uses a fresh attempt', () async {
    final m = Matches()..gate = Completer<QuickMatchResult>();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final id = m.starts.single.id;
    m.gate!.complete(result(MatchMode.voice, status: CallStatus.ended));
    await pumpEventQueue();
    final state = c.read(radarControllerProvider(voice));
    expect(state.phase, RadarPhase.failed);
    expect((state.failure as ApiFailure).code, 'QUICK_MATCH_ENDED');
    expect(state.callId, isNull);
    expect(c.read(pendingQuickMatchesProvider), isEmpty);
    m.gate = null;
    await c.read(radarControllerProvider(voice).notifier).start();
    expect(m.starts.last.id, isNot(id));
    expect(c.read(radarControllerProvider(voice)).phase, RadarPhase.matched);
  });
  test('preferences refresh retains selected languages through loading and failure', () async {
    final m = Matches();
    final c = setup(m, Permissions());
    final sub = c.listen(quickMatchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final ctrl = c.read(quickMatchControllerProvider.notifier);
    ctrl.select(MatchMode.video);
    ctrl.setMatchLanguages(false);
    m.preferencesFailure = const NetworkFailure();
    final loading = ctrl.load();
    expect(c.read(quickMatchControllerProvider).languages, ['hi']);
    await loading;
    final state = c.read(quickMatchControllerProvider);
    expect(state.languages, ['hi']);
    expect(state.selected, MatchMode.video);
    expect(state.matchLanguages, isFalse);
    expect(state.failure, isA<NetworkFailure>());
  });
  test('disposed cancellation failures remain queued for foreground recovery', () async {
    final m = Matches()
      ..gate = Completer<QuickMatchResult>()
      ..cancelFailure = const NetworkFailure();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    await pumpEventQueue();
    final id = m.starts.single.id;
    sub.close();
    await pumpEventQueue();
    expect(c.read(pendingQuickMatchesProvider), contains(id));
    expect(c.read(pendingQuickMatchCancellationsProvider), contains(id));
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
  });
  test('disposing cancels the allocation and ignores late responses', () async {
    final m = Matches()..gate = Completer<QuickMatchResult>();
    final c = setup(m, Permissions());
    final sub = c.listen(radarControllerProvider(voice), (_, _) {});
    await pumpEventQueue();
    sub.close();
    await pumpEventQueue();
    expect(m.cancellations.single, m.starts.single.id);
    m.gate!.complete(result(MatchMode.voice));
    await pumpEventQueue();
    expect(c.read(pendingQuickMatchesProvider), isEmpty);
  });
}
