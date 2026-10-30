import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/calls/data/calls_repository.dart';
import 'package:frndu_mobile/features/calls/in_call/call_media.dart';
import 'package:frndu_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:frndu_mobile/features/calls/in_call/in_call_screen.dart';
import 'package:frndu_mobile/features/calls/low_balance/low_balance_controller.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

final _start = DateTime.utc(2026, 10, 27, 12);

CallSession _call({String mode = 'video', String status = 'ACTIVE'}) => CallSession.fromJson(
  Json({
    'id': 'CALL-1',
    'mode': mode,
    'status': status,
    'peer': {'id': 'HST-1', 'name': 'Priya', 'verified': true},
    'ring_timeout_s': 30,
    'rate_per_minute': 80,
    'started_at': _start.toIso8601String(),
    if (status == 'ENDED') 'end_reason': 'HUNG_UP',
  }),
);

class _Calls implements CallsRepository {
  _Calls(this.call);

  CallSession call;
  AppFailure? getFailure;
  AppFailure? endFailure;
  final ended = <String>[];

  @override
  Future<CallSession> get(String id) async {
    if (getFailure != null) throw getFailure!;
    return call;
  }

  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    ended.add(id);
    if (endFailure != null) throw endFailure!;
    return call;
  }

  @override
  Future<CallSession> start({required String hostId, required CallKind kind}) => throw UnimplementedError();

  @override
  Future<CallSession> accept(String id, {CallKind? kind}) => throw UnimplementedError();

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) => throw UnimplementedError();

  @override
  Future<CallSummary> getSummary(String id) => throw UnimplementedError();

  @override
  Future<void> rate(String id, CallRating rating) => throw UnimplementedError();
}

class _Store implements StoreRepository {
  @override
  Future<StoreCatalog> catalog({bool inCall = false}) async => StoreCatalog(
    balance: 10,
    bundles: [
      if (inCall)
        const StoreBundle(
          id: 'M50',
          diamonds: 50,
          bonusPercent: 0,
          price: Money(amountMinor: 49, currency: 'USD'),
          vip: false,
        ),
    ],
  );
}

class _Purchases implements StorePurchases {
  final completer = Completer<String>();

  @override
  Future<String> purchase(String bundleId) => completer.future;
}

({ProviderContainer c, _Calls calls, CallEventBus events, NoCallMedia media}) _setup({CallSession? call}) {
  final calls = _Calls(call ?? _call());
  final events = CallEventBus();
  final media = NoCallMedia();
  final c = ProviderContainer(
    overrides: [
      callsRepositoryProvider.overrideWithValue(calls),
      callEventsProvider.overrideWithValue(events),
      callMediaProvider.overrideWithValue(media),
      clockProvider.overrideWithValue(() => _start.add(const Duration(minutes: 3, seconds: 25))),
    ],
  );
  addTearDown(() async {
    c.dispose();
    await events.close();
    await media.close();
  });
  c.listen(inCallControllerProvider('CALL-1'), (_, _) {});
  return (c: c, calls: calls, events: events, media: media);
}

InCallLive _live(ProviderContainer c) => c.read(inCallControllerProvider('CALL-1')) as InCallLive;

void main() {
  group('CallBilling event', () {
    test('parses and is low from 2 minutes left or during the grace period', () {
      final low =
          CallEvent.fromJson(Json({'type': 'call.billing', 'call_id': 'CALL-1', 'balance': 120, 'minutes_left': 2}))!
              as CallBilling;
      expect(low.low, isTrue);
      expect(low.graceSeconds, isNull);
      final ok =
          CallEvent.fromJson(Json({'type': 'call.billing', 'call_id': 'CALL-1', 'balance': 800, 'minutes_left': 10}))!
              as CallBilling;
      expect(ok.low, isFalse);
      final grace =
          CallEvent.fromJson(
                Json({
                  'type': 'call.billing',
                  'call_id': 'CALL-1',
                  'balance': 0,
                  'minutes_left': 0,
                  'grace_seconds': 12,
                }),
              )!
              as CallBilling;
      expect(grace.graceSeconds, 12);
      expect(grace.low, isTrue);
    });

    test('a billing event without a balance is a ContractFailure', () {
      expect(
        () => CallEvent.fromJson(Json({'type': 'call.billing', 'call_id': 'CALL-1', 'minutes_left': 2})),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  group('InCallController', () {
    test('loads the call with the elapsed time since media went up', () async {
      final s = _setup();
      await pumpEventQueue();
      expect(_live(s.c).elapsed, const Duration(minutes: 3, seconds: 25));
      expect(_live(s.c).ended, isFalse);
    });

    test('a call that already ended goes straight to ended', () async {
      final s = _setup(call: _call(status: 'ENDED'));
      await pumpEventQueue();
      expect(_live(s.c).ended, isTrue);
    });

    test('a failed load can be retried', () async {
      final calls = _Calls(_call())..getFailure = const NetworkFailure();
      final c = ProviderContainer(
        overrides: [
          callsRepositoryProvider.overrideWithValue(calls),
          callEventsProvider.overrideWithValue(const NoCallEvents()),
          callMediaProvider.overrideWithValue(NoCallMedia()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(inCallControllerProvider('CALL-1'), (_, _) {});
      await pumpEventQueue();
      expect(c.read(inCallControllerProvider('CALL-1')), isA<InCallFailed>());
      calls.getFailure = null;
      await c.read(inCallControllerProvider('CALL-1').notifier).load();
      expect(c.read(inCallControllerProvider('CALL-1')), isA<InCallLive>());
    });

    test('billing, moderation and the end event update the state', () async {
      final s = _setup();
      await pumpEventQueue();
      s.events.add(const CallBilling('CALL-1', balance: 60, minutesLeft: 1));
      await pumpEventQueue();
      expect(_live(s.c).billing!.low, isTrue);

      s.events.add(const ModerationWarning('CALL-1', ModerationLevel.warning));
      await pumpEventQueue();
      expect(_live(s.c).moderation, ModerationLevel.warning);
      s.c.read(inCallControllerProvider('CALL-1').notifier).acknowledgeModeration();
      expect(_live(s.c).moderation, isNull);

      // Another call's events are ignored.
      s.events.add(const CallEnded('CALL-2', CallEndReason.hungUp));
      await pumpEventQueue();
      expect(_live(s.c).ended, isFalse);

      s.events.add(const CallEnded('CALL-1', CallEndReason.hungUp));
      await pumpEventQueue();
      expect(_live(s.c).ended, isTrue);
    });

    test('moderation termination ends the call and keeps the 38 overlay', () async {
      final s = _setup();
      await pumpEventQueue();
      s.events.add(const ModerationWarning('CALL-1', ModerationLevel.terminated));
      await pumpEventQueue();
      expect(_live(s.c).ended, isTrue);
      expect(_live(s.c).moderation, ModerationLevel.terminated);
      s.c.read(inCallControllerProvider('CALL-1').notifier).acknowledgeModeration();
      expect(_live(s.c).moderation, ModerationLevel.terminated);
    });

    test('media controls go through CallMedia and come back as state', () async {
      final s = _setup();
      await pumpEventQueue();
      final ctrl = s.c.read(inCallControllerProvider('CALL-1').notifier);
      await ctrl.toggleMute();
      await ctrl.toggleCamera();
      await ctrl.toggleSpeaker();
      await pumpEventQueue();
      final m = _live(s.c).media;
      expect(m.muted, isTrue);
      expect(m.cameraOn, isFalse);
      expect(m.route, AudioRoute.speaker);
    });

    test('end hangs up once, and still ends when the request fails', () async {
      final s = _setup();
      s.calls.endFailure = const NetworkFailure();
      await pumpEventQueue();
      final ctrl = s.c.read(inCallControllerProvider('CALL-1').notifier);
      await Future.wait([ctrl.end(), ctrl.end()]);
      expect(s.calls.ended, ['CALL-1']);
      expect(_live(s.c).ended, isTrue);
    });
  });

  group('LowBalanceController', () {
    test('loads the in-call bundles; a purchase returns the diamonds added; a second tap is ignored', () async {
      final purchases = _Purchases();
      final c = ProviderContainer(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(purchases),
        ],
      );
      addTearDown(c.dispose);
      c.listen(lowBalanceControllerProvider, (_, _) {});
      await pumpEventQueue();
      final ready = c.read(lowBalanceControllerProvider) as LowBalanceReady;
      expect(ready.bundles.single.id, 'M50');
      final ctrl = c.read(lowBalanceControllerProvider.notifier);
      final first = ctrl.buy(ready.bundles.single);
      expect((c.read(lowBalanceControllerProvider) as LowBalanceReady).purchasing, 'M50');
      expect(await ctrl.buy(ready.bundles.single), isNull);
      purchases.completer.complete('ORD-1');
      expect(await first, (orderId: 'ORD-1', diamonds: 50));
    });

    test('a failed purchase shows the failed state', () async {
      final purchases = _Purchases();
      final c = ProviderContainer(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(purchases),
        ],
      );
      addTearDown(c.dispose);
      c.listen(lowBalanceControllerProvider, (_, _) {});
      await pumpEventQueue();
      final b = (c.read(lowBalanceControllerProvider) as LowBalanceReady).bundles.single;
      final pending = c.read(lowBalanceControllerProvider.notifier).buy(b);
      purchases.completer.completeError(const UnexpectedFailure('declined'));
      expect(await pending, isNull);
      expect((c.read(lowBalanceControllerProvider) as LowBalanceReady).failed, isTrue);
    });
  });

  testWidgets('a voice call shows 20; End Call opens 23 for the call', (t) async {
    await loadAppFonts();
    // A phone-sized view, so the controls at the bottom are on screen.
    t.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final calls = _Calls(_call(mode: 'voice'));
    final router = GoRouter(
      initialLocation: '/screen/20?call=CALL-1',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => switch (state.pathParameters['id']) {
            '19' || '20' => InCallScreen(params: state.uri.queryParameters),
            final id => Text('screen $id ${state.uri.queryParameters}'),
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    final media = NoCallMedia();
    addTearDown(media.close);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          callsRepositoryProvider.overrideWithValue(calls),
          callEventsProvider.overrideWithValue(const NoCallEvents()),
          callMediaProvider.overrideWithValue(media),
          clockProvider.overrideWithValue(() => _start.add(const Duration(seconds: 5))),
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
    expect(find.text('Priya'), findsOneWidget);
    expect(find.text('00:05'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('End Call'));
    await t.pump();
    await t.pump();
    expect(calls.ended, ['CALL-1']);
    expect(find.text('screen 23 {call: CALL-1}'), findsOneWidget);
  });

  group('reporting from a video call (39 above 19)', () {
    Future<(_Calls, CallEventBus)> pump(WidgetTester t) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final calls = _Calls(_call());
      final bus = CallEventBus();
      addTearDown(bus.close);
      final router = GoRouter(
        initialLocation: '/screen/19?call=CALL-1',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (context, state) => switch (state.pathParameters['id']) {
              '19' || '20' => InCallScreen(params: state.uri.queryParameters),
              // 39 stands in: Done of a filed call report pops true, Close pops nothing.
              '39' => Scaffold(
                body: Column(
                  children: [
                    Text('screen 39 ${state.uri.queryParameters}'),
                    TextButton(onPressed: () => context.pop(true), child: const Text('done')),
                    TextButton(onPressed: () => context.pop(), child: const Text('close')),
                  ],
                ),
              ),
              final id => Text('screen $id ${state.uri.queryParameters}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      final media = NoCallMedia();
      addTearDown(media.close);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            callsRepositoryProvider.overrideWithValue(calls),
            callEventsProvider.overrideWithValue(bus),
            callMediaProvider.overrideWithValue(media),
            clockProvider.overrideWithValue(() => _start.add(const Duration(seconds: 5))),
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
      await t.tap(find.bySemanticsLabel('Safety'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel('Report or block'));
      await t.pumpAndSettle();
      expect(find.text('screen 39 {call: CALL-1}'), findsOneWidget);
      return (calls, bus);
    }

    testWidgets('a filed report ends the call and goes home', (t) async {
      final (calls, _) = await pump(t);
      await t.tap(find.text('done'));
      await t.pumpAndSettle();
      expect(calls.ended, ['CALL-1'], reason: 'POST /calls/{id}/end, or billing goes on');
      expect(find.text('screen 13 {}'), findsOneWidget);
    });

    testWidgets('the other side hanging up waits for 39, then 23 opens', (t) async {
      final (calls, bus) = await pump(t);
      bus.add(const CallEnded('CALL-1', CallEndReason.hungUp));
      await t.pumpAndSettle();
      expect(find.text('screen 39 {call: CALL-1}'), findsOneWidget, reason: 'the report is not thrown away');
      await t.tap(find.text('close'));
      await t.pumpAndSettle();
      expect(find.text('screen 23 {call: CALL-1}'), findsOneWidget);
      expect(calls.ended, isEmpty);
    });

    testWidgets('closed without a report, the call goes on', (t) async {
      final (calls, _) = await pump(t);
      await t.tap(find.text('close'));
      await t.pumpAndSettle();
      expect(find.text('Priya'), findsOneWidget);
      expect(calls.ended, isEmpty);
    });
  });
}
