import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/in_call/call_media.dart';
import 'package:dilki_mobile/features/calls/in_call/floating_call_view.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_screen.dart';
import 'package:dilki_mobile/features/calls/in_call/video_call_view.dart';
import 'package:dilki_mobile/features/calls/platform/background_call_media.dart';
import 'package:dilki_mobile/features/calls/platform/call_platform.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/conversation/in_call_chat_sheet.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

CallSession _call(String id) => CallSession(
  id: id,
  kind: CallKind.video,
  status: CallStatus.active,
  peer: const CallPeer(id: 'peer', name: 'Peer'),
  ringTimeout: const Duration(seconds: 30),
  nonBillable: true,
  rtc: const CallRtcCredentials(url: 'ws://localhost', token: 'test', identity: 'me', room: 'room'),
);

class _Permissions extends Fake implements DevicePermissions {
  @override
  Future<PermissionAnswer> status(AppPermission permission) async => PermissionAnswer.granted;
}

class _Media extends Fake implements ManagedCallMedia {
  int connections = 0, disconnects = 0;
  final cameras = <bool>[];
  Completer<void>? leaveGate;
  @override
  Future<void> connect(CallSession call) async {
    connections++;
  }

  @override
  Future<void> disconnect([String? callId]) async {
    disconnects++;
    await leaveGate?.future;
  }

  @override
  Stream<CallMediaState> states(String callId) => Stream.value(const CallMediaState());
  @override
  Future<void> setCamera(String callId, {required bool on}) async {
    cameras.add(on);
  }

  @override
  Widget? remoteVideo(String callId) => const ColoredBox(key: Key('remote-track'), color: Colors.blue);
  @override
  Widget? localVideo(String callId) => const ColoredBox(key: Key('local-track'), color: Colors.red);
}

class _Floating extends Fake implements CallPlatform, FloatingCallPlatform {
  @override
  final ValueNotifier<CallWindowState> window = ValueNotifier(const CallWindowState());
  String? id;
  final screens = <({bool visible, bool allowPip})>[];
  @override
  Future<bool> start(CallSession call) async {
    id = call.id;
    window.value = CallWindowState(callId: id);
    return true;
  }

  @override
  bool readyFor(String callId) => id == callId;
  @override
  Future<void> update(String callId, {required bool muted}) async {}
  @override
  Future<void> mediaState(String callId, {required bool active, required bool video, required bool cameraOn}) async {}
  @override
  Future<void> stop([String? callId]) async {
    id = null;
    window.value = const CallWindowState();
  }

  @override
  Future<void> screenVisible(String callId, bool visible, {bool allowPip = true}) async {
    if (id != callId) return;
    screens.add((visible: visible, allowPip: allowPip));
    final current = window.value;
    if (current.cameraVisible != visible) {
      window.value = CallWindowState(
        callId: id,
        compact: current.compact,
        inPip: current.inPip,
        cameraVisible: visible,
      );
    }
  }

  @override
  Future<bool> minimize(String callId, {required bool video}) async => false;
}

class _Calls extends Fake implements CallsRepository {
  int endings = 0;
  @override
  Future<CallSession> get(String id) async => _call(id);
  @override
  Future<CallSession> end(String id, {CallEndReason reason = CallEndReason.hungUp}) async {
    endings++;
    return _call(id);
  }
}

class _SheetChats extends Fake implements ConversationRepository, ChatLifecycleRepository {
  final sent = <({String chatId, String text})>[];
  final meta = const ChatMeta(
    id: 'CHAT-PEER',
    peer: ChatPeer(id: 'peer', name: 'Peer', online: false),
    viewerIsHost: false,
    state: ChatThreadState.open,
    muted: false,
    freeTest: true,
  );
  @override
  Future<String> openHost(String hostId) async => meta.id;
  @override
  Future<MessagePage> messages(String chatId, {String? cursor}) async =>
      MessagePage(meta: meta, items: const [], nextCursor: null);
  @override
  String newClientMsgId() => '20000000-0000-4000-8000-000000000001';
  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) async {
    sent.add((chatId: chatId, text: text));
    return SentMessage(
      meta: meta,
      message: ChatMessage(
        id: 'M-CALL',
        clientMsgId: clientMsgId,
        fromMe: true,
        text: text,
        createdAt: DateTime.utc(2026, 12, 4),
        status: MessageStatus.sent,
      ),
    );
  }

  @override
  Future<void> acknowledge(String chatId, String messageId, {required bool read}) async {}
}

void main() {
  testWidgets('remote end waits out slow PiP teardown before opening the summary on resume', (tester) async {
    final platform = _Floating(), media = _Media(), events = CallEventBus();
    final owner = BackgroundCallMedia(media: media, platform: platform, permissions: _Permissions());
    final router = GoRouter(
      initialLocation: '/screen/19?call=one',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) => state.pathParameters['id'] == '19'
              ? InCallScreen(params: state.uri.queryParameters)
              : const Text('Ended summary fixture'),
        ),
      ],
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidBackgroundCallsProvider.overrideWithValue(true),
          callPlatformProvider.overrideWithValue(platform),
          callsRepositoryProvider.overrideWithValue(_Calls()),
          callMediaProvider.overrideWithValue(owner),
          callEventsProvider.overrideWithValue(events),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    media.leaveGate = Completer<void>();
    platform.window.value = const CallWindowState(callId: 'one', compact: true, inPip: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    events.add(const CallEnded('one', CallEndReason.hungUp));
    await tester.pump();
    expect(router.state.uri.path, '/screen/19');
    expect(find.byKey(const Key('call-terminal-compact')), findsOneWidget);
    expect(find.text('Ended summary fixture'), findsNothing);
    media.leaveGate!.complete();
    await tester.pumpAndSettle();
    expect(platform.id, isNull);
    expect(platform.window.value.compact, isFalse);
    expect(router.state.uri.path, '/screen/19');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/23');
    await tester.pumpWidget(const SizedBox());
    await owner.close();
    router.dispose();
    await events.close();
    platform.window.dispose();
  });
  testWidgets('translucent call sheet keeps video; an opaque page pauses it without automatic restart', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final platform = _Floating(), media = _Media();
    final calls = _Calls();
    final chats = _SheetChats();
    final owner = BackgroundCallMedia(media: media, platform: platform, permissions: _Permissions());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidBackgroundCallsProvider.overrideWithValue(true),
          callPlatformProvider.overrideWithValue(platform),
          callsRepositoryProvider.overrideWithValue(calls),
          callMediaProvider.overrideWithValue(owner),
          callEventsProvider.overrideWithValue(const NoCallEvents()),
          conversationRepositoryProvider.overrideWithValue(chats),
          chatEventsProvider.overrideWithValue(const NoChatEvents()),
          onlineProvider.overrideWith((_) => Stream.value(true)),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const InCallScreen(params: {'call': 'one'}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    media.cameras.clear();
    tester.widget<VideoCallView>(find.byType(VideoCallView)).onChat();
    await tester.pumpAndSettle();
    expect(find.byType(InCallChatSheet), findsOneWidget);
    expect(platform.screens.last, (visible: true, allowPip: false));
    expect(media.cameras, isEmpty);
    final joins = media.connections;
    final l = AppLocalizations.of(tester.element(find.byType(InCallChatSheet)));
    await tester.enterText(find.byType(TextField), 'Video call message');
    await tester.pump();
    await tester.tap(find.byTooltip(l.inCallSend));
    await tester.pumpAndSettle();
    expect(chats.sent, [(chatId: 'CHAT-PEER', text: 'Video call message')]);
    expect(find.text('Video call message'), findsOneWidget);
    expect(calls.endings, 0);
    expect(media.connections, joins);
    expect(media.cameras, isEmpty);
    final context = tester.element(find.byType(InCallScreen));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    unawaited(
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Opaque report fixture')))),
    );
    await tester.pumpAndSettle();
    expect(platform.screens.last.visible, isFalse);
    expect(media.cameras, isNotEmpty);
    expect(media.cameras, everyElement(false));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    expect(platform.screens.last.visible, isTrue);
    expect(media.cameras, everyElement(false));
    await tester.pumpWidget(const SizedBox());
    await owner.close();
    platform.window.dispose();
  });
  testWidgets('native PiP state hides full call controls and restores the same owned media', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final platform = _Floating();
    final media = _Media();
    final calls = _Calls();
    final owner = BackgroundCallMedia(media: media, platform: platform, permissions: _Permissions());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidBackgroundCallsProvider.overrideWithValue(true),
          callPlatformProvider.overrideWithValue(platform),
          callsRepositoryProvider.overrideWithValue(calls),
          callMediaProvider.overrideWithValue(owner),
          callEventsProvider.overrideWithValue(const NoCallEvents()),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const InCallScreen(params: {'call': 'one'}),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(VideoCallView), findsOneWidget);
    final joins = media.connections;
    platform.window.value = const CallWindowState(callId: 'one', compact: true, inPip: true);
    await tester.pump();
    expect(find.byType(VideoCallView), findsNothing);
    expect(find.byType(FloatingCallView), findsOneWidget);
    expect(find.byKey(const Key('remote-track')), findsOneWidget);
    platform.window.value = const CallWindowState(callId: 'one');
    await tester.pump();
    expect(find.byType(VideoCallView), findsOneWidget);
    expect(media.connections, joins);
    expect(calls.endings, 0);
    await tester.pumpWidget(const SizedBox());
    await owner.close();
    platform.window.dispose();
  });

  testWidgets('compact view renders real media without full-screen controls or overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 160,
            height: 180,
            child: FloatingCallView(
              name: 'Peer',
              remoteVideo: ColoredBox(key: Key('remote'), color: Colors.blue),
              localVideo: ColoredBox(key: Key('local'), color: Colors.red),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('remote')), findsOneWidget);
    expect(find.byKey(const Key('local')), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(width: 160, height: 180, child: FloatingCallView(name: 'Peer')),
      ),
    );
    expect(find.text('Peer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('visible PiP preserves camera; stash/lock pauses it without rejoining or reactivating on return', (
    tester,
  ) async {
    final platform = _Floating();
    final media = _Media();
    final owner = BackgroundCallMedia(media: media, platform: platform, permissions: _Permissions());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await owner.connect(_call('one'));
    await tester.pump();
    platform.window.value = const CallWindowState(callId: 'one', compact: true, inPip: true, cameraVisible: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(media.cameras, isEmpty);
    platform.window.value = const CallWindowState(callId: 'one', compact: true, inPip: true, cameraVisible: false);
    await tester.pump();
    expect(media.cameras, everyElement(false));
    expect(media.cameras, isNotEmpty);
    platform.window.value = const CallWindowState(callId: 'one', cameraVisible: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(media.cameras, everyElement(false));
    expect(media.connections, 1);
    expect(media.disconnects, 0);
    await owner.close();
    platform.window.dispose();
  });

  testWidgets('bridge rejects stale PiP and late entry acknowledgements after end', (tester) async {
    const channel = MethodChannel('test/pip-lifetime');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final starts = <Map<dynamic, dynamic>>[];
    final entry = Completer<bool>();
    int updates = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'start') {
        starts.add(call.arguments as Map);
        return true;
      }
      if (call.method == 'minimize') return entry.future;
      if (call.method == 'mediaState') updates++;
      return null;
    });
    final platform = AndroidCallPlatform(labels: (_) => {}, channel: channel);
    await platform.start(_call('one'));
    await platform.mediaState('one', active: true, video: true, cameraOn: false);
    await platform.mediaState('one', active: true, video: true, cameraOn: false);
    expect(updates, 1);
    final entering = platform.minimize('one', video: true);
    await tester.pump();
    await platform.stop('one');
    entry.complete(true);
    expect(await entering, isFalse);
    await platform.start(_call('two'));
    Future<void> send(Map<dynamic, dynamic> identity) async {
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('presentation', {...identity, 'compact': true, 'pip': true, 'cameraVisible': true}),
        ),
        (_) {},
      );
      await tester.pump();
    }

    await send(starts.first);
    expect(platform.window.value.inPip, isFalse);
    await send(starts.last);
    expect(platform.window.value.inPip, isTrue);
    await platform.stop('two');
    expect(platform.window.value.compact, isFalse);
    await platform.close();
    messenger.setMockMethodCallHandler(channel, null);
  });
}
