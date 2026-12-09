import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_controller.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_screen.dart';
import 'package:dilki_mobile/features/calls/ended/pending_ratings.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

class _FakeEndedCalls implements CallsRepository {
  _FakeEndedCalls({required this.summary});

  CallSummary summary;
  AppFailure? summaryFailure;
  AppFailure? rateFailure;
  final log = <String>[];
  Completer<void>? rateGate;
  CallRating? submittedRating;

  @override
  Future<CallSession> start({required String hostId, required CallKind kind}) => throw UnimplementedError();

  @override
  Future<CallSession> get(String id) => throw UnimplementedError();

  @override
  Future<CallSession> accept(String id) => throw UnimplementedError();

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) => throw UnimplementedError();

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) => throw UnimplementedError();

  @override
  Future<CallSummary> getSummary(String id) async {
    log.add('getSummary $id');
    if (summaryFailure != null) throw summaryFailure!;
    return summary;
  }

  @override
  Future<void> rate(String id, CallRating rating) async {
    submittedRating = rating;
    log.add('rate $id ${rating.stars} stars ${rating.toJson()['tags']} ${rating.toJson()['comment']}');
    if (rateGate != null) await rateGate!.future;
    if (rateFailure != null) throw rateFailure!;
  }

  @override
  Future<VideoUpgrade> requestVideo(String id) => throw UnimplementedError();

  @override
  Future<void> cancelVideoRequest(String id, {String? upgradeId}) => throw UnimplementedError();

  @override
  Future<CallSession> acceptVideoRequest(String id, {String? upgradeId}) => throw UnimplementedError();

  @override
  Future<void> declineVideoRequest(String id, {bool timedOut = false, String? upgradeId}) => throw UnimplementedError();
}

CallSummary _testSummary({CallRole role = CallRole.user, bool short = false}) => CallSummary(
  callId: 'CALL-1',
  role: role,
  counterpart: const CallSummaryPeer(name: 'Priya'),
  durationSeconds: short ? 24 : 760,
  diamondsSpent: role == CallRole.user ? 480 : null,
  rateable: role == CallRole.user && !short,
  hostEarnings: role == CallRole.host
      ? const HostEarnings(grossDiamonds: 1016, commissionPercent: 30, commissionDiamonds: 305, netDiamonds: 711)
      : null,
);

void main() {
  test('pending ratings clear on account change and an old send cannot remove a replacement', () async {
    final repo = _FakeEndedCalls(summary: _testSummary())..rateGate = Completer<void>();
    final c = ProviderContainer(
      overrides: [
        callsRepositoryProvider.overrideWithValue(repo),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    addTearDown(c.dispose);
    SessionInfo session(String id) => SessionInfo(
      status: AccountStatus.active,
      role: UserRole.user,
      onboardingStep: OnboardingStep.done,
      legalAcceptanceRequired: false,
      strikePending: false,
      raw: {'account_id': id},
    );
    c.read(sessionProvider.notifier).set(session('account-a'));
    c.listen(pendingRatingsProvider, (_, _) {});
    final queue = c.read(pendingRatingsProvider.notifier)..queue('call', const CallRating(stars: 5));
    final oldSend = queue.flush();
    await pumpEventQueue();
    c.read(sessionProvider.notifier).set(session('account-b'));
    await pumpEventQueue();
    expect(c.read(pendingRatingsProvider), isEmpty);
    c.read(pendingRatingsProvider.notifier).queue('call', const CallRating(stars: 3));
    repo.rateGate!.complete();
    await oldSend;
    expect(c.read(pendingRatingsProvider)['call']?.stars, 3);
    c.read(sessionProvider.notifier).clear();
    await pumpEventQueue();
    expect(c.read(pendingRatingsProvider), isEmpty);
  });

  group('CallSummary JSON Contract', () {
    test('valid user summary deserialization', () {
      final json = Json({
        'call_id': 'CALL-1',
        'role': 'USER',
        'counterpart': {'name': 'Priya', 'photo_url': 'http://example.com/p.jpg'},
        'duration_seconds': 760,
        'diamonds_spent': 480,
        'rateable': true,
      });
      final s = CallSummary.fromJson(json);
      expect(s.callId, 'CALL-1');
      expect(s.role, CallRole.user);
      expect(s.counterpart.name, 'Priya');
      expect(s.diamondsSpent, 480);
      expect(s.rateable, isTrue);
    });

    test('valid host summary deserialization', () {
      final json = Json({
        'call_id': 'CALL-1',
        'role': 'HOST',
        'counterpart': {'name': 'Rohan_K'},
        'duration_seconds': 760,
        'rateable': false,
        'gross_diamonds': 1016,
        'commission_percent': 30,
        'commission_diamonds': 305,
        'net_diamonds': 711,
      });
      final s = CallSummary.fromJson(json);
      expect(s.role, CallRole.host);
      expect(s.hostEarnings!.grossDiamonds, 1016);
      expect(s.hostEarnings!.commissionPercent, 30);
      expect(s.hostEarnings!.commissionDiamonds, 305);
      expect(s.hostEarnings!.netDiamonds, 711);
      expect(s.diamondsSpent, isNull);
    });

    test('unknown role throws ContractFailure', () {
      final json = Json({
        'call_id': 'CALL-1',
        'role': 'ADMIN',
        'counterpart': {'name': 'Priya'},
        'duration_seconds': 760,
        'rateable': true,
      });
      expect(() => CallSummary.fromJson(json), throwsA(isA<ContractFailure>()));
    });

    test('rating body sends wire tags in a fixed order and drops a blank comment', () {
      const rating = CallRating(stars: 4, tags: {CallTag.polite, CallTag.friendly}, comment: '  ');
      expect(rating.toJson(), {
        'stars': 4,
        'tags': ['FRIENDLY', 'POLITE'],
        'add_friend': false,
        'add_favorite': false,
      });
    });

    test('missing required user field throws ContractFailure', () {
      final json = Json({
        'call_id': 'CALL-1',
        'role': 'USER',
        'counterpart': {'name': 'Priya'},
        'duration_seconds': 760,
        'rateable': true,
      });
      expect(() => CallSummary.fromJson(json), throwsA(isA<ContractFailure>()));
    });

    test('missing required host fields throws ContractFailure', () {
      final json = Json({
        'call_id': 'CALL-1',
        'role': 'HOST',
        'counterpart': {'name': 'Rohan_K'},
        'duration_seconds': 760,
        'rateable': false,
        'gross_diamonds': 1016,
      });
      expect(() => CallSummary.fromJson(json), throwsA(isA<ContractFailure>()));
    });
  });

  group('CallEndedController Transitions', () {
    test('loads summary and updates rating, tags, comment, toggles', () async {
      final repo = _FakeEndedCalls(summary: _testSummary());
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(callEndedControllerProvider('CALL-1'), (_, _) {});
      addTearDown(sub.close);

      expect(container.read(callEndedControllerProvider('CALL-1')), isA<CallEndedLoading>());
      await Future<void>.delayed(Duration.zero);

      final loaded = container.read(callEndedControllerProvider('CALL-1'));
      expect(loaded, isA<CallEndedLoaded>());

      final ctrl = container.read(callEndedControllerProvider('CALL-1').notifier);
      ctrl
        ..setRating(5)
        ..toggleTag(CallTag.friendly)
        ..toggleFriend()
        ..toggleFavorite();

      final state = container.read(callEndedControllerProvider('CALL-1')) as CallEndedLoaded;
      expect(state.rating, 5);
      expect(state.tags, {CallTag.friendly});
      expect(state.addFriend, isTrue);
      expect(state.addFavorite, isTrue);

      await ctrl.submit('Great chat');
      expect(repo.log, contains('rate CALL-1 5 stars [FRIENDLY] Great chat'));
      final submittedState = container.read(callEndedControllerProvider('CALL-1')) as CallEndedLoaded;
      expect(submittedState.done, isTrue);
    });

    test('a server error shows the error banner and keeps the user on the screen', () async {
      final repo = _FakeEndedCalls(summary: _testSummary())
        ..rateFailure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(callEndedControllerProvider('CALL-1'), (_, _) {});
      await Future<void>.delayed(Duration.zero);
      final ctrl = container.read(callEndedControllerProvider('CALL-1').notifier)..setRating(4);
      await ctrl.submit('');
      final state = container.read(callEndedControllerProvider('CALL-1')) as CallEndedLoaded;
      expect(state.banner, EndedBannerKind.error);
      expect(state.done, isFalse);
      expect(state.submitting, isFalse);
    });

    test('a failed summary load can be retried', () async {
      final repo = _FakeEndedCalls(summary: _testSummary())..summaryFailure = const NetworkFailure();
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(callEndedControllerProvider('CALL-1'), (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(callEndedControllerProvider('CALL-1')), isA<CallEndedFailed>());
      repo.summaryFailure = null;
      await container.read(callEndedControllerProvider('CALL-1').notifier).load();
      expect(container.read(callEndedControllerProvider('CALL-1')), isA<CallEndedLoaded>());
    });

    test('offline: the rating goes to the app queue, the screen leaves, and it is sent when back online', () async {
      final repo = _FakeEndedCalls(summary: _testSummary());
      final online = StreamController<bool>();
      addTearDown(online.close);
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => online.stream),
        ],
      );
      addTearDown(container.dispose);
      container.listen(pendingRatingsProvider, (_, _) {});
      final sub = container.listen(callEndedControllerProvider('CALL-1'), (_, _) {});
      online.add(false);
      await pumpEventQueue();

      final ctrl = container.read(callEndedControllerProvider('CALL-1').notifier)..setRating(4);
      await ctrl.submit('');
      final state = container.read(callEndedControllerProvider('CALL-1')) as CallEndedLoaded;
      expect(state.done, isTrue);
      expect(state.banner, EndedBannerKind.offline);
      expect(container.read(pendingRatingsProvider).keys, ['CALL-1']);
      expect(repo.log.where((l) => l.startsWith('rate')), isEmpty);

      // The user left: the screen's controller is gone, the queue is not.
      sub.close();
      await pumpEventQueue();
      online.add(true);
      await pumpEventQueue();
      expect(repo.log.where((l) => l.startsWith('rate')), ['rate CALL-1 4 stars [] null']);
      expect(container.read(pendingRatingsProvider), isEmpty);
    });

    test('a rating that fails on the connection stays queued; a refusal drops it', () async {
      final repo = _FakeEndedCalls(summary: _testSummary())..rateFailure = const NetworkFailure();
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(pendingRatingsProvider, (_, _) {});
      final queue = container.read(pendingRatingsProvider.notifier)..queue('CALL-1', const CallRating(stars: 5));
      await queue.flush();
      expect(container.read(pendingRatingsProvider).keys, ['CALL-1']);
      repo.rateFailure = const ApiFailure(status: 400, code: 'VALIDATION_FAILED');
      await queue.flush();
      expect(container.read(pendingRatingsProvider), isEmpty);
    });

    test('a dropped connection while sending also hands the rating to the queue', () async {
      final repo = _FakeEndedCalls(summary: _testSummary())..rateFailure = const NetworkFailure();
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(pendingRatingsProvider, (_, _) {});
      container.listen(callEndedControllerProvider('CALL-1'), (_, _) {});
      await pumpEventQueue();
      final ctrl = container.read(callEndedControllerProvider('CALL-1').notifier)..setRating(3);
      await ctrl.submit('ok');
      expect((container.read(callEndedControllerProvider('CALL-1')) as CallEndedLoaded).done, isTrue);
      expect(container.read(pendingRatingsProvider).keys, ['CALL-1']);
    });
  });

  group('CallEndedScreen Widget', () {
    testWidgets('Favorite stays unavailable without stars and submits with a chosen rating', (t) async {
      await loadAppFonts();
      final repo = _FakeEndedCalls(summary: _testSummary());
      final container = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(repo),
          chatAccountProvider.overrideWithValue('test-account'),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);
      final router = GoRouter(
        initialLocation: '/screen/23?call=CALL-1',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '23' => CallEndedScreen(params: state.uri.queryParameters),
              _ => Text('screen ${state.pathParameters['id']}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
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
      await t.pumpAndSettle();
      final l = lookupAppLocalizations(const Locale('en'));
      final favorite = find.text(l.endedAddToFavorites);
      await t.ensureVisible(favorite);
      await t.tap(favorite);
      await t.pump();
      final provider = callEndedControllerProvider('CALL-1');
      expect((container.read(provider) as CallEndedLoaded).rating, 0);
      expect((container.read(provider) as CallEndedLoaded).addFavorite, isFalse);
      expect(repo.submittedRating, isNull);
      final star = find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == l.endedStarLabel(5));
      await t.ensureVisible(star);
      await t.tap(star);
      await t.pump();
      await t.ensureVisible(favorite);
      await t.tap(favorite);
      await t.pump();
      expect((container.read(provider) as CallEndedLoaded).addFavorite, isTrue);
      final submit = find.text(l.endedSubmit);
      await t.ensureVisible(submit);
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(repo.submittedRating?.stars, 5);
      expect(repo.submittedRating?.addFavorite, isTrue);
      expect(router.state.uri.toString(), '/screen/13');
    });

    testWidgets('renders user summary and taps Done/Close to navigate to 13', (t) async {
      await loadAppFonts();
      final repo = _FakeEndedCalls(summary: _testSummary(short: true));
      final router = GoRouter(
        initialLocation: '/screen/23?call=CALL-1',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '23' => CallEndedScreen(params: state.uri.queryParameters),
              _ => Text('screen ${state.pathParameters['id']}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            callsRepositoryProvider.overrideWithValue(repo),
            chatAccountProvider.overrideWithValue('test-account'),
            onlineProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pump();
      await t.pump();

      expect(find.text('Call ended'), findsOneWidget);
      expect(find.text('Priya'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      await t.tap(find.text('Done'));
      await t.pump();
      await t.pump();
      expect(router.state.uri.toString(), '/screen/13');
    });
  });
}
