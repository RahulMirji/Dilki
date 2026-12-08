import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_screen.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;
  Object? lastBody;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    lastBody = options.data;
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

class _MemoryChatStorage implements ChatLocalStorage {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

Map<String, Object?> _chatJson({String state = 'OPEN', String role = 'USER', int used = 3, int balance = 120}) => {
  'id': 'C-1',
  'peer': {'id': 'H-1', 'name': 'Priya', 'online': true, 'photo_url': null},
  'viewer_role': role,
  'state': state,
  'muted': false,
  if (role == 'USER') 'quota': {'free_limit': 10, 'free_used': used, 'price_per_message': 3},
  if (role == 'USER') 'balance': balance,
};

Map<String, Object?> _blockChatJson({int nextRequired = 0, int delivered = 0}) => {
  ..._chatJson(used: 10, balance: 0),
  'billing_mode': 'PAID_TEST',
  'quota': {
    'free_limit': 10,
    'free_used': 10,
    'price_per_message': 300,
    'messages_per_block': 4,
    'price_per_block_diamonds': 1,
    'block_sent': 1,
    'block_delivered': delivered,
    'next_send_required_subunits': nextRequired,
  },
};

Map<String, Object?> _msgJson(String id, {bool me = false, String text = 'Hi', String status = 'READ'}) => {
  'id': id,
  'client_msg_id': me ? 'c-$id' : null,
  'from_me': me,
  'text': text,
  'created_at': '2026-10-20T09:01:00Z',
  'status': status,
  'masked': false,
};

ChatMeta _meta({ChatThreadState state = ChatThreadState.open, int used = 3, int balance = 120}) => ChatMeta.fromJson(
  Json.of(_chatJson(state: state.name == 'open' ? 'OPEN' : _wire(state), used: used, balance: balance)),
);

String _wire(ChatThreadState s) => switch (s) {
  ChatThreadState.open => 'OPEN',
  ChatThreadState.requestPending => 'REQUEST_PENDING',
  ChatThreadState.hostNotAccepting => 'HOST_NOT_ACCEPTING',
  ChatThreadState.blocked => 'BLOCKED',
};

ChatMessage _msg(String id, {bool me = false, String text = 'Hi'}) =>
    ChatMessage.fromJson(Json.of(_msgJson(id, me: me, text: text)));

class _FakeRepo implements ConversationRepository {
  MessagePage? page;
  final pages = <String?, MessagePage>{};
  AppFailure? loadError;
  AppFailure? sendError;
  Completer<void>? sendGate;
  final sends = <(String, String)>[];
  final mutes = <MuteDuration>[];
  int clears = 0;
  final blocks = <String>[];
  final unblocks = <String>[];
  int loads = 0;
  var _ids = 0;
  ChatMeta meta = _meta();

  @override
  String newClientMsgId() => 'k-${++_ids}';

  @override
  Future<MessagePage> messages(String chatId, {String? cursor}) async {
    loads++;
    if (loadError != null) throw loadError!;
    return pages[cursor] ?? page ?? MessagePage(meta: meta, items: const [], nextCursor: null);
  }

  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) async {
    sends.add((clientMsgId, text));
    await sendGate?.future;
    if (sendError != null) throw sendError!;
    return SentMessage(
      message: ChatMessage(
        id: 'S-${sends.length}',
        clientMsgId: clientMsgId,
        fromMe: true,
        text: text,
        createdAt: DateTime.utc(2026, 10, 20, 10),
        status: MessageStatus.sent,
      ),
      meta: meta,
    );
  }

  @override
  Future<ChatMeta> mute(String chatId, MuteDuration duration) async {
    mutes.add(duration);
    return meta.copyWith(muted: duration != MuteDuration.off);
  }

  @override
  Future<void> clear(String chatId) async => clears++;

  @override
  Future<void> block(String userId) async => blocks.add(userId);

  @override
  Future<void> unblock(String userId) async => unblocks.add(userId);
}

ProviderContainer _container(_FakeRepo repo, {StreamController<bool>? online, ChatEvents? events}) {
  final c = ProviderContainer(
    overrides: [
      conversationRepositoryProvider.overrideWithValue(repo),
      onlineProvider.overrideWith((ref) => online?.stream ?? Stream.value(true)),
      chatEventsProvider.overrideWithValue(events ?? const NoChatEvents()),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 20, 10)),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<ConvReady> _loaded(ProviderContainer c, [String id = 'C-1']) async {
  final sub = c.listen(conversationControllerProvider(id), (_, _) {});
  addTearDown(sub.close);
  for (var i = 0; i < 20 && c.read(conversationControllerProvider(id)) is ConvLoading; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return c.read(conversationControllerProvider(id)) as ConvReady;
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('JSON mapping', () {
    test('a reserved chat block permits sending without another diamond and rejects invalid delivery counts', () {
      final meta = ChatMeta.fromJson(Json.of(_blockChatJson()));
      final quota = meta.quota!;
      expect(quota.messagesPerBlock, 4);
      expect(quota.pricePerBlockDiamonds, 1);
      expect(quota.blockSent, 1);
      expect(quota.blockDelivered, 0);
      expect(quota.nextSendRequiredSubunits, 0);
      expect(quota.pricePaise, isNull);
      expect(meta.balance, 0);
      expect(meta.balanceTooLow, isFalse);
      expect(ChatMeta.fromJson(Json.of(_blockChatJson(nextRequired: 300))).balanceTooLow, isTrue);
      expect(() => ChatMeta.fromJson(Json.of(_blockChatJson(delivered: 2))), throwsA(isA<ContractFailure>()));
    });

    test('a messages page maps the chat, the quota and each message', () async {
      final server = _Server(200, {
        'chat': _chatJson(),
        'items': [_msgJson('M-1'), _msgJson('M-2', me: true, status: 'DELIVERED')],
        'next_cursor': 'p2',
      });
      final page = await ConversationRemote(_dio(server)).messages('C-1', cursor: 'p1');
      expect(server.last!.path, '/chats/C-1/messages');
      expect(server.last!.queryParameters, {'cursor': 'p1'});
      expect(page.meta.peer.name, 'Priya');
      expect(page.meta.quota!.freeLeft, 7);
      expect(page.meta.balance, 120);
      expect(page.items.map((m) => m.status), [MessageStatus.read, MessageStatus.delivered]);
      expect(page.items.last.fromMe, isTrue);
      expect(page.nextCursor, 'p2');
    });

    test('masked text is kept exactly as the server sends it', () {
      final m = ChatMessage.fromJson(
        Json.of({..._msgJson('M-3'), 'text': 'My number is XXXXXXXX, message me there', 'masked': true}),
      );
      expect(m.text, 'My number is XXXXXXXX, message me there');
      expect(m.masked, isTrue);
    });

    test('a host viewer needs no quota; a blocked thread parses as blocked', () {
      final host = ChatMeta.fromJson(Json.of(_chatJson(role: 'HOST')));
      expect(host.viewerIsHost, isTrue);
      expect(host.quota, isNull);
      final blocked = ChatMeta.fromJson(Json.of(_chatJson(state: 'BLOCKED')));
      expect(blocked.state, ChatThreadState.blocked);
    });

    test('bad data throws ContractFailure', () async {
      for (final bad in <Map<String, Object?>>[
        {..._msgJson('M'), 'status': 'SEEN'},
        {..._msgJson('M'), 'created_at': null},
        {..._msgJson('M')}..remove('text'),
      ]) {
        expect(() => ChatMessage.fromJson(Json.of(bad)), throwsA(isA<ContractFailure>()), reason: '$bad');
      }
      expect(
        () => ChatMeta.fromJson(Json.of({..._chatJson(), 'viewer_role': 'ADMIN'})),
        throwsA(isA<ContractFailure>()),
      );
      expect(() => ChatMeta.fromJson(Json.of({..._chatJson()}..remove('quota'))), throwsA(isA<ContractFailure>()));
      expect(
        () => ChatMeta.fromJson(
          Json.of({
            ..._chatJson(),
            'quota': {'free_limit': 10, 'free_used': -1, 'price_per_message': 3},
          }),
        ),
        throwsA(isA<ContractFailure>()),
      );
      final server = _Server(200, {'chat': _chatJson(), 'items': 'none'});
      await expectLater(ConversationRemote(_dio(server)).messages('C-1'), throwsA(isA<ContractFailure>()));
    });

    test('send carries client_msg_id; mute, clear, block and unblock use their paths', () async {
      final server = _Server(201, {'message': _msgJson('S-1', me: true, status: 'SENT'), 'chat': _chatJson()});
      final remote = ConversationRemote(_dio(server), clientMsgId: () => 'fixed');
      expect(remote.newClientMsgId(), 'fixed');
      final sent = await remote.send('C-1', clientMsgId: 'k-1', text: 'Hello');
      expect(server.last!.method, 'POST');
      expect(server.lastBody, {'client_msg_id': 'k-1', 'text': 'Hello'});
      expect(sent.message.status, MessageStatus.sent);

      final patch = _Server(200, {'chat': _chatJson()});
      await ConversationRemote(_dio(patch)).mute('C-1', MuteDuration.eightHours);
      expect((patch.last!.method, patch.last!.path), ('PATCH', '/chats/C-1'));
      expect(patch.lastBody, {'mute': '8h'});
      await ConversationRemote(_dio(patch)).clear('C-1');
      expect(patch.lastBody, {'clear': true});

      final blocks = _Server(201, {
        'block': {'id': 'B-7', 'user_id': 'H-1'},
      });
      await ConversationRemote(_dio(blocks)).block('H-1');
      expect(blocks.last!.path, '/blocks');
      expect(blocks.lastBody, {'user_id': 'H-1'});
      await ConversationRemote(_dio(blocks)).unblock('H-1');
      expect((blocks.last!.method, blocks.last!.path), ('DELETE', '/blocks/H-1'));
    });

    test('an API error maps to ApiFailure with its code', () async {
      final server = _Server(402, {
        'error': {'code': 'CHAT_INSUFFICIENT_BALANCE', 'message': 'Not enough diamonds.'},
      });
      await expectLater(
        ConversationRemote(_dio(server)).send('C-1', clientMsgId: 'k', text: 'x'),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'CHAT_INSUFFICIENT_BALANCE')),
      );
    });

    test('quota and balance decide whether the composer is enabled', () {
      expect(_meta(used: 10, balance: 2).balanceTooLow, isTrue);
      expect(_meta(used: 10, balance: 3).balanceTooLow, isFalse);
      expect(_meta(used: 9, balance: 0).balanceTooLow, isFalse);
    });
  });

  group('controller', () {
    test('loads, then fails and retries', () async {
      final repo = _FakeRepo()..loadError = const NetworkFailure();
      final c = _container(repo);
      c.listen(conversationControllerProvider('C-1'), (_, _) {});
      expect(c.read(conversationControllerProvider('C-1')), isA<ConvLoading>());
      await _settle();
      expect(c.read(conversationControllerProvider('C-1')), isA<ConvFailed>());
      repo.loadError = null;
      repo.page = MessagePage(meta: repo.meta, items: [_msg('M-1')], nextCursor: null);
      await c.read(conversationControllerProvider('C-1').notifier).retryLoad();
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).messages.single.id, 'M-1');
    });

    test('send is optimistic: Sending at once, the server copy on success', () async {
      final repo = _FakeRepo()..sendGate = Completer<void>();
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      final sending = ctrl.send('  Sounds great, 9 pm?  ');
      final during = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(during.messages.single.status, MessageStatus.sending);
      expect(during.messages.single.text, 'Sounds great, 9 pm?');
      repo.sendGate!.complete();
      await sending;
      final after = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(after.messages.single.id, 'S-1');
      expect(after.messages.single.status, MessageStatus.sent);
      expect(repo.sends.single, ('k-1', 'Sounds great, 9 pm?'));
    });

    test('blank text and a thread that takes no messages send nothing', () async {
      final repo = _FakeRepo();
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.send('   ');
      expect(repo.sends, isEmpty);

      final pending = _FakeRepo()..meta = _meta(state: ChatThreadState.requestPending);
      final c2 = _container(pending);
      await _loaded(c2, 'C-2');
      await c2.read(conversationControllerProvider('C-2').notifier).send('Hi');
      expect(pending.sends, isEmpty);

      final low = _FakeRepo()..meta = _meta(used: 10, balance: 2);
      final c3 = _container(low);
      expect((await _loaded(c3, 'C-3')).canSend, isFalse);
      await c3.read(conversationControllerProvider('C-3').notifier).send('Hi');
      expect(low.sends, isEmpty);
    });

    test('a failed send is marked Failed; retry resends with the same client_msg_id', () async {
      final repo = _FakeRepo()..sendError = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.send('Want to call later tonight?');
      final failed = (c.read(conversationControllerProvider('C-1')) as ConvReady).messages.single;
      expect(failed.status, MessageStatus.failed);

      repo.sendError = null;
      await ctrl.retry(failed);
      final s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages, hasLength(1));
      expect(s.messages.single.status, MessageStatus.sent);
      expect(repo.sends.map((x) => x.$1), ['k-1', 'k-1']);
    });

    test('rapid double send of the same message goes out once', () async {
      final repo = _FakeRepo()
        ..sendError = const NetworkFailure()
        ..sendGate = Completer<void>();
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      final first = ctrl.send('Hi');
      repo.sendGate!.complete();
      await first;
      final failed = (c.read(conversationControllerProvider('C-1')) as ConvReady).messages.single;
      repo
        ..sendError = null
        ..sendGate = Completer<void>();
      final a = ctrl.retry(failed);
      final b = ctrl.retry(failed);
      repo.sendGate!.complete();
      await Future.wait([a, b]);
      expect(repo.sends, hasLength(2));
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).messages, hasLength(1));
    });

    test('offline: messages wait as Sending, then go out in order on reconnect', () async {
      final online = StreamController<bool>.broadcast();
      addTearDown(online.close);
      final repo = _FakeRepo();
      final c = _container(repo, online: online);
      c.listen(onlineProvider, (_, _) {});
      online.add(false);
      await _loaded(c);
      await _settle();
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.send('one');
      await ctrl.send('two');
      final waiting = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(waiting.messages.map((m) => m.status), [MessageStatus.sending, MessageStatus.sending]);
      expect(repo.sends, isEmpty);

      online.add(true);
      await _settle();
      expect(repo.sends.map((s) => s.$2), ['one', 'two']);
      final after = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(after.messages.map((m) => m.status), [MessageStatus.sent, MessageStatus.sent]);
    });

    test('events: a new message, a read receipt, typing that times out', () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()..page = MessagePage(meta: _meta(), items: [_msg('M-1', me: true)], nextCursor: null);
      final c = _container(repo, events: bus);
      await _loaded(c);
      bus.add(const PeerTyping('C-1', typing: true));
      await _settle();
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).peerTyping, isTrue);
      bus
        ..add(const MessageStatusChanged('C-1', messageId: 'M-1', status: MessageStatus.read))
        ..add(MessageArrived('C-1', _msg('M-2', text: 'Hello')))
        ..add(MessageArrived('C-other', _msg('X-1')));
      await _settle();
      final s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages.map((m) => m.id), ['M-1', 'M-2']);
      expect(s.messages.first.status, MessageStatus.read);
      expect(s.peerTyping, isFalse);
    });

    test('a socket resync reloads the open thread, so a reply sent during a drop shows', () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()..page = MessagePage(meta: _meta(), items: [_msg('M-1')], nextCursor: null);
      final c = _container(repo, events: bus);
      await _loaded(c);
      // The reply reached the server while the socket was down; REST has it.
      repo.page = MessagePage(
        meta: _meta(),
        items: [
          _msg('M-1'),
          _msg('M-2', text: 'Missed me?'),
        ],
        nextCursor: null,
      );
      bus.add(const ChatResync());
      await _settle();
      final s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages.map((m) => m.text), ['Hi', 'Missed me?']);
      expect(repo.loads, 2);
    });

    test('an event during the first load reads the thread again once it is in', () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()..page = MessagePage(meta: _meta(), items: [_msg('M-1')], nextCursor: null);
      final c = _container(repo, events: bus);
      c.listen(conversationControllerProvider('C-1'), (_, _) {});
      bus.add(MessageArrived('C-1', _msg('M-2')));
      await _settle();
      expect(c.read(conversationControllerProvider('C-1')), isA<ConvReady>());
      expect(repo.loads, 2);
    });

    test('delivered before the send answered is kept; a late delivered never undoes read', () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()
        ..page = MessagePage(meta: _meta(), items: const [], nextCursor: null)
        ..sendGate = Completer<void>();
      final c = _container(repo, events: bus);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      final sending = ctrl.send('Hello');
      await _settle();
      // The peer's phone confirms S-1 before the POST answer arrives here.
      bus.add(const MessageStatusChanged('C-1', messageId: 'S-1', status: MessageStatus.delivered));
      await _settle();
      repo.sendGate!.complete();
      await sending;
      MessageStatus status() => (c.read(conversationControllerProvider('C-1')) as ConvReady).messages.single.status;
      expect(status(), MessageStatus.delivered);
      bus.add(const MessageStatusChanged('C-1', messageId: 'S-1', status: MessageStatus.read));
      await _settle();
      bus.add(const MessageStatusChanged('C-1', messageId: 'S-1', status: MessageStatus.delivered));
      await _settle();
      expect(status(), MessageStatus.read);
    });

    test("the host's reply to a pending request reloads the thread, which opens the composer", () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()
        ..meta = _meta(state: ChatThreadState.requestPending)
        ..page = MessagePage(
          meta: _meta(state: ChatThreadState.requestPending),
          items: [_msg('M-1', me: true)],
          nextCursor: null,
        );
      final c = _container(repo, events: bus);
      expect((await _loaded(c)).canSend, isFalse);
      repo.page = MessagePage(meta: _meta(), items: [_msg('M-1', me: true), _msg('M-2')], nextCursor: null);
      bus.add(MessageArrived('C-1', _msg('M-2')));
      await _settle();
      final s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.meta.state, ChatThreadState.open);
      expect(s.canSend, isTrue);
    });

    test('refresh keeps older pages and their cursor; without them the newest cursor wins', () async {
      ChatMessage at(String id, int minute) => ChatMessage.fromJson(
        Json.of({..._msgJson(id), 'created_at': '2026-10-20T09:${minute.toString().padLeft(2, '0')}:00Z'}),
      );
      final repo = _FakeRepo()
        ..pages[null] = MessagePage(meta: _meta(), items: [at('M-5', 5)], nextCursor: 'p2')
        ..pages['p2'] = MessagePage(meta: _meta(), items: [at('M-1', 1)], nextCursor: 'p3');
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.loadOlder();
      repo.pages[null] = MessagePage(meta: _meta(), items: [at('M-5', 5), at('M-6', 6)], nextCursor: 'p2');
      await ctrl.refresh();
      var s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages.map((m) => m.id), ['M-1', 'M-5', 'M-6']);
      expect(s.nextCursor, 'p3');

      // Cleared elsewhere: the newest page is all there is, and it has no cursor.
      repo.pages[null] = MessagePage(meta: _meta(), items: [at('M-7', 7)], nextCursor: null);
      await ctrl.clear();
      await ctrl.refresh();
      s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages.map((m) => m.id), ['M-7']);
      expect(s.nextCursor, isNull);
    });

    test('loadOlder prepends the older page; a failure keeps the thread', () async {
      final repo = _FakeRepo()
        ..pages[null] = MessagePage(meta: _meta(), items: [_msg('M-5')], nextCursor: 'p2')
        ..pages['p2'] = MessagePage(meta: _meta(), items: [_msg('M-1'), _msg('M-5')], nextCursor: null);
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.loadOlder();
      final s = c.read(conversationControllerProvider('C-1')) as ConvReady;
      expect(s.messages.map((m) => m.id), ['M-1', 'M-5']);
      expect(s.nextCursor, isNull);
      await ctrl.loadOlder();
      expect(repo.loads, 2);
    });

    test('mute, clear, block and unblock', () async {
      final repo = _FakeRepo()..page = MessagePage(meta: _meta(), items: [_msg('M-1')], nextCursor: null);
      final c = _container(repo);
      await _loaded(c);
      final ctrl = c.read(conversationControllerProvider('C-1').notifier);
      await ctrl.mute(MuteDuration.week);
      expect(repo.mutes, [MuteDuration.week]);
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).meta.muted, isTrue);
      await ctrl.clear();
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).messages, isEmpty);
      await ctrl.block();
      expect(repo.blocks, ['H-1']);
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).meta.state, ChatThreadState.blocked);
      await ctrl.unblock();
      expect(repo.unblocks, ['H-1']);
      expect((c.read(conversationControllerProvider('C-1')) as ConvReady).meta.state, ChatThreadState.open);
    });
  });

  group('screen', () {
    Future<(_FakeRepo, GoRouter)> pump(
      WidgetTester t, {
      bool online = true,
      ChatMeta? meta,
      String location = '/screen/28?host=H-1',
      ChatLocalStore? localStore,
    }) async {
      await loadAppFonts();
      t.view.physicalSize = const Size(390, 844) * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final repo = _FakeRepo();
      repo
        ..meta = meta ?? _meta()
        ..page = MessagePage(
          meta: repo.meta,
          items: [_msg('M-1', text: 'Hi! Thanks for following me')],
          nextCursor: null,
        );
      final router = GoRouter(
        initialLocation: '/screen/16',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '28' => ConversationScreen(params: state.uri.queryParameters),
              final id => Text('screen $id ${state.uri.queryParameters}'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            conversationRepositoryProvider.overrideWithValue(repo),
            if (localStore != null) chatAccountProvider.overrideWithValue('00000000-0000-4000-8000-000000000001'),
            if (localStore != null) chatLocalStoreProvider.overrideWithValue(localStore),
            onlineProvider.overrideWith((ref) => Stream.value(online)),
            clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 20, 10)),
            remoteConfigProvider.overrideWith(
              (ref) async => const RemoteConfig(
                minSupportedVersion: '1.0.0',
                maintenance: Maintenance(active: false),
                features: {},
                otpLength: 6,
                links: {},
              ),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      // 16 must be on the stack first, so 28 has a page to go back to.
      await t.pumpAndSettle();
      unawaited(router.push(location));
      await t.pumpAndSettle();
      return (repo, router);
    }

    testWidgets('without a thread or a host (18 -> Message used to pass peer) it says so, no crash', (t) async {
      final (repo, router) = await pump(t, location: '/screen/28?peer=U-7');
      expect(t.takeException(), isNull);
      expect(find.text('Chat not available'), findsOneWidget);
      expect(repo.loads, 0);
      expect(router.canPop(), isTrue);
      await t.tap(find.text('Go back'));
      await t.pumpAndSettle();
      expect(find.text('screen 16 {}'), findsOneWidget);
    });

    testWidgets('phone size: the thread, a send, the overflow Report opens 39', (t) async {
      final (repo, _) = await pump(t);
      expect(find.text('Hi! Thanks for following me'), findsOneWidget);
      expect(find.text('7 of 10 free messages left today'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.enterText(find.byType(TextField), 'Sounds great, 9 pm?');
      await t.pump();
      await t.tap(find.bySemanticsLabel('Send'));
      await t.pump(const Duration(seconds: 1));
      expect(repo.sends.single.$2, 'Sounds great, 9 pm?');
      expect(find.text('Sounds great, 9 pm?'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);

      // More unfocuses the field, so the caret stops and the sheet can settle.
      await t.tap(find.bySemanticsLabel('More options'));
      await t.pumpAndSettle();
      await t.tap(find.text('Report'));
      await t.pumpAndSettle();
      expect(find.text('screen 39 {host: H-1, chat: C-1}'), findsOneWidget);
    });

    testWidgets('rapid Send taps keep one send and one durable attempt while the response is pending', (t) async {
      final store = ChatLocalStore(storage: _MemoryChatStorage());
      final (repo, _) = await pump(t, localStore: store);
      repo.sendGate = Completer<void>();
      await t.enterText(find.byType(TextField), 'Send this message once');
      await t.pump();
      await t.tap(find.bySemanticsLabel('Send'));
      await t.pump();
      await t.tap(find.bySemanticsLabel('Send'));
      await t.tap(find.bySemanticsLabel('Send'));
      await t.pump();
      expect(repo.sends, [('k-1', 'Send this message once')]);
      final pending = await store.pending('00000000-0000-4000-8000-000000000001');
      expect(pending, hasLength(1));
      expect(pending.single.clientMsgId, 'k-1');
      repo.sendGate!.complete();
      await t.pump(const Duration(seconds: 1));
      expect(repo.sends, hasLength(1));
      expect(await store.pending('00000000-0000-4000-8000-000000000001'), isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('a muted thread offers Unmute, which sends mute off', (t) async {
      final (repo, _) = await pump(t, meta: _meta().copyWith(muted: true));
      await t.tap(find.bySemanticsLabel('More options'));
      await t.pumpAndSettle();
      expect(find.text('Mute'), findsNothing);
      await t.tap(find.text('Unmute'));
      await t.pumpAndSettle();
      expect(repo.mutes, [MuteDuration.off]);
      expect(find.text('Notifications on'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('More options'));
      await t.pumpAndSettle();
      expect(find.text('Mute'), findsOneWidget, reason: 'unmuted: Mute again');
    });

    testWidgets('block asks first, then shows Unblock', (t) async {
      final (repo, _) = await pump(t);
      await t.tap(find.bySemanticsLabel('More options'));
      await t.pumpAndSettle();
      await t.tap(find.text('Block'));
      await t.pumpAndSettle();
      expect(find.text('Block Priya?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(repo.blocks, isEmpty);

      await t.tap(find.bySemanticsLabel('More options'));
      await t.pumpAndSettle();
      await t.tap(find.text('Block'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(GestureDetector, 'Block').last);
      await t.pumpAndSettle();
      expect(repo.blocks, ['H-1']);
      expect(find.text('You blocked this person.'), findsOneWidget);
      expect(find.text('Unblock'), findsOneWidget);
    });

    testWidgets('offline shows the banner and keeps the message as Sending', (t) async {
      final (repo, _) = await pump(t, online: false);
      expect(find.text("You're offline. Messages will send when you reconnect."), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Hello');
      await t.pump();
      await t.tap(find.bySemanticsLabel('Send'));
      await t.pump(const Duration(seconds: 1));
      expect(repo.sends, isEmpty);
      expect(find.text('Sending'), findsOneWidget);
    });

    testWidgets('all unsettled paid blocks remain visible at the fourth and fifth message boundary', (t) async {
      final data = _blockChatJson();
      data['quota'] = <String, Object?>{
        ...data['quota'] as Map<String, Object?>,
        ...{'pending_blocks': 2, 'pending_delivered': 3, 'pending_messages': 8},
      };
      await pump(t, meta: ChatMeta.fromJson(Json.of(data)));
      expect(find.textContaining('Paid blocks pending: 2 · Delivered: 3/8'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a funded chat block shows delivered-message pricing and keeps its composer enabled', (t) async {
      final (repo, _) = await pump(t, meta: ChatMeta.fromJson(Json.of(_blockChatJson())));
      expect(
        find.text(
          'After your free allowance: 1 diamond(s) per 4 delivered messages · Delivered: 0/4 in this paid block',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('₹'), findsNothing);
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      await t.enterText(find.byType(TextField), 'Continue the funded block');
      await t.pump();
      await t.tap(find.bySemanticsLabel('Send'));
      await t.pump(const Duration(seconds: 1));
      expect(repo.sends.single.$2, 'Continue the funded block');
      expect(t.takeException(), isNull);
    });

    testWidgets('low balance disables the composer and Recharge opens 30', (t) async {
      final (repo, _) = await pump(t, meta: _meta(used: 10, balance: 2));
      expect(find.text('Free messages used for today. Each message now costs 3 diamonds.'), findsOneWidget);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
      await t.tap(find.text('Recharge'));
      await t.pumpAndSettle();
      expect(find.text('screen 30 {from: 28}'), findsOneWidget);
      expect(repo.sends, isEmpty);
    });
  });
}
