import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_screen.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

const _accountA = '00000000-0000-4000-8000-000000000001';
const _accountB = '00000000-0000-4000-8000-000000000002';
const _host = '00000000-0000-4000-8000-000000000003';
const _chat = '00000000-0000-4000-8000-000000000004';

class _MemoryStorage implements ChatLocalStorage {
  final values = <String, String>{};
  bool failWrite = false;
  bool failDelete = false;
  Completer<void>? writeStarted;
  Completer<void>? releaseWrite;

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    final started = writeStarted, release = releaseWrite;
    writeStarted = null;
    releaseWrite = null;
    started?.complete();
    if (release != null) await release.future;
    if (failWrite) throw StateError('Storage unavailable');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failDelete) throw StateError('Storage unavailable');
    values.remove(key);
  }
}

ChatMeta _meta({ChatThreadState state = ChatThreadState.requestPending, bool host = false}) => ChatMeta(
  id: _chat,
  peer: const ChatPeer(id: _host, name: 'Offline host', online: false),
  viewerIsHost: host,
  state: state,
  muted: false,
  freeTest: true,
);

class _Repository implements ConversationRepository, ChatLifecycleRepository {
  _Repository({ChatMeta? meta}) : meta = meta ?? _meta();
  ChatMeta meta;
  final stored = <String, ChatMessage>{};
  final sends = <({String chatId, String clientMsgId, String text})>[];
  final loads = <String>[];
  final cursors = <String?>[];
  final pages = <String?, MessagePage>{};
  final hostLookups = <String>[];
  final receipts = <({String chatId, String messageId, bool read})>[];
  Completer<void>? sendGate;
  Completer<void>? clearGate;
  Completer<MessagePage>? nextLoad;
  bool failSend = false;
  var ids = 0;

  @override
  String newClientMsgId() => '10000000-0000-4000-8000-${(++ids).toString().padLeft(12, '0')}';

  @override
  Future<String> openHost(String hostId) async {
    hostLookups.add(hostId);
    return _chat;
  }

  @override
  Future<MessagePage> messages(String chatId, {String? cursor}) async {
    loads.add(chatId);
    cursors.add(cursor);
    final gate = nextLoad;
    nextLoad = null;
    if (gate != null) return gate.future;
    return pages[cursor] ?? MessagePage(meta: meta, items: stored.values.toList(), nextCursor: null);
  }

  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) async {
    sends.add((chatId: chatId, clientMsgId: clientMsgId, text: text));
    await sendGate?.future;
    if (failSend) throw const NetworkFailure();
    final message = stored.putIfAbsent(
      clientMsgId,
      () => ChatMessage(
        id: 'server-${stored.length + 1}',
        clientMsgId: clientMsgId,
        fromMe: true,
        text: text,
        createdAt: DateTime.utc(2026, 12, 4),
        status: MessageStatus.sent,
      ),
    );
    return SentMessage(message: message, meta: meta);
  }

  @override
  Future<void> acknowledge(String chatId, String messageId, {required bool read}) async {
    receipts.add((chatId: chatId, messageId: messageId, read: read));
  }

  @override
  Future<ChatMeta> mute(String chatId, MuteDuration duration) async =>
      meta.copyWith(muted: duration != MuteDuration.off);
  @override
  Future<void> clear(String chatId) async {
    await clearGate?.future;
    stored.clear();
    pages.clear();
  }

  @override
  Future<void> block(String userId) async {}
  @override
  Future<void> unblock(String userId) async {}
}

final _activeAccount = NotifierProvider<_ActiveAccount, String>(_ActiveAccount.new);

class _ActiveAccount extends Notifier<String> {
  @override
  String build() => _accountA;
  void switchTo(String account) => state = account;
}

final _eventSource = NotifierProvider<_EventSource, ChatEvents>(_EventSource.new);

class _EventSource extends Notifier<ChatEvents> {
  @override
  ChatEvents build() => const NoChatEvents();
  void replace(ChatEvents source) => state = source;
}

ProviderContainer _container({
  required _Repository repo,
  required ChatLocalStore store,
  bool online = true,
  ChatEvents events = const NoChatEvents(),
}) => ProviderContainer(
  overrides: [
    chatAccountProvider.overrideWithValue(_accountA),
    chatLocalStoreProvider.overrideWithValue(store),
    conversationRepositoryProvider.overrideWithValue(repo),
    chatEventsProvider.overrideWithValue(events),
    onlineProvider.overrideWith((ref) => Stream.value(online)),
    clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4)),
  ],
);

Future<void> _settle() async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<ConvReady> _load(ProviderContainer container, {String id = _chat}) async {
  final subscription = container.listen(conversationControllerProvider(id), (_, _) {});
  addTearDown(subscription.close);
  await _settle();
  final state = container.read(conversationControllerProvider(id));
  expect(state, isA<ConvReady>());
  return state as ConvReady;
}

Future<GoRouter> _screen(WidgetTester tester, ProviderContainer container) async {
  await loadAppFonts();
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/screen/27',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) => state.pathParameters['id'] == '28'
            ? ConversationScreen(params: state.uri.queryParameters)
            : const Scaffold(body: Text('Messages fixture')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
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
  unawaited(router.push<void>('/screen/28?chat=$_chat'));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  test('another sender cannot replace a bubble by reusing its client nonce', () {
    final mine = ChatMessage(
      id: 'one',
      clientMsgId: 'same',
      fromMe: true,
      text: 'Mine',
      createdAt: DateTime.utc(2026),
      status: MessageStatus.sent,
    );
    final theirs = ChatMessage(
      id: 'two',
      clientMsgId: 'same',
      fromMe: false,
      text: 'Theirs',
      createdAt: DateTime.utc(2026),
      status: MessageStatus.sent,
    );
    expect(mine.sameAs(theirs), isFalse);
    final queued = ChatMessage(
      id: null,
      clientMsgId: 'same',
      fromMe: true,
      text: 'Mine',
      createdAt: DateTime.utc(2026),
      status: MessageStatus.sending,
    );
    expect(queued.sameAs(mine), isTrue);
    expect(queued.sameAs(theirs), isFalse);
  });

  for (final older in [false, true]) {
    test('clear fences a delayed ${older ? 'older page' : 'refresh'} response', () async {
      final repo = _Repository(meta: _meta(state: ChatThreadState.open));
      final old = ChatMessage(
        id: 'old',
        clientMsgId: 'old-key',
        fromMe: false,
        text: 'Cleared content',
        createdAt: DateTime.utc(2026),
        status: MessageStatus.sent,
        sequence: 1,
      );
      repo.pages[null] = MessagePage(meta: repo.meta, items: [old], nextCursor: 'older');
      final container = _container(
        repo: repo,
        store: ChatLocalStore(storage: _MemoryStorage()),
      );
      addTearDown(container.dispose);
      await _load(container);
      final controller = container.read(conversationControllerProvider(_chat).notifier);
      final delayed = Completer<MessagePage>();
      repo.nextLoad = delayed;
      final reading = older ? controller.loadOlder() : controller.refresh();
      await _settle();
      await controller.clear();
      delayed.complete(MessagePage(meta: repo.meta, items: [old], nextCursor: null));
      await reading;
      final state = container.read(conversationControllerProvider(_chat)) as ConvReady;
      expect(state.messages, isEmpty);
      expect(state.nextCursor, isNull);
      expect(state.loadingOlder, isFalse);
    });
  }
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('typing then immediately Back persists the latest draft before reopening', (tester) async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    final container = _container(repo: _Repository(), store: store);
    addTearDown(container.dispose);
    final router = await _screen(tester, container);
    await tester.enterText(find.byType(TextField), 'Keep this edit before the debounce');
    expect(await store.readDraft(_accountA, _chat), isNull);
    final l = AppLocalizations.of(tester.element(find.byType(ConversationScreen)));
    await tester.tap(find.bySemanticsLabel(l.back));
    await tester.pump();
    expect(await store.readDraft(_accountA, _chat), 'Keep this edit before the debounce');
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/27');
    unawaited(router.push<void>('/screen/28?chat=$_chat'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Keep this edit before the debounce');
    expect(tester.takeException(), isNull);
  });

  testWidgets('external navigation preserves the last draft inside the debounce window', (tester) async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    final container = _container(repo: _Repository(), store: store);
    addTearDown(container.dispose);
    await _screen(tester, container);
    await tester.enterText(find.byType(TextField), 'System Back draft');
    expect(await store.readDraft(_accountA, _chat), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await store.readDraft(_accountA, _chat), 'System Back draft');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back keeps draft text on screen when encrypted storage cannot save', (tester) async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    final container = _container(repo: _Repository(), store: store);
    addTearDown(container.dispose);
    final router = await _screen(tester, container);
    await tester.enterText(find.byType(TextField), 'Retain text after failed save');
    storage.failWrite = true;
    final l = AppLocalizations.of(tester.element(find.byType(ConversationScreen)));
    await tester.tap(find.bySemanticsLabel(l.back));
    await tester.pump();
    expect(router.state.uri.path, '/screen/28');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Retain text after failed save');
    expect(find.text(l.chatConvActionFailed), findsOneWidget);
    storage.failWrite = false;
    await tester.tap(find.bySemanticsLabel(l.back));
    await tester.pumpAndSettle();
    expect(await store.readDraft(_accountA, _chat), 'Retain text after failed save');
    expect(router.state.uri.path, '/screen/27');
    expect(tester.takeException(), isNull);
  });

  testWidgets('account switch cancels an unsaved draft instead of flushing it into the next account', (tester) async {
    final storage = _MemoryStorage();
    final stores = {_accountA: ChatLocalStore(storage: storage), _accountB: ChatLocalStore(storage: storage)};
    final repo = _Repository();
    final container = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWith((ref) => ref.watch(_activeAccount)),
        chatLocalStoreProvider.overrideWith((ref) => stores[ref.watch(_activeAccount)]!),
        conversationRepositoryProvider.overrideWithValue(repo),
        chatEventsProvider.overrideWithValue(const NoChatEvents()),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4)),
      ],
    );
    addTearDown(container.dispose);
    await _screen(tester, container);
    await tester.enterText(find.byType(TextField), 'Private old account draft');
    container.read(_activeAccount.notifier).switchTo(_accountB);
    await tester.pump();
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await stores[_accountA]!.readDraft(_accountA, _chat), isNull);
    expect(await stores[_accountB]!.readDraft(_accountB, _chat), isNull);
    expect(tester.takeException(), isNull);
  });

  test('free pending user can send repeatedly while the host is offline', () async {
    final repo = _Repository(), store = ChatLocalStore(storage: _MemoryStorage());
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    final loaded = await _load(container);
    expect(loaded.meta.peer.online, isFalse);
    expect(loaded.canSend, isTrue);
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    expect(await controller.send('First offline message'), isTrue);
    expect(await controller.send('Read this when you return'), isTrue);
    expect(repo.stored.values.map((m) => m.text), ['First offline message', 'Read this when you return']);
    expect(repo.sends.map((call) => call.chatId).toSet(), {_chat});
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).canSend, isTrue);
    expect(await store.pending(_accountA), isEmpty);
  });

  test('a queued write rejected by a later blocked state leaves no orphan send attempt', () async {
    final storage = _MemoryStorage(), repo = _Repository(meta: _meta(state: ChatThreadState.open));
    final store = ChatLocalStore(storage: storage);
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    await _load(container);
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    final started = Completer<void>(), release = Completer<void>();
    storage.writeStarted = started;
    storage.releaseWrite = release;
    var accepted = false;
    final sending = controller.send('Do not send after this block', onQueued: () => accepted = true);
    await started.future;
    repo.meta = _meta(state: ChatThreadState.blocked);
    await controller.refresh();
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).canSend, isFalse);
    release.complete();
    expect(await sending, isFalse);
    expect(accepted, isFalse);
    expect(await store.pending(_accountA), isEmpty);
    expect(repo.sends, isEmpty);
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).messages, isEmpty);
  });

  test('account replacement during queued storage removes only the old unsubmitted attempt', () async {
    final storage = _MemoryStorage(), a = _Repository(), b = _Repository();
    final stores = {_accountA: ChatLocalStore(storage: storage), _accountB: ChatLocalStore(storage: storage)};
    final container = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWith((ref) => ref.watch(_activeAccount)),
        chatLocalStoreProvider.overrideWith((ref) => stores[ref.watch(_activeAccount)]!),
        conversationRepositoryProvider.overrideWith((ref) => ref.watch(_activeAccount) == _accountA ? a : b),
        chatEventsProvider.overrideWithValue(const NoChatEvents()),
        onlineProvider.overrideWith((_) => Stream.value(true)),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4)),
      ],
    );
    addTearDown(container.dispose);
    await _load(container);
    final started = Completer<void>(), release = Completer<void>();
    storage.writeStarted = started;
    storage.releaseWrite = release;
    final sending = container.read(conversationControllerProvider(_chat).notifier).send('Old unsubmitted text');
    await started.future;
    container.read(_activeAccount.notifier).switchTo(_accountB);
    await _settle();
    release.complete();
    expect(await sending, isFalse);
    expect(await stores[_accountA]!.pending(_accountA), isEmpty);
    expect(await stores[_accountB]!.pending(_accountB), isEmpty);
    expect(a.sends, isEmpty);
    expect(b.sends, isEmpty);
  });

  test('leaving while enqueue storage waits preserves the explicit send for session replay', () async {
    final storage = _MemoryStorage(), repo = _Repository();
    final store = ChatLocalStore(storage: storage);
    final first = _container(repo: repo, store: store);
    await _load(first);
    final started = Completer<void>(), release = Completer<void>();
    storage.writeStarted = started;
    storage.releaseWrite = release;
    var accepted = false;
    final sending = first
        .read(conversationControllerProvider(_chat).notifier)
        .send('Intent survives route disposal', onQueued: () => accepted = true);
    await started.future;
    first.dispose();
    release.complete();
    expect(await sending, isTrue);
    expect(accepted, isTrue);
    expect(repo.sends, isEmpty);
    final attempt = (await store.pending(_accountA)).single;
    final reopened = _container(repo: repo, store: store);
    addTearDown(reopened.dispose);
    final ready = await _load(reopened);
    expect(ready.messages.single.clientMsgId, attempt.clientMsgId);
    await reopened.read(conversationControllerProvider(_chat).notifier).retry(ready.messages.single);
    expect(repo.sends.single.clientMsgId, attempt.clientMsgId);
    expect(await store.pending(_accountA), isEmpty);
  });

  test('durable queue acceptance clears only the original draft before the network completes', () async {
    final storage = _MemoryStorage(), store = ChatLocalStore(storage: storage), repo = _Repository();
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    await _load(container);
    const original = '  Original composed message  ';
    await store.saveDraft(_accountA, _chat, original);
    repo.sendGate = Completer<void>();
    var accepted = false;
    final sending = container
        .read(conversationControllerProvider(_chat).notifier)
        .send(original, onQueued: () => accepted = true);
    await _settle();
    expect(accepted, isTrue);
    expect(await store.readDraft(_accountA, _chat), isNull);
    expect((await store.pending(_accountA)).single.text, original.trim());
    expect(repo.sends.single.text, original.trim());
    repo.sendGate!.complete();
    expect(await sending, isTrue);
    expect(await store.pending(_accountA), isEmpty);
  });

  test('queueing a send cannot erase a newer composer draft', () async {
    final store = ChatLocalStore(storage: _MemoryStorage()), repo = _Repository();
    final container = _container(repo: repo, store: store, online: false);
    addTearDown(container.dispose);
    await _load(container);
    await store.saveDraft(_accountA, _chat, 'Newer text already entered');
    expect(await container.read(conversationControllerProvider(_chat).notifier).send('Earlier send snapshot'), isTrue);
    expect(await store.readDraft(_accountA, _chat), 'Newer text already entered');
    expect((await store.pending(_accountA)).single.text, 'Earlier send snapshot');
  });

  testWidgets('send then immediately leave does not restore the queued outgoing draft', (tester) async {
    final storage = _MemoryStorage(), store = ChatLocalStore(storage: storage), repo = _Repository();
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    final router = await _screen(tester, container);
    await tester.enterText(find.byType(TextField), 'Queue this before leaving');
    final l = AppLocalizations.of(tester.element(find.byType(ConversationScreen)));
    await tester.pump();
    repo.sendGate = Completer<void>();
    await tester.tap(find.bySemanticsLabel(l.chatConvSend));
    await tester.pump();
    expect(repo.sends, hasLength(1));
    expect(await store.readDraft(_accountA, _chat), isNull);
    await tester.tap(find.bySemanticsLabel(l.back));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/27');
    expect(await store.readDraft(_accountA, _chat), isNull);
    expect((await store.pending(_accountA)).single.text, 'Queue this before leaving');
    repo.sendGate!.complete();
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/screen/28?chat=$_chat'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(repo.stored.values.single.text, 'Queue this before leaving');
    expect(tester.takeException(), isNull);
  });

  test('controller recreation keeps queued identity and retried sends commit once', () async {
    final storage = _MemoryStorage(), repo = _Repository();
    final firstStore = ChatLocalStore(storage: storage);
    final first = _container(repo: repo, store: firstStore, online: false);
    await _load(first);
    final firstController = first.read(conversationControllerProvider(_chat).notifier);
    expect(await firstController.send('Persist this while my phone is offline'), isTrue);
    final saved = (await firstStore.pending(_accountA)).single;
    expect(repo.sends, isEmpty);
    first.dispose();

    final reopenedStore = ChatLocalStore(storage: storage);
    final reopened = _container(repo: repo, store: reopenedStore);
    addTearDown(reopened.dispose);
    final ready = await _load(reopened);
    final restored = ready.messages.single;
    expect(restored.clientMsgId, saved.clientMsgId);
    expect(restored.createdAt, saved.createdAt);
    expect(restored.text, saved.text);
    expect(restored.status, MessageStatus.failed);
    final controller = reopened.read(conversationControllerProvider(_chat).notifier);
    await controller.retry(restored);
    await controller.retry(restored);
    expect(repo.sends.map((call) => call.clientMsgId).toSet(), {saved.clientMsgId});
    expect(repo.stored, hasLength(1));
    expect((reopened.read(conversationControllerProvider(_chat)) as ConvReady).messages, hasLength(1));
    expect(await reopenedStore.pending(_accountA), isEmpty);
  });

  test('persistence failure prevents POST and preserves an existing pending attempt', () async {
    final storage = _MemoryStorage(), store = ChatLocalStore(storage: storage), repo = _Repository();
    final container = _container(repo: repo, store: store, online: false);
    addTearDown(container.dispose);
    await _load(container);
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    expect(await controller.send('Existing queued message'), isTrue);
    final before = (await store.pending(_accountA)).single;
    storage.failWrite = true;
    await expectLater(controller.send('Must stay in the composer'), throwsA(isA<StorageFailure>()));
    storage.failWrite = false;
    expect(repo.sends, isEmpty);
    final remaining = await store.pending(_accountA);
    expect(remaining, hasLength(1));
    expect(remaining.single.clientMsgId, before.clientMsgId);
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).messages.map((m) => m.text), [
      'Existing queued message',
    ]);
  });

  test('failed outbox acknowledgement preserves retry ID after a committed POST', () async {
    final storage = _MemoryStorage(), store = ChatLocalStore(storage: storage), repo = _Repository();
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    await _load(container);
    storage.failDelete = true;
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    expect(await controller.send('Committed remotely, cleanup fails locally'), isTrue);
    final pending = (await store.pending(_accountA)).single;
    expect(repo.stored, hasLength(1));
    final failed = (container.read(conversationControllerProvider(_chat)) as ConvReady).messages.single;
    expect(failed.status, MessageStatus.failed);
    storage.failDelete = false;
    await controller.retry(failed);
    expect(repo.sends.map((call) => call.clientMsgId).toSet(), {pending.clientMsgId});
    expect(repo.stored, hasLength(1));
    expect(await store.pending(_accountA), isEmpty);
  });

  test('host entry resolves the host ID before loading or sending a thread', () async {
    final repo = _Repository(), store = ChatLocalStore(storage: _MemoryStorage());
    final container = _container(repo: repo, store: store);
    addTearDown(container.dispose);
    await _load(container, id: 'host:$_host');
    expect(repo.hostLookups, [_host]);
    expect(repo.loads, [_chat]);
    await container.read(conversationControllerProvider('host:$_host').notifier).send('Resolved thread');
    expect(repo.sends.single.chatId, _chat);
    expect(repo.loads, isNot(contains(_host)));
  });

  test('acceptance state event unlocks host composer without a reply message', () async {
    final repo = _Repository(meta: _meta(host: true));
    final events = ChatEventBus(), store = ChatLocalStore(storage: _MemoryStorage());
    addTearDown(events.close);
    final container = _container(repo: repo, store: store, events: events);
    addTearDown(container.dispose);
    expect((await _load(container)).canSend, isFalse);
    repo.meta = _meta(host: true, state: ChatThreadState.open);
    events.add(const ChatThreadChanged(_chat));
    await _settle();
    final refreshed = container.read(conversationControllerProvider(_chat)) as ConvReady;
    expect(refreshed.messages, isEmpty);
    expect(refreshed.canSend, isTrue);
    expect(repo.loads, hasLength(2));
  });

  test('read receipts require a visible thread; background loading acknowledges delivery only', () async {
    final repo = _Repository();
    repo.stored['peer'] = ChatMessage(
      id: 'peer-message',
      clientMsgId: null,
      fromMe: false,
      text: 'Hello',
      createdAt: DateTime.utc(2026, 12, 4),
      status: MessageStatus.sent,
    );
    final container = _container(
      repo: repo,
      store: ChatLocalStore(storage: _MemoryStorage()),
    );
    addTearDown(container.dispose);
    await _load(container);
    expect(repo.receipts.map((r) => r.read), [false]);
    container.read(conversationControllerProvider(_chat).notifier).setVisible(true);
    await _settle();
    expect(repo.receipts.last.read, isTrue);
    final beforeBackground = repo.receipts.length;
    container.read(conversationControllerProvider(_chat).notifier).setVisible(false);
    await container.read(conversationControllerProvider(_chat).notifier).refresh();
    await _settle();
    expect(repo.receipts.skip(beforeBackground).every((receipt) => !receipt.read), isTrue);
  });

  test('account switch fences a delayed send reply from the old conversation session', () async {
    final storage = _MemoryStorage(), a = _Repository(), b = _Repository();
    a.sendGate = Completer<void>();
    final stores = {_accountA: ChatLocalStore(storage: storage), _accountB: ChatLocalStore(storage: storage)};
    final container = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWith((ref) => ref.watch(_activeAccount)),
        chatLocalStoreProvider.overrideWith((ref) => stores[ref.watch(_activeAccount)]!),
        conversationRepositoryProvider.overrideWith((ref) => ref.watch(_activeAccount) == _accountA ? a : b),
        chatEventsProvider.overrideWithValue(const NoChatEvents()),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4)),
      ],
    );
    addTearDown(container.dispose);
    await _load(container);
    final sending = container.read(conversationControllerProvider(_chat).notifier).send('Old account text');
    await _settle();
    expect(a.sends, hasLength(1));
    container.read(_activeAccount.notifier).switchTo(_accountB);
    await _settle();
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).messages, isEmpty);
    a.sendGate!.complete();
    await sending;
    await _settle();
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).messages, isEmpty);
    expect(b.sends, isEmpty);
    expect(await stores[_accountB]!.pending(_accountB), isEmpty);
  });

  test('an old account clear cannot block the next account conversation from loading', () async {
    final storage = _MemoryStorage(), a = _Repository(), b = _Repository();
    a.clearGate = Completer<void>();
    final stores = {_accountA: ChatLocalStore(storage: storage), _accountB: ChatLocalStore(storage: storage)};
    final container = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWith((ref) => ref.watch(_activeAccount)),
        chatLocalStoreProvider.overrideWith((ref) => stores[ref.watch(_activeAccount)]!),
        conversationRepositoryProvider.overrideWith((ref) => ref.watch(_activeAccount) == _accountA ? a : b),
        chatEventsProvider.overrideWithValue(const NoChatEvents()),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
    addTearDown(container.dispose);
    await _load(container);
    final clearing = container.read(conversationControllerProvider(_chat).notifier).clear();
    await _settle();
    container.read(_activeAccount.notifier).switchTo(_accountB);
    await _settle();
    expect(container.read(conversationControllerProvider(_chat)), isA<ConvReady>());
    a.clearGate!.complete();
    await clearing;
    expect(container.read(conversationControllerProvider(_chat)), isA<ConvReady>());
    expect(b.loads, isNotEmpty);
  });

  test('reconnect gap beyond newest page keeps a cursor for the missing history', () async {
    final repo = _Repository();
    List<ChatMessage> messages(int first, int last) => [
      for (var i = first; i <= last; i++)
        ChatMessage(
          id: 'message-$i',
          clientMsgId: 'attempt-$i',
          fromMe: true,
          text: 'Message $i',
          createdAt: DateTime.utc(2026, 12, 4).add(Duration(seconds: i)),
          status: MessageStatus.sent,
        ),
    ];
    repo.pages[null] = MessagePage(meta: repo.meta, items: messages(1, 50), nextCursor: null);
    final container = _container(
      repo: repo,
      store: ChatLocalStore(storage: _MemoryStorage()),
    );
    addTearDown(container.dispose);
    expect((await _load(container)).nextCursor, isNull);
    repo.pages[null] = MessagePage(meta: repo.meta, items: messages(101, 150), nextCursor: '100');
    repo.pages['100'] = MessagePage(meta: repo.meta, items: messages(51, 100), nextCursor: '50');
    repo.pages['50'] = MessagePage(meta: repo.meta, items: messages(1, 50), nextCursor: null);
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    await controller.refresh();
    expect((container.read(conversationControllerProvider(_chat)) as ConvReady).nextCursor, '100');
    await controller.loadOlder();
    final bridged = container.read(conversationControllerProvider(_chat)) as ConvReady;
    expect(repo.cursors.last, '100');
    expect(bridged.messages.map((m) => m.id), messages(51, 150).map((m) => m.id));
    expect(bridged.nextCursor, '50');
    await controller.loadOlder();
    final complete = container.read(conversationControllerProvider(_chat)) as ConvReady;
    expect(complete.messages.map((m) => m.id), messages(1, 150).map((m) => m.id));
    expect(complete.nextCursor, isNull);
  });

  test('mounted controller binds a new event source after offline initialization', () async {
    final repo = _Repository(meta: _meta(state: ChatThreadState.open));
    final store = ChatLocalStore(storage: _MemoryStorage());
    final bus = ChatEventBus();
    addTearDown(bus.close);
    final container = ProviderContainer(
      overrides: [
        chatAccountProvider.overrideWithValue(_accountA),
        chatLocalStoreProvider.overrideWithValue(store),
        conversationRepositoryProvider.overrideWithValue(repo),
        chatEventsProvider.overrideWith((ref) => ref.watch(_eventSource)),
        onlineProvider.overrideWith((ref) => Stream.value(false)),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4)),
      ],
    );
    addTearDown(container.dispose);
    await _load(container);
    final controller = container.read(conversationControllerProvider(_chat).notifier);
    expect(await controller.send('Keep this local attempt during socket replacement'), isTrue);
    final queuedId = (await store.pending(_accountA)).single.clientMsgId;
    final transitions = <ConvState>[];
    final observer = container.listen(conversationControllerProvider(_chat), (_, next) => transitions.add(next));
    addTearDown(observer.close);

    container.read(_eventSource.notifier).replace(bus);
    await _settle();
    expect(container.read(conversationControllerProvider(_chat).notifier), same(controller));
    expect(transitions.whereType<ConvLoading>(), isEmpty);
    expect(
      (container.read(conversationControllerProvider(_chat)) as ConvReady).messages.single.status,
      MessageStatus.sending,
    );
    bus.add(
      MessageArrived(
        _chat,
        ChatMessage(
          id: 'peer-after-source-change',
          clientMsgId: null,
          fromMe: false,
          text: 'Delivered by the replacement socket',
          createdAt: DateTime.utc(2026, 12, 4),
          status: MessageStatus.sent,
        ),
      ),
    );
    await _settle();
    final ready = container.read(conversationControllerProvider(_chat)) as ConvReady;
    expect(ready.messages.map((message) => message.text), [
      'Keep this local attempt during socket replacement',
      'Delivered by the replacement socket',
    ]);
    expect((await store.pending(_accountA)).single.clientMsgId, queuedId);
    expect(repo.sends, isEmpty);
  });

  for (final match in ['optimistic attempt', 'late socket message']) {
    test('a newest-page $match does not hide a missing reconnect page', () async {
      final repo = _Repository(meta: _meta(state: ChatThreadState.open));
      final events = ChatEventBus();
      addTearDown(events.close);
      final store = ChatLocalStore(storage: _MemoryStorage());
      List<ChatMessage> history(int first, int last, {String? newestClientId}) => [
        for (var i = first; i <= last; i++)
          ChatMessage(
            id: 'message-$i',
            clientMsgId: i == last && newestClientId != null ? newestClientId : 'attempt-$i',
            fromMe: true,
            text: 'Message $i',
            createdAt: DateTime.utc(2026, 12, 4).add(Duration(seconds: i)),
            status: MessageStatus.sent,
            sequence: i,
          ),
      ];
      repo.pages[null] = MessagePage(meta: repo.meta, items: history(1, 50), nextCursor: null);
      final container = _container(repo: repo, store: store, online: false, events: events);
      addTearDown(container.dispose);
      await _load(container);
      String? queuedId;
      if (match == 'optimistic attempt') {
        expect(await container.read(conversationControllerProvider(_chat).notifier).send('Message 150'), isTrue);
        queuedId = (await store.pending(_accountA)).single.clientMsgId;
      } else {
        events.add(MessageArrived(_chat, history(150, 150).single));
        await _settle();
      }
      repo.pages[null] = MessagePage(
        meta: repo.meta,
        items: history(101, 150, newestClientId: queuedId),
        nextCursor: '100',
      );
      repo.pages['100'] = MessagePage(meta: repo.meta, items: history(51, 100), nextCursor: '50');
      final controller = container.read(conversationControllerProvider(_chat).notifier);
      await controller.refresh();
      final newest = container.read(conversationControllerProvider(_chat)) as ConvReady;
      expect(
        newest.nextCursor,
        '100',
        reason: 'Matching a newest message does not prove the oldest remote edge is present',
      );
      expect(newest.messages.map((m) => m.id), history(101, 150).map((m) => m.id));
      await controller.loadOlder();
      final bridged = container.read(conversationControllerProvider(_chat)) as ConvReady;
      expect(bridged.messages.map((m) => m.id), history(51, 150).map((m) => m.id));
      expect(bridged.nextCursor, '50');
    });
  }

  test('overlapping refresh retains equal-timestamp messages using server sequence', () async {
    final repo = _Repository(meta: _meta(state: ChatThreadState.open));
    List<ChatMessage> history(int first, int last) => [
      for (var i = first; i <= last; i++)
        ChatMessage(
          id: 'message-$i',
          clientMsgId: 'attempt-$i',
          fromMe: true,
          text: 'Message $i',
          createdAt: DateTime.utc(2026, 12, 4),
          status: MessageStatus.sent,
          sequence: i,
        ),
    ];
    repo.pages[null] = MessagePage(meta: repo.meta, items: history(1, 50), nextCursor: null);
    final container = _container(
      repo: repo,
      store: ChatLocalStore(storage: _MemoryStorage()),
    );
    addTearDown(container.dispose);
    await _load(container);
    repo.pages[null] = MessagePage(meta: repo.meta, items: history(25, 74), nextCursor: '24');
    await container.read(conversationControllerProvider(_chat).notifier).refresh();
    final ready = container.read(conversationControllerProvider(_chat)) as ConvReady;
    expect(ready.messages.map((m) => m.sequence), [for (var i = 1; i <= 74; i++) i]);
    expect(ready.messages.map((m) => m.id).toSet(), hasLength(74));
    expect(ready.nextCursor, isNull, reason: 'The retained prefix already includes all older history');
  });
}
