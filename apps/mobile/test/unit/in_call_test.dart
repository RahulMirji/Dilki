import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_controller.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_screen.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_controller.dart';
import 'package:dilki_mobile/features/calls/low_balance/low_balance_widgets.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/conversation/in_call_chat_sheet.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

final _start = DateTime.utc(2026, 10, 27, 12);

CallSession _call({
  String mode = 'video',
  String status = 'ACTIVE',
  bool host = false,
  bool nonBillable = false,
  bool paid = false,
  Map<String, Object?>? billing,
  Map<String, Object?>? upgrade,
}) => CallSession.fromJson(
  Json({
    'id': 'CALL-1',
    'mode': mode,
    'status': status,
    'peer': {'id': host ? 'USR-1' : 'HST-1', 'name': host ? 'Rohan_K' : 'Priya', 'verified': !host},
    'ring_timeout_s': 30,
    if (!host && !nonBillable) 'rate_per_minute': mode == 'voice' ? 40 : 80,
    if (!host && !nonBillable && mode == 'voice') 'video_rate_per_minute': 80,
    if (paid) 'billing_mode': 'PAID_TEST' else if (nonBillable) 'billing_mode': 'NON_BILLABLE',
    'billing': ?billing,
    if (nonBillable || paid) 'can_request_video': true,
    if (nonBillable || paid) 'role': host ? 'HOST' : 'USER',
    'upgrade': ?upgrade,
    'started_at': _start.toIso8601String(),
    if (status == 'ENDED') 'end_reason': 'HUNG_UP',
  }),
);

Map<String, Object?> _upgrade(String status, {String id = 'UPG-1', int left = 2}) => {
  'id': id,
  'status': status,
  'video_rate_per_minute': 80,
  if (status == 'PENDING') 'expires_in_s': 15,
  'host_net_per_minute': 56,
  'requests_left': left,
};

class _Calls implements CallsRepository {
  _Calls(this.call);

  CallSession call;
  AppFailure? getFailure;
  AppFailure? endFailure;
  final ended = <String>[];

  /// What POST /upgrade-video answers (or throws) next.
  Object upgradeAnswer = VideoUpgrade.fromJson(Json(_upgrade('PENDING')));
  Completer<void>? upgradeGate;
  bool failCancel = false;
  final upgradeCalls = <String>[];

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
  Future<CallSession> accept(String id) => throw UnimplementedError();

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) => throw UnimplementedError();

  @override
  Future<CallSummary> getSummary(String id) => throw UnimplementedError();

  @override
  Future<void> rate(String id, CallRating rating) => throw UnimplementedError();

  @override
  Future<VideoUpgrade> requestVideo(String id) async {
    upgradeCalls.add('request');
    await upgradeGate?.future;
    final a = upgradeAnswer;
    if (a is AppFailure) throw a;
    return a as VideoUpgrade;
  }

  @override
  Future<void> cancelVideoRequest(String id, {String? upgradeId}) async {
    upgradeCalls.add('cancel');
    if (failCancel) throw const NetworkFailure();
  }

  @override
  Future<CallSession> acceptVideoRequest(String id, {String? upgradeId}) async {
    upgradeCalls.add('accept');
    return _call(host: true);
  }

  @override
  Future<void> declineVideoRequest(String id, {bool timedOut = false, String? upgradeId}) async =>
      upgradeCalls.add(timedOut ? 'timeout' : 'decline');
}

class _Camera implements CameraPermission {
  _Camera(this.access);

  CameraAccess access;
  var settingsOpened = 0;

  @override
  Future<CameraAccess> status() async => access;

  @override
  Future<CameraAccess> request() async => access;

  @override
  Future<void> openSettings() async => settingsOpened++;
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

class _VerifiedOrders implements PaymentOrderRepository {
  const _VerifiedOrders([this.status = PaymentOrderStatus.succeeded]);
  final PaymentOrderStatus status;
  @override
  Future<PaymentOrder> getOrder(String id) async => PaymentOrder(id: id, status: status, diamonds: 50, newBalance: 60);
}

class _UnreadableOrders implements PaymentOrderRepository {
  @override
  Future<PaymentOrder> getOrder(String id) async => throw const NetworkFailure();
}

class _ChatStorage implements ChatLocalStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class _InCallChats extends Fake implements ConversationRepository, ChatLifecycleRepository {
  final opened = <String>[];
  final sent = <({String thread, String key, String text})>[];
  final messagesRead = <String>[];
  final messagesStored = <ChatMessage>[];
  Completer<void>? sendGate;
  final meta = const ChatMeta(
    id: 'CHAT-1',
    peer: ChatPeer(id: 'HST-1', name: 'Priya', online: false),
    viewerIsHost: false,
    state: ChatThreadState.open,
    muted: false,
    freeTest: true,
  );

  @override
  Future<String> openHost(String hostId) async {
    opened.add(hostId);
    return meta.id;
  }

  @override
  Future<MessagePage> messages(String chatId, {String? cursor}) async {
    messagesRead.add(chatId);
    return MessagePage(meta: meta, items: List.of(messagesStored), nextCursor: null);
  }

  @override
  String newClientMsgId() => '10000000-0000-4000-8000-${(sent.length + 1).toString().padLeft(12, '0')}';

  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) async {
    sent.add((thread: chatId, key: clientMsgId, text: text));
    await sendGate?.future;
    final message = ChatMessage(
      id: 'M-${sent.length}',
      clientMsgId: clientMsgId,
      fromMe: true,
      text: text,
      createdAt: _start,
      status: MessageStatus.sent,
    );
    messagesStored.add(message);
    return SentMessage(message: message, meta: meta);
  }

  @override
  Future<void> acknowledge(String chatId, String messageId, {required bool read}) async {}
}

/// The test clock (moved by hand in the video request tests).
var _now = _start.add(const Duration(minutes: 3, seconds: 25));

({ProviderContainer c, _Calls calls, CallEventBus events, NoCallMedia media, _Camera camera}) _setup({
  CallSession? call,
  CameraAccess camera = CameraAccess.granted,
  Duration poll = const Duration(hours: 1),
}) {
  _now = _start.add(const Duration(minutes: 3, seconds: 25));
  final calls = _Calls(call ?? _call());
  final events = CallEventBus();
  final media = NoCallMedia();
  final cam = _Camera(camera);
  final c = ProviderContainer(
    overrides: [
      callsRepositoryProvider.overrideWithValue(calls),
      callEventsProvider.overrideWithValue(events),
      callMediaProvider.overrideWithValue(media),
      cameraPermissionProvider.overrideWithValue(cam),
      // Polls only when a test asks for one.
      videoUpgradePollProvider.overrideWithValue(poll),
      clockProvider.overrideWithValue(() => _now),
    ],
  );
  addTearDown(() async {
    c.dispose();
    await events.close();
    await media.close();
  });
  c.listen(inCallControllerProvider('CALL-1'), (_, _) {});
  return (c: c, calls: calls, events: events, media: media, camera: cam);
}

InCallLive _live(ProviderContainer c) => c.read(inCallControllerProvider('CALL-1')) as InCallLive;

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('paid reminder stays usable at 320px with enlarged ${locale.languageCode} text', (tester) async {
      await loadAppFonts();
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final calls = _Calls(
        _call(
          mode: 'voice',
          paid: true,
          billing: {'spendable_subunits': 0, 'seconds_left': 45, 'subunits_per_diamond': 300},
        ),
      );
      final media = NoCallMedia();
      addTearDown(media.close);
      final router = GoRouter(
        initialLocation: '/screen/20?call=CALL-1',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => InCallScreen(params: state.uri.queryParameters),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            callsRepositoryProvider.overrideWithValue(calls),
            callMediaProvider.overrideWithValue(media),
            chatAccountProvider.overrideWithValue('00000000-0000-4000-8000-000000000001'),
            callEventsProvider.overrideWithValue(const NoCallEvents()),
            videoUpgradePollProvider.overrideWithValue(const Duration(hours: 1)),
            clockProvider.overrideWithValue(() => _start),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('call-balance-reminder')), findsOneWidget);
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.callBalanceWarningSeconds(45)), findsOneWidget);
      await tester.ensureVisible(find.text(l.paymentCompactContinueCall));
      await tester.tap(find.text(l.paymentCompactContinueCall));
      await tester.pump();
      expect(find.byKey(const Key('call-balance-reminder')), findsNothing);
      expect(calls.ended, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('paid calls show three balance reminders, refresh their seconds and clear them on end', (tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    CallSession snapshot(int seconds, {String status = 'ACTIVE'}) => _call(
      mode: 'voice',
      paid: true,
      status: status,
      billing: {'spendable_subunits': 300, 'seconds_left': seconds, 'subunits_per_diamond': 300},
    );
    final calls = _Calls(snapshot(301));
    final router = GoRouter(
      initialLocation: '/screen/20?call=CALL-1',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => state.pathParameters['id'] == '23'
              ? const Scaffold(body: Text('Ended fixture'))
              : InCallScreen(params: state.uri.queryParameters),
        ),
      ],
    );
    addTearDown(router.dispose);
    final media = NoCallMedia();
    addTearDown(media.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          callsRepositoryProvider.overrideWithValue(calls),
          callMediaProvider.overrideWithValue(media),
          chatAccountProvider.overrideWithValue('00000000-0000-4000-8000-000000000001'),
          callEventsProvider.overrideWithValue(const NoCallEvents()),
          videoUpgradePollProvider.overrideWithValue(const Duration(seconds: 1)),
          clockProvider.overrideWithValue(() => _start.add(const Duration(seconds: 5))),
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(const StorePurchasesUnavailable()),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('call-balance-reminder')), findsNothing);
    for (final seconds in [300, 180, 60]) {
      calls.call = snapshot(seconds);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('call-balance-reminder')), findsOneWidget);
      expect(find.text('Add diamonds now'), findsOneWidget);
      expect(
        find.text('Your call ends in ${seconds ~/ 60} min 0 sec. Add diamonds now to keep talking.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      if (seconds == 300) {
        await tester.tap(find.text('Add diamonds now'));
        await tester.pumpAndSettle();
        expect(find.byType(LowBalanceSheet), findsOneWidget);
        Navigator.of(tester.element(find.byType(LowBalanceSheet))).pop();
        await tester.pumpAndSettle();
        expect(calls.ended, isEmpty);
      } else if (seconds != 60) {
        await tester.tap(find.text('Continue call'));
        await tester.pump();
        expect(find.byKey(const Key('call-balance-reminder')), findsNothing);
      }
    }
    calls.call = snapshot(35);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Your call ends in 35 sec. Add diamonds now to keep talking.'), findsOneWidget);
    calls.call = snapshot(0, status: 'ENDED');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('call-balance-reminder')), findsNothing);
    expect(find.text('Ended fixture'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('failed cancellation retains camera withdrawal even when host acceptance wins', () async {
    final s = _setup(
      call: _call(mode: 'voice', nonBillable: true),
      poll: const Duration(milliseconds: 20),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await s.c.read(inCallControllerProvider('CALL-1').notifier).requestVideo();
    expect(s.c.read(callCameraConsentProvider)['CALL-1'], isTrue);
    s.calls.failCancel = true;
    await s.c.read(inCallControllerProvider('CALL-1').notifier).cancelVideoRequest();
    expect(s.c.read(callCameraConsentProvider)['CALL-1'], isFalse);
    s.calls.call = _call(mode: 'voice', nonBillable: true, upgrade: _upgrade('PENDING'));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(s.calls.upgradeCalls.where((a) => a == 'cancel').length, greaterThan(1));
    s.calls.call = _call(mode: 'video', nonBillable: true, upgrade: _upgrade('ACCEPTED'));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(_live(s.c).call.kind, CallKind.video);
    expect(s.c.read(callCameraConsentProvider)['CALL-1'], isFalse);
    await s.c.read(inCallControllerProvider('CALL-1').notifier).toggleCamera();
    expect(s.c.read(callCameraConsentProvider)['CALL-1'], isTrue);
  });

  test('uncertain video request response is withdrawn when its committed server request is recovered', () async {
    final s = _setup(
      call: _call(mode: 'voice', nonBillable: true),
      poll: const Duration(milliseconds: 20),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    s.calls.upgradeAnswer = const NetworkFailure();
    await s.c.read(inCallControllerProvider('CALL-1').notifier).requestVideo();
    expect(s.c.read(callCameraConsentProvider)['CALL-1'], isFalse);
    s.calls.call = _call(mode: 'voice', nonBillable: true, upgrade: _upgrade('PENDING'));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(s.calls.upgradeCalls, contains('cancel'));
    expect(s.c.read(callVideoWithdrawalsProvider)['CALL-1'], 'UPG-1');
    expect(_live(s.c).videoAsk, isNull);
  });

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

  test('paid initial and upgraded snapshots retain current billing and clear absent billing', () async {
    final billing = <String, Object?>{
      'spendable_subunits': 100,
      'reserved_subunits': 25,
      'seconds_left': 32,
      'subunits_per_diamond': 300,
    };
    final s = _setup(
      call: _call(mode: 'voice', paid: true, billing: billing),
      poll: const Duration(milliseconds: 20),
    );
    await pumpEventQueue();
    expect(_live(s.c).billing?.balance, 100);
    expect(_live(s.c).billing?.minutesLeft, 0);
    s.calls.call = _call(mode: 'video', paid: true, billing: {...billing, 'spendable_subunits': 50});
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(_live(s.c).billing?.balance, 50);
    s.calls.call = _call(mode: 'video', paid: true);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(_live(s.c).billing, isNull);
  });
  test('paid video checks diamond denomination before requesting camera access', () async {
    final s = _setup(
      call: _call(
        mode: 'voice',
        paid: true,
        billing: {'spendable_subunits': 100, 'reserved_subunits': 25, 'seconds_left': 32, 'subunits_per_diamond': 300},
      ),
    );
    await pumpEventQueue();
    await s.c.read(inCallControllerProvider('CALL-1').notifier).requestVideo();
    expect(_live(s.c).notice?.kind, InCallNoticeKind.videoNeedsDiamonds);
    expect(s.calls.upgradeCalls, isEmpty);
  });
  test('paid video uses the quoted connected-interval minimum rather than a whole minute', () async {
    final s = _setup(
      call: _call(
        mode: 'voice',
        paid: true,
        billing: {
          'spendable_subunits': 300,
          'reserved_subunits': 0,
          'seconds_left': 6,
          'subunits_per_diamond': 300,
          'video_minimum_subunits': 300,
        },
      ),
    );
    await pumpEventQueue();
    await s.c.read(inCallControllerProvider('CALL-1').notifier).requestVideo();
    expect(_live(s.c).notice?.kind, isNot(InCallNoticeKind.videoNeedsDiamonds));
    expect(s.calls.upgradeCalls, isNotEmpty);
  });

  group('switching a voice call to video (20.1, the caller)', () {
    InCallController ctrl(ProviderContainer c) => c.read(inCallControllerProvider('CALL-1').notifier);

    test('the caller of a voice call sees Request Video; the host and video calls do not', () async {
      var s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      expect(_live(s.c).showsRequestVideo, isTrue);
      s = _setup(call: _call(mode: 'voice', host: true));
      await pumpEventQueue();
      expect(_live(s.c).showsRequestVideo, isFalse);
      s = _setup();
      await pumpEventQueue();
      expect(_live(s.c).showsRequestVideo, isFalse);
    });

    test('a request waits with a 15 s deadline; accepted, the call is video at the video rate', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      final ask = _live(s.c).videoAsk!;
      expect(ask.upgrade!.pending, isTrue);
      expect(ask.deadline, _now.add(const Duration(seconds: 15)));
      expect(_live(s.c).videoRequestsLeft, 2);
      expect(_live(s.c).canRequestVideoAt(_now), isFalse, reason: 'one request at a time');
      expect(_live(s.c).call.kind, CallKind.voice, reason: 'no video before the host accepts');

      s.events.add(CallUpgradeChanged('CALL-1', VideoUpgrade.fromJson(Json(_upgrade('ACCEPTED')))));
      await pumpEventQueue();
      final live = _live(s.c);
      expect(live.call.kind, CallKind.video);
      expect(live.call.ratePerMinute, 80);
      expect(live.videoAsk, isNull);
      expect(live.notice!.kind, InCallNoticeKind.videoStarted);
    });

    test('declined: "Host prefers voice only" and Request Video waits 60 s', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      s.events.add(CallUpgradeChanged('CALL-1', VideoUpgrade.fromJson(Json(_upgrade('DECLINED')))));
      await pumpEventQueue();
      var live = _live(s.c);
      expect(live.videoAsk, isNull);
      expect(live.call.kind, CallKind.voice);
      expect(live.notice!.kind, InCallNoticeKind.videoDeclined);
      expect(live.canRequestVideoAt(_now.add(const Duration(seconds: 59))), isFalse);
      expect(live.canRequestVideoAt(_now.add(const Duration(seconds: 60))), isTrue);

      // A late answer to another request changes nothing.
      _now = _now.add(const Duration(seconds: 60));
      await ctrl(s.c).requestVideo();
      s.events.add(CallUpgradeChanged('CALL-1', VideoUpgrade.fromJson(Json(_upgrade('ACCEPTED', id: 'UPG-0')))));
      await pumpEventQueue();
      live = _live(s.c);
      expect(live.call.kind, CallKind.voice);
      expect(live.videoAsk, isNotNull);
    });

    test('no answer: the caller stops waiting after the deadline, with the timed-out toast', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      _now = _now.add(const Duration(seconds: 19));
      // The 1 s tick checks the deadline.
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      final live = _live(s.c);
      expect(live.videoAsk, isNull);
      expect(live.notice!.kind, InCallNoticeKind.videoTimedOut);
      expect(live.canRequestVideoAt(_now), isFalse);
    });

    test('Cancel request closes 20.1 at once and withdraws it', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      await ctrl(s.c).cancelVideoRequest();
      expect(_live(s.c).videoAsk, isNull);
      expect(s.calls.upgradeCalls, ['request', 'cancel']);
      expect(_live(s.c).canRequestVideoAt(_now), isTrue, reason: 'no cooldown after a cancel');
    });

    test('cancelled while the request is on its way: it is withdrawn when the answer comes', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      s.calls.upgradeGate = Completer<void>();
      final pending = ctrl(s.c).requestVideo();
      expect(_live(s.c).videoAsk!.sending, isTrue);
      await ctrl(s.c).cancelVideoRequest();
      s.calls.upgradeGate!.complete();
      await pending;
      await pumpEventQueue();
      expect(_live(s.c).videoAsk, isNull);
      expect(s.calls.upgradeCalls, ['request', 'cancel']);
    });

    test('under a minute of video in the balance: no request, 22 opens', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      s.events.add(const CallBilling('CALL-1', balance: 60, minutesLeft: 1));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      expect(s.calls.upgradeCalls, isEmpty);
      expect(_live(s.c).notice!.kind, InCallNoticeKind.videoNeedsDiamonds);
    });

    test('server refusals: balance -> 22, cooldown waits retry_after, the limit disables', () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      s.calls.upgradeAnswer = const ApiFailure(status: 402, code: 'CALL_INSUFFICIENT_BALANCE');
      await ctrl(s.c).requestVideo();
      expect(_live(s.c).notice!.kind, InCallNoticeKind.videoNeedsDiamonds);
      expect(_live(s.c).videoAsk, isNull);

      s.calls.upgradeAnswer = const ApiFailure(
        status: 429,
        code: 'CALL_UPGRADE_COOLDOWN',
        retryAfter: Duration(seconds: 20),
      );
      await ctrl(s.c).requestVideo();
      expect(_live(s.c).notice!.kind, InCallNoticeKind.videoCooldown);
      expect(_live(s.c).canRequestVideoAt(_now.add(const Duration(seconds: 19))), isFalse);
      _now = _now.add(const Duration(seconds: 20));

      s.calls.upgradeAnswer = const ApiFailure(status: 409, code: 'CALL_UPGRADE_LIMIT');
      await ctrl(s.c).requestVideo();
      expect(_live(s.c).notice!.kind, InCallNoticeKind.videoLimit);
      expect(_live(s.c).canRequestVideoAt(_now), isFalse);
    });

    test("the server's copy in video (as the 2 s poll reads it) switches the screen to 19", () async {
      final s = _setup(call: _call(mode: 'voice'));
      await pumpEventQueue();
      await ctrl(s.c).requestVideo();
      s.calls.call = _call(upgrade: _upgrade('ACCEPTED'));
      await ctrl(s.c).load();
      expect(_live(s.c).call.kind, CallKind.video);
    });
  });

  group('switching a voice call to video (18.1, the host)', () {
    InCallController ctrl(ProviderContainer c) => c.read(inCallControllerProvider('CALL-1').notifier);
    CallUpgradeChanged ev(String status, {String id = 'UPG-1'}) =>
        CallUpgradeChanged('CALL-1', VideoUpgrade.fromJson(Json(_upgrade(status, id: id))));

    test('a request opens 18.1 with the rate and the net per minute; Accept switches to video', () async {
      final s = _setup(call: _call(mode: 'voice', host: true));
      await pumpEventQueue();
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      final offer = _live(s.c).videoOffer!;
      expect(offer.upgrade.videoRatePerMinute, 80);
      expect(offer.upgrade.hostNetPerMinute, 56);
      expect(offer.deadline, _now.add(const Duration(seconds: 15)));
      await ctrl(s.c).acceptVideo();
      final live = _live(s.c);
      expect(s.calls.upgradeCalls, ['accept']);
      expect(live.call.kind, CallKind.video);
      expect(live.videoOffer, isNull);
      expect(live.call.ratePerMinute, isNull, reason: 'the host earns, never pays');
    });

    test('Decline closes 18.1 and stays voice; the same request does not reopen it', () async {
      final s = _setup(call: _call(mode: 'voice', host: true));
      await pumpEventQueue();
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      await ctrl(s.c).declineVideo();
      expect(_live(s.c).videoOffer, isNull);
      expect(s.calls.upgradeCalls, ['decline']);
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      expect(_live(s.c).videoOffer, isNull);
      s.events.add(ev('PENDING', id: 'UPG-2'));
      await pumpEventQueue();
      expect(_live(s.c).videoOffer, isNotNull, reason: 'a new request opens 18.1 again');
    });

    test('the countdown running out is a decline (TIMEOUT)', () async {
      final s = _setup(call: _call(mode: 'voice', host: true));
      await pumpEventQueue();
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      _now = _now.add(const Duration(seconds: 15));
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(_live(s.c).videoOffer, isNull);
      expect(s.calls.upgradeCalls, ['timeout']);
    });

    test('the caller cancelling closes 18.1 with a toast', () async {
      final s = _setup(call: _call(mode: 'voice', host: true));
      await pumpEventQueue();
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      s.events.add(ev('CANCELLED'));
      await pumpEventQueue();
      expect(_live(s.c).videoOffer, isNull);
      expect(_live(s.c).notice!.kind, InCallNoticeKind.videoWithdrawn);
    });

    test('a blocked camera: no video, 18.1 asks for Settings and still declines on time', () async {
      final s = _setup(
        call: _call(mode: 'voice', host: true),
        camera: CameraAccess.blocked,
      );
      await pumpEventQueue();
      s.events.add(ev('PENDING'));
      await pumpEventQueue();
      await ctrl(s.c).acceptVideo();
      expect(s.calls.upgradeCalls, isEmpty);
      expect(_live(s.c).videoOffer!.cameraBlocked, isTrue);
      expect(_live(s.c).call.kind, CallKind.voice);
      await ctrl(s.c).openCameraSettings();
      expect(s.camera.settingsOpened, 1);
      _now = _now.add(const Duration(seconds: 15));
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(_live(s.c).videoOffer, isNull);
      expect(s.calls.upgradeCalls, ['timeout']);
    });
  });

  group('VideoUpgrade', () {
    test('parses; an unknown status is a decline; PENDING needs expires_in_s', () {
      final u = VideoUpgrade.fromJson(Json(_upgrade('PENDING')));
      expect(u.pending, isTrue);
      expect(u.expiresIn, const Duration(seconds: 15));
      expect(u.requestsLeft, 2);
      expect(
        VideoUpgrade.fromJson(Json({..._upgrade('ACCEPTED'), 'status': 'MAYBE'})).status,
        VideoUpgradeStatus.declined,
      );
      expect(
        () => VideoUpgrade.fromJson(Json({..._upgrade('PENDING')}..remove('expires_in_s'))),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('call.upgrade_request and call.upgrade_answered parse to CallUpgradeChanged', () {
      for (final type in ['call.upgrade_request', 'call.upgrade_answered']) {
        final e = CallEvent.fromJson(Json({'type': type, 'call_id': 'CALL-1', 'upgrade': _upgrade('PENDING')}));
        expect(e, isA<CallUpgradeChanged>().having((e) => e.upgrade.id, 'id', 'UPG-1'));
      }
    });
  });

  group('LowBalanceController', () {
    test('loads the in-call bundles; a purchase returns the diamonds added; a second tap is ignored', () async {
      final purchases = _Purchases();
      final c = ProviderContainer(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(purchases),
          paymentOrderRepositoryProvider.overrideWithValue(_VerifiedOrders()),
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

    test('a pending order never reports diamonds added', () async {
      final purchases = _Purchases();
      final c = ProviderContainer(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(purchases),
          paymentOrderRepositoryProvider.overrideWithValue(const _VerifiedOrders(PaymentOrderStatus.pending)),
        ],
      );
      addTearDown(c.dispose);
      c.listen(lowBalanceControllerProvider, (_, _) {});
      await pumpEventQueue();
      final bundle = (c.read(lowBalanceControllerProvider) as LowBalanceReady).bundles.single;
      final result = c.read(lowBalanceControllerProvider.notifier).buy(bundle);
      purchases.completer.complete('ORD-PENDING');
      expect(await result, (orderId: 'ORD-PENDING', diamonds: 0));
    });

    test('a lost confirmation read retains the existing order for the result screen', () async {
      final purchases = _Purchases();
      final c = ProviderContainer(
        overrides: [
          storeRepositoryProvider.overrideWithValue(_Store()),
          storePurchasesProvider.overrideWithValue(purchases),
          paymentOrderRepositoryProvider.overrideWithValue(_UnreadableOrders()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(lowBalanceControllerProvider, (_, _) {});
      await pumpEventQueue();
      final bundle = (c.read(lowBalanceControllerProvider) as LowBalanceReady).bundles.single;
      final pending = c.read(lowBalanceControllerProvider.notifier).buy(bundle);
      purchases.completer.complete('ORD-RECOVER');
      expect(await pending, (orderId: 'ORD-RECOVER', diamonds: 0));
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

  for (final nonBillable in [false, true]) {
    testWidgets('voice call ends correctly; non-billable $nonBillable supports video request', (t) async {
      await loadAppFonts();
      // A phone-sized view, so the controls at the bottom are on screen.
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final calls = _Calls(_call(mode: 'voice', nonBillable: nonBillable));
      final chats = _InCallChats();
      final chatEvents = ChatEventBus();
      addTearDown(chatEvents.close);
      final localChats = ChatLocalStore(storage: _ChatStorage());
      const chatAccount = '00000000-0000-4000-8000-000000000001';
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
            cameraPermissionProvider.overrideWithValue(_Camera(CameraAccess.granted)),
            clockProvider.overrideWithValue(() => _start.add(const Duration(seconds: 5))),
            conversationRepositoryProvider.overrideWithValue(chats),
            chatEventsProvider.overrideWithValue(chatEvents),
            chatAccountProvider.overrideWithValue(chatAccount),
            chatLocalStoreProvider.overrideWithValue(localChats),
            onlineProvider.overrideWith((_) => Stream.value(true)),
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
      if (nonBillable) {
        final l = lookupAppLocalizations(const Locale('en'));
        await t.tap(find.bySemanticsLabel(l.callMinimize));
        await t.pumpAndSettle();
        expect(find.text(l.inCallBackgroundUnavailable), findsOneWidget);
        expect(calls.ended, isEmpty);
        // A UI-only minimize action must never leave or end the active call.
        ScaffoldMessenger.of(t.element(find.byType(InCallScreen))).hideCurrentSnackBar();
        await t.pumpAndSettle();
        await t.tap(find.bySemanticsLabel(l.inCallChat));
        await t.pumpAndSettle();
        expect(find.byType(InCallChatSheet), findsOneWidget);
        expect(t.widget<TextField>(find.byType(TextField)).enabled, isTrue);
        expect(chats.opened, ['HST-1']);
        expect(chats.messagesRead, ['CHAT-1']);
        final container = ProviderScope.containerOf(t.element(find.byType(InCallScreen)));
        final thread = conversationControllerProvider('CHAT-1');
        final keepThread = container.listen(thread, (_, _) {});
        final controller = container.read(thread.notifier);
        chats.sendGate = Completer<void>();
        await t.enterText(find.byType(TextField), 'Message sent during call');
        await t.pump();
        await t.tap(find.byTooltip(l.inCallSend));
        await t.pump();
        expect(chats.sent.single.thread, 'CHAT-1');
        final queued = await localChats.pending(chatAccount);
        expect(queued.single.chatId, 'CHAT-1');
        expect(queued.single.clientMsgId, chats.sent.single.key);
        expect(queued.single.text, 'Message sent during call');
        expect(calls.ended, isEmpty);
        // Closing while HTTP is pending must not restore the queued message as a draft.
        await t.tap(find.bySemanticsLabel(l.inCallClose));
        await t.pumpAndSettle();
        expect(await localChats.readDraft(chatAccount, 'CHAT-1'), isNull);
        await t.tap(find.bySemanticsLabel(l.inCallChat));
        await t.pumpAndSettle();
        expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
        expect(container.read(thread.notifier), same(controller));
        chats.sendGate!.complete();
        await t.pumpAndSettle();
        expect(await localChats.pending(chatAccount), isEmpty);
        expect((container.read(thread) as ConvReady).messages.single.text, 'Message sent during call');
        expect(container.read(thread.notifier), same(controller));
        chatEvents.add(
          MessageArrived(
            'CHAT-1',
            ChatMessage(
              id: 'M-REPLY',
              clientMsgId: null,
              fromMe: false,
              text: 'Reply from Messages',
              createdAt: _start,
              status: MessageStatus.sent,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Reply from Messages'), findsOneWidget);
        expect(calls.ended, isEmpty);
        await t.tap(find.bySemanticsLabel(l.inCallClose));
        await t.pumpAndSettle();
        expect(container.read(thread.notifier), same(controller));
        keepThread.close();
        await t.tap(find.bySemanticsLabel(l.callControlEmojis));
        await t.pumpAndSettle();
        expect(find.text(l.callReactionsSoon), findsOneWidget);
        expect(calls.ended, isEmpty);
        Navigator.of(t.element(find.byType(CallReactionsSheet))).pop();
        await t.pumpAndSettle();
        await t.tap(find.bySemanticsLabel('Video'));
        await t.pumpAndSettle();
        expect(find.text('Asking Priya to switch to video…'), findsOneWidget);
        expect(calls.upgradeCalls, ['request']);
        expect(calls.ended, isEmpty);
        await t.tap(find.text('Cancel request'));
        await t.pumpAndSettle();
        expect(find.text('00:05'), findsOneWidget);
      }
      await t.tap(find.bySemanticsLabel('End'));
      await t.pump();
      await t.pump();
      expect(calls.ended, ['CALL-1']);
      expect(find.text('screen 23 {call: CALL-1}'), findsOneWidget);
    });
  }

  testWidgets('20: Request Video opens 20.1; Cancel request brings the button back', (t) async {
    await loadAppFonts();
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
          builder: (_, state) => InCallScreen(params: state.uri.queryParameters),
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
          cameraPermissionProvider.overrideWithValue(_Camera(CameraAccess.granted)),
          videoUpgradePollProvider.overrideWithValue(const Duration(hours: 1)),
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
    await t.tap(find.bySemanticsLabel('Video'));
    await t.pump();
    await t.pump();
    expect(find.text('Asking Priya to switch to video…'), findsOneWidget);
    expect(find.text('Video: 80/min'), findsOneWidget);
    await t.tap(find.text('Cancel request'));
    await t.pump();
    expect(find.text('Asking Priya to switch to video…'), findsNothing);
    expect(find.bySemanticsLabel('Video'), findsOneWidget);
    expect(calls.upgradeCalls, ['request', 'cancel']);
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
            cameraPermissionProvider.overrideWithValue(_Camera(CameraAccess.granted)),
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
