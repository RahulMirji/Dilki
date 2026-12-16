import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart'
    show ChatEventBus, ChatEvents, ChatResync, NoChatEvents, chatEventsProvider;
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_controller.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_screen.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/frame_harness.dart';

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    if (status < 0) throw DioException.connectionError(requestOptions: options, reason: 'offline');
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

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

const _chatJson = {
  'id': 'chat_1',
  'peer': {'id': 'p1', 'name': 'Priya', 'photo_url': null, 'verified': true},
  'last_message': {'text': 'See you tonight at 9?', 'at': '2026-10-28T04:11:00Z'},
  'unread_count': 2,
  'typing': false,
  'muted': false,
};

const _requestJson = {
  'id': 'req_1',
  'user': {'id': 'u1', 'name': 'Rohan_K', 'photo_url': null, 'verified': false},
  'recharged_tier': 5000,
  'new_user': false,
  'preview': 'Hi',
  'created_at': '2026-10-28T04:00:00Z',
};

const _noticeJson = {
  'id': 'ntc_1',
  'kind': 'SAFETY',
  'title': 'Safety reminder',
  'body': 'Never share your OTP.',
  'created_at': '2026-10-28T04:00:00Z',
};

ChatSummary _chat(String id, {String name = 'Priya', bool muted = false}) => ChatSummary.fromJson(
  Json.of({
    ..._chatJson,
    'id': id,
    'peer': {..._chatJson['peer']! as Map, 'name': name},
    'muted': muted,
  }),
);

ChatRequest _request(String id) => ChatRequest.fromJson(Json.of({..._requestJson, 'id': id}));

class _MemoryCache implements ChatListCache {
  final saved = <String, Object?>{};

  @override
  Future<Object?> read(String scope) async => saved[scope];

  @override
  Future<void> write(String scope, Object? body) async => saved[scope] = body;
}

class _FakeRepo implements ChatRepository {
  final pages = <String?, ChatPage<ChatSummary>>{};
  final queries = <(String?, String?)>[];
  ChatPage<ChatSummary>? cached;
  AppFailure? chatsFailure;
  AppFailure? actionFailure;
  Completer<void>? gate;
  ChatRequests requestsAnswer = ChatRequests(items: [_request('req_1'), _request('req_2')], expiryDays: 7);
  ChatPage<SystemNotice> noticesAnswer = const ChatPage(items: [], nextCursor: null);
  final muted = <String, bool>{};
  final deleted = <String>[];
  final accepted = <String>[];
  final declined = <String>[];
  var noticeCalls = 0;
  var requestCalls = 0;

  @override
  Future<ChatPage<ChatSummary>> chats({String? query, String? cursor}) async {
    queries.add((query, cursor));
    // The answer is fixed when the request starts, so a gated request answers with older data.
    final answer = pages[cursor] ?? const ChatPage<ChatSummary>(items: [], nextCursor: null);
    final failure = chatsFailure;
    final g = gate;
    if (g != null) await g.future;
    if (failure != null) throw failure;
    return answer;
  }

  @override
  Future<ChatPage<ChatSummary>?> cachedChats() async => cached;

  @override
  Future<void> setMuted(String chatId, {required bool muted}) async {
    if (actionFailure != null) throw actionFailure!;
    this.muted[chatId] = muted;
  }

  @override
  Future<void> delete(String chatId) async {
    if (actionFailure != null) throw actionFailure!;
    deleted.add(chatId);
  }

  @override
  Future<ChatRequests> requests() async {
    requestCalls++;
    return requestsAnswer;
  }

  @override
  Future<String> accept(String requestId) async {
    if (actionFailure != null) throw actionFailure!;
    accepted.add(requestId);
    return 'chat_from_$requestId';
  }

  @override
  Future<void> decline(String requestId) async {
    if (actionFailure != null) throw actionFailure!;
    declined.add(requestId);
  }

  @override
  Future<ChatPage<SystemNotice>> notices({String? cursor}) async {
    noticeCalls++;
    return noticesAnswer;
  }
}

class _PagedRepo extends _FakeRepo implements PagedChatRequestsRepository {
  ChatRequests nextPage = const ChatRequests(items: [], expiryDays: 7);
  Completer<ChatRequests>? pageGate;
  final requestedCursors = <String?>[];
  @override
  Future<ChatRequests> requestPage({String? cursor}) async {
    requestedCursors.add(cursor);
    return pageGate?.future ?? nextPage;
  }
}

HostAvailability _availability({required bool chat}) => HostAvailability.fromJson(
  Json.of({
    'owned_by_this_device': true,
    'lease_id': '00000000-0000-4000-8000-000000000001',
    'expires_at': '2026-11-28T00:00:45Z',
    'server_time': '2026-11-28T00:00:00Z',
    'online': true,
    'on_call': false,
    'channels': {'voice': true, 'video': true, 'chat': chat},
    'requirements': {
      'languages': ['English'],
      'terms_accepted': true,
      'languages_confirmed': true,
      'missing': <String>[],
    },
    'auto_offline': null,
  }),
);

class _FakeHostOps implements HostOpsRepository {
  _FakeHostOps({required this.chat});

  bool chat;
  var failSet = false;
  var availabilityReads = 0;
  final leases = <String?>[];

  @override
  Future<HostAvailability> availability() async {
    availabilityReads++;
    return _availability(chat: chat);
  }

  @override
  Future<HostAvailability> setAvailability({
    bool? online,
    Map<HostChannel, bool> channels = const {},
    String? leaseId,
    bool renew = false,
  }) async {
    leases.add(leaseId);
    if (failSet) throw const NetworkFailure();
    chat = channels[HostChannel.chat] ?? chat;
    return _availability(chat: chat);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Arjun',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 120,
    availableEarnings: 0,
    isApprovedHost: false,
    unreadChats: 3,
  );
}

ProviderContainer _container(_FakeRepo repo, {bool host = false, _FakeHostOps? hostOps, ChatEvents? events}) {
  final c = ProviderContainer(
    overrides: [
      chatRepositoryProvider.overrideWithValue(repo),
      chatEventsProvider.overrideWithValue(events ?? const NoChatEvents()),
      hostOpsRepositoryProvider.overrideWithValue(hostOps ?? _FakeHostOps(chat: true)),
    ],
  );
  addTearDown(c.dispose);
  c.listen(chatListControllerProvider(host), (_, _) {});
  return c;
}

void main() {
  test('host requests load the next cursor and deduplicate overlapping pages', () async {
    final repo = _PagedRepo()
      ..requestsAnswer = ChatRequests(items: [_request('one')], expiryDays: 7, nextCursor: 'page-two')
      ..nextPage = ChatRequests(items: [_request('one'), _request('two')], expiryDays: 7);
    final container = _container(repo, host: true);
    addTearDown(container.dispose);
    final provider = chatListControllerProvider(true);
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    final controller = container.read(provider.notifier);
    await controller.setTab(ChatListTab.requests);
    await controller.loadMore();
    final state = container.read(provider).requests as RequestsLoaded;
    expect(state.requests.items.map((r) => r.id), ['one', 'two']);
    expect(state.requests.nextCursor, isNull);
    expect(repo.requestedCursors, ['page-two']);
  });

  test('accepting a request fences an older page and clears its loading state', () async {
    final repo = _PagedRepo()
      ..requestsAnswer = ChatRequests(items: [_request('one'), _request('two')], expiryDays: 7, nextCursor: 'older')
      ..pageGate = Completer<ChatRequests>();
    final container = _container(repo, host: true);
    addTearDown(container.dispose);
    final provider = chatListControllerProvider(true);
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    final controller = container.read(provider.notifier);
    await controller.setTab(ChatListTab.requests);
    final pending = controller.loadMore();
    await pumpEventQueue();
    expect((container.read(provider).requests as RequestsLoaded).loadingMore, isTrue);
    await controller.accept(_request('one'));
    repo.pageGate!.complete(ChatRequests(items: [_request('one'), _request('three')], expiryDays: 7));
    await pending;
    final state = container.read(provider).requests as RequestsLoaded;
    expect(state.requests.items.map((r) => r.id), ['two']);
    expect(state.loadingMore, isFalse);
  });
  group('chat models', () {
    test('a conversation maps every field; last_message may be null', () {
      final c = ChatSummary.fromJson(Json.of(_chatJson));
      expect(c.peer.name, 'Priya');
      expect(c.peer.verified, isTrue);
      expect(c.lastMessage!.at.isUtc, isFalse);
      expect(c.unreadCount, 2);
      expect(ChatSummary.fromJson(Json.of({..._chatJson, 'last_message': null})).lastMessage, isNull);
    });

    test('a missing or invalid field is a ContractFailure', () {
      for (final bad in [
        {..._chatJson}..remove('peer'),
        {..._chatJson, 'unread_count': -1},
        {..._chatJson, 'typing': 'no'},
        {
          ..._chatJson,
          'peer': {'id': 'p1', 'name': ' ', 'photo_url': null, 'verified': true},
        },
        {
          ..._chatJson,
          'last_message': {'text': 'x', 'at': 'yesterday'},
        },
      ]) {
        expect(() => ChatSummary.fromJson(Json.of(bad)), throwsA(isA<ContractFailure>()), reason: '$bad');
      }
      expect(() => chatPageFromJson({'next_cursor': null}), throwsA(isA<ContractFailure>()));
    });

    test('requests and notices map; bad tier, expiry or kind is a ContractFailure', () {
      final r = ChatRequests.fromJson({
        'items': [
          _requestJson,
          {..._requestJson, 'id': 'req_2', 'recharged_tier': null, 'new_user': true},
        ],
        'expiry_days': 7,
      });
      expect(r.items.map((i) => i.rechargedTier), [5000, null]);
      expect(r.without('req_1').items.single.id, 'req_2');
      expect(
        () => ChatRequests.fromJson({
          'items': [
            {..._requestJson, 'recharged_tier': 0},
          ],
          'expiry_days': 7,
        }),
        throwsA(isA<ContractFailure>()),
      );
      expect(() => ChatRequests.fromJson({'items': <Object>[], 'expiry_days': 0}), throwsA(isA<ContractFailure>()));
      expect(() => ChatRequests.fromJson({'items': <Object>[]}), throwsA(isA<ContractFailure>()));
      final n = noticePageFromJson({
        'items': [_noticeJson],
        'next_cursor': 'p2',
      });
      expect(n.items.single.kind, NoticeKind.safety);
      expect(n.nextCursor, 'p2');
      expect(
        () => noticePageFromJson({
          'items': [
            {..._noticeJson, 'kind': 'PROMO'},
          ],
          'next_cursor': null,
        }),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  group('ChatRemote', () {
    test('GET /chats sends q and cursor and caches only the unfiltered first page', () async {
      final server = _Server(200, {
        'items': [_chatJson],
        'next_cursor': 'p2',
      });
      final cache = _MemoryCache();
      final remote = ChatRemote(_dio(server), cache, () => 'acct');
      final page = await remote.chats();
      expect(server.last!.path, '/chats');
      expect(server.last!.queryParameters, isEmpty);
      expect(page.nextCursor, 'p2');
      expect(cache.saved.keys, ['acct']);
      cache.saved.clear();
      await remote.chats(query: ' pri ', cursor: 'p2');
      expect(server.last!.queryParameters, {'q': 'pri', 'cursor': 'p2'});
      expect(cache.saved, isEmpty);
    });

    test('repository caches by session UUID while the shell has no summary', () async {
      final cache = _MemoryCache();
      final server = _Server(200, {
        'items': [_chatJson],
        'next_cursor': null,
      });
      final c = ProviderContainer(
        overrides: [
          chatAccountProvider.overrideWithValue('00000000-0000-4000-8000-000000000001'),
          chatListCacheProvider.overrideWithValue(cache),
          dioProvider.overrideWithValue(_dio(server)),
        ],
      );
      addTearDown(c.dispose);
      final remote = c.read(chatRepositoryProvider);
      await remote.chats();
      expect(cache.saved.keys, ['00000000-0000-4000-8000-000000000001']);
      expect((await remote.cachedChats())!.items.single.id, 'chat_1');
    });

    test('cachedChats reads the saved copy; none without an account', () async {
      final cache = _MemoryCache()
        ..saved['acct'] = {
          'items': [_chatJson],
          'next_cursor': null,
        };
      final remote = ChatRemote(_dio(_Server(200, null)), cache, () => 'acct');
      expect((await remote.cachedChats())!.items.single.id, 'chat_1');
      expect(await ChatRemote(_dio(_Server(200, null)), cache, () => null).cachedChats(), isNull);
    });

    test('mute, delete, accept, decline and notices use their paths', () async {
      final server = _Server(200, {'chat_id': 'chat_9'});
      final remote = ChatRemote(_dio(server), _MemoryCache(), () => null);
      await remote.setMuted('a/b', muted: true);
      expect(server.last!.method, 'PATCH');
      expect(server.last!.path, '/chats/a%2Fb');
      expect(server.last!.data, {'mute': 'always'});
      await remote.setMuted('chat_1', muted: false);
      expect(server.last!.data, {'mute': 'off'});
      await remote.delete('chat_1');
      expect((server.last!.method, server.last!.path), ('DELETE', '/chats/chat_1'));
      expect(await remote.accept('req_1'), 'chat_9');
      expect(server.last!.path, '/host/chat-requests/req_1/accept');
      await remote.decline('req_1');
      expect(server.last!.path, '/host/chat-requests/req_1/decline');
      final bad = ChatRemote(_dio(_Server(200, {'chat_id': 3})), _MemoryCache(), () => null);
      await expectLater(bad.accept('req_1'), throwsA(isA<ContractFailure>()));
    });

    test('a connection error is a NetworkFailure', () async {
      final remote = ChatRemote(_dio(_Server(-1, null)), _MemoryCache(), () => 'acct');
      await expectLater(remote.chats(), throwsA(isA<NetworkFailure>()));
    });
  });

  group('ChatListController', () {
    ChatListState read(ProviderContainer c, {bool host = false}) => c.read(chatListControllerProvider(host));
    ChatListController ctrl(ProviderContainer c, {bool host = false}) =>
        c.read(chatListControllerProvider(host).notifier);
    List<String> ids(ProviderContainer c) =>
        (read(c).chats as PagedLoaded<ChatSummary>).items.map((x) => x.id).toList();

    testWidgets('Undo restores the same slot and refresh cannot resurrect a pending deletion', (t) async {
      final a = _chat('a'), b = _chat('b'), d = _chat('c');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [a, b, d], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final deletion = ctrl(c).deleteWithUndo(b)!;
      expect(ids(c), ['a', 'c']);
      expect(repo.deleted, isEmpty);
      await ctrl(c).loadChats(keepList: true);
      expect(ids(c), ['a', 'c']);
      await t.pump(const Duration(seconds: 4));
      expect(deletion.undo(), isTrue);
      await t.pump(const Duration(seconds: 2));
      expect(ids(c), ['a', 'b', 'c']);
      expect(repo.deleted, isEmpty);
      expect(await deletion.result, isTrue);
      expect(deletion.undo(), isFalse);
    });

    testWidgets('uncancelled deletion commits once after five seconds and rejects late Undo', (t) async {
      final b = _chat('b');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a'), b], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final deletion = ctrl(c).deleteWithUndo(b)!;
      await t.pump(const Duration(seconds: 4));
      expect(repo.deleted, isEmpty);
      await t.pump(const Duration(seconds: 1));
      expect(await deletion.result, isTrue);
      expect(repo.deleted, ['b']);
      expect(deletion.undo(), isFalse);
      deletion.commit();
      expect(repo.deleted, ['b']);
      expect(ids(c), ['a']);
    });

    testWidgets('failed deferred deletion restores its slot and discards an older refresh', (t) async {
      final b = _chat('b');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a'), b, _chat('c')], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final deletion = ctrl(c).deleteWithUndo(b)!;
      repo.gate = Completer<void>();
      final refresh = ctrl(c).loadChats(keepList: true);
      repo.actionFailure = const NetworkFailure();
      deletion.commit();
      expect(await deletion.result, isFalse);
      repo.gate!.complete();
      await refresh;
      expect(ids(c), ['a', 'b', 'c']);
      expect(repo.deleted, isEmpty);
    });

    testWidgets('deferred deletion uses the captured repository after the list leaves the screen', (t) async {
      final b = _chat('b');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [b], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final deletion = ctrl(c).deleteWithUndo(b)!;
      c.dispose();
      await t.pump(const Duration(seconds: 5));
      expect(await deletion.result, isTrue);
      expect(repo.deleted, ['b']);
      expect(t.takeException(), isNull);
    });

    testWidgets('an old account Undo cannot insert its conversation into the replacement account', (t) async {
      final a = _chat('old'), b = _chat('new');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [a], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final deletion = ctrl(c).deleteWithUndo(a)!;
      repo.pages[null] = ChatPage(items: [b], nextCursor: null);
      c
          .read(sessionProvider.notifier)
          .set(
            const SessionInfo(
              status: AccountStatus.active,
              role: UserRole.user,
              onboardingStep: OnboardingStep.done,
              legalAcceptanceRequired: false,
              strikePending: false,
              raw: {'account_id': 'replacement'},
            ),
          );
      expect(read(c).chats, isA<PagedLoading<ChatSummary>>());
      await t.pump();
      await t.pump();
      expect(ids(c), ['new']);
      expect(deletion.undo(), isTrue);
      await t.pump(const Duration(seconds: 6));
      expect(ids(c), ['new']);
      expect(repo.deleted, isEmpty);
    });

    testWidgets('overlapping failed deletions restore the original relative row order', (t) async {
      final b = _chat('b'), d = _chat('c');
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a'), b, d, _chat('d')], nextCursor: null);
      final c = _container(repo);
      await t.pump();
      final first = ctrl(c).deleteWithUndo(b)!;
      final second = ctrl(c).deleteWithUndo(d)!;
      repo.actionFailure = const NetworkFailure();
      first.commit();
      expect(await first.result, isFalse);
      second.commit();
      expect(await second.result, isFalse);
      expect(ids(c), ['a', 'b', 'c', 'd']);
    });

    test('loads, pages once per cursor, and stops at the last page', () async {
      final repo = _FakeRepo()
        ..pages[null] = ChatPage(items: [_chat('a')], nextCursor: 'p2')
        ..pages['p2'] = ChatPage(items: [_chat('b')], nextCursor: null);
      final c = _container(repo);
      expect(read(c).chats, isA<PagedLoading<ChatSummary>>());
      await pumpEventQueue();
      expect(ids(c), ['a']);
      await Future.wait([ctrl(c).loadMore(), ctrl(c).loadMore()]);
      expect(ids(c), ['a', 'b']);
      await ctrl(c).loadMore();
      expect(repo.queries.length, 2);
    });

    test('a socket resync or a new message reads the list again, once per burst', () async {
      final bus = ChatEventBus();
      addTearDown(bus.close);
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a')], nextCursor: null);
      final c = _container(repo, events: bus);
      await pumpEventQueue();
      expect(repo.queries.length, 1);
      repo.pages[null] = ChatPage(items: [_chat('b'), _chat('a')], nextCursor: null);
      bus
        ..add(const ChatResync())
        ..add(const ChatResync());
      await Future<void>.delayed(ChatListController.liveRefreshDelay + const Duration(milliseconds: 100));
      expect(repo.queries.length, 2);
      expect(ids(c), ['b', 'a']);
    });

    test('offline: the saved copy shows and does not page; without one the error state', () async {
      final repo = _FakeRepo()
        ..chatsFailure = const NetworkFailure()
        ..cached = ChatPage(items: [_chat('a')], nextCursor: 'p2');
      final c = _container(repo);
      await pumpEventQueue();
      final body = read(c).chats as PagedLoaded<ChatSummary>;
      expect(body.cached, isTrue);
      await ctrl(c).loadMore();
      expect(repo.queries.length, 1);

      repo.cached = null;
      await ctrl(c).retry();
      expect(read(c).chats, isA<PagedFailed<ChatSummary>>());
      repo
        ..chatsFailure = null
        ..pages[null] = ChatPage(items: [_chat('b')], nextCursor: null);
      await ctrl(c).retry();
      expect(ids(c), ['b']);
      repo.chatsFailure = const ApiFailure(status: 500, code: 'SERVER_ERROR');
      await ctrl(c).refresh();
      expect(ids(c), ['b']);
    });

    test('search waits for a pause, uses the trimmed text, and drops older answers', () async {
      final pause = ChatListController.searchDelay + Duration(milliseconds: 50);
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      await ctrl(c).setTab(ChatListTab.notices);
      ctrl(c).setQuery('P');
      expect(read(c).tab, ChatListTab.chats);
      ctrl(c).setQuery('Pri ');
      await Future<void>.delayed(pause);
      expect(repo.queries.map((q) => q.$1), [null, 'Pri']);
      ctrl(c).setQuery('Pri');
      await Future<void>.delayed(pause);
      expect(repo.queries.length, 2, reason: 'trailing space only: no new search');

      repo
        ..gate = Completer<void>()
        ..pages[null] = ChatPage(items: [_chat('old')], nextCursor: null);
      ctrl(c).setQuery('Ana');
      await Future<void>.delayed(pause);
      repo.pages[null] = ChatPage(items: [_chat('new')], nextCursor: null);
      ctrl(c).setQuery('Anan');
      await Future<void>.delayed(pause);
      repo.gate!.complete();
      await pumpEventQueue();
      expect(ids(c), ['new']);
    });

    test('mute and delete are optimistic and revert on failure', () async {
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a'), _chat('b'), _chat('c')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      final b = (read(c).chats as PagedLoaded<ChatSummary>).items[1];
      ctrl(c).openSwipe('b');
      expect(await ctrl(c).toggleMute(b), isTrue);
      expect(repo.muted, {'b': true});
      expect((read(c).chats as PagedLoaded<ChatSummary>).items[1].muted, isTrue);
      expect(read(c).openSwipe, isNull);

      repo.actionFailure = const NetworkFailure();
      expect(await ctrl(c).toggleMute(b.withMuted(true)), isFalse);
      expect((read(c).chats as PagedLoaded<ChatSummary>).items[1].muted, isTrue);
      expect(await ctrl(c).delete(b), isFalse);
      expect(ids(c), ['a', 'b', 'c']);

      repo.actionFailure = null;
      expect(await ctrl(c).delete(b), isTrue);
      expect(ids(c), ['a', 'c']);
      expect(repo.deleted, ['b']);
    });

    test('notices load once when the tab first opens', () async {
      final repo = _FakeRepo()
        ..noticesAnswer = ChatPage(items: [SystemNotice.fromJson(Json.of(_noticeJson))], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      expect(repo.noticeCalls, 0);
      await ctrl(c).setTab(ChatListTab.notices);
      await ctrl(c).setTab(ChatListTab.chats);
      await ctrl(c).setTab(ChatListTab.notices);
      expect(repo.noticeCalls, 1);
      expect((read(c).notices as PagedLoaded<SystemNotice>).items.single.kind, NoticeKind.safety);
    });

    test('a user can select empty Requests without host API calls or changing Chats', () async {
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a')], nextCursor: null);
      final c = _container(repo);
      await pumpEventQueue();
      expect(read(c).requests, isNull);
      await ctrl(c).setTab(ChatListTab.requests);
      expect(read(c).tab, ChatListTab.requests);
      await ctrl(c).refresh();
      await ctrl(c).retry();
      expect(repo.requestCalls, 0);
      expect(read(c).requests, isNull);
      await ctrl(c).setTab(ChatListTab.chats);
      expect(ids(c), ['a']);
      expect(repo.deleted, isEmpty);
    });

    test('host: accept moves a request to Chats; decline removes it; failures keep it', () async {
      final repo = _FakeRepo();
      final c = _container(repo, host: true, hostOps: _FakeHostOps(chat: false));
      await pumpEventQueue();
      final s = read(c, host: true);
      expect(s.chatOff, isFalse, reason: 'Legacy call-channel flags never disable message requests');
      final requests = (s.requests! as RequestsLoaded).requests.items;
      expect(requests.map((r) => r.id), ['req_1', 'req_2']);

      repo.actionFailure = const NetworkFailure();
      expect(await ctrl(c, host: true).accept(requests[0]), isNull);
      expect(await ctrl(c, host: true).decline(requests[1]), isFalse);
      var body = read(c, host: true).requests! as RequestsLoaded;
      expect(body.requests.items.length, 2);
      expect(body.busy, isEmpty);

      repo.actionFailure = null;
      final queriesBefore = repo.queries.length;
      expect(await ctrl(c, host: true).accept(requests[0]), 'chat_from_req_1');
      await pumpEventQueue();
      expect(repo.queries.length, queriesBefore + 1, reason: 'Chats reload with the new conversation');
      expect(await ctrl(c, host: true).decline(requests[1]), isTrue);
      body = read(c, host: true).requests! as RequestsLoaded;
      expect(body.requests.items, isEmpty);
      expect(repo.accepted, ['req_1']);
      expect(repo.declined, ['req_2']);
    });

    test('host: a second tap on a busy request does nothing', () async {
      final repo = _FakeRepo();
      final c = _container(repo, host: true);
      await pumpEventQueue();
      final r = (read(c, host: true).requests! as RequestsLoaded).requests.items.first;
      final first = ctrl(c, host: true).accept(r);
      expect(await ctrl(c, host: true).decline(r), isFalse);
      await first;
      expect(repo.declined, isEmpty);
    });

    test('host inbox refresh and resync never read or change calling availability', () async {
      final hostOps = _FakeHostOps(chat: false)..failSet = true;
      final events = ChatEventBus();
      addTearDown(events.close);
      final repo = _FakeRepo();
      final c = _container(repo, host: true, hostOps: hostOps, events: events);
      await pumpEventQueue();
      await ctrl(c, host: true).refresh();
      final beforeResync = repo.queries.length;
      events.add(const ChatResync());
      await Future<void>.delayed(ChatListController.liveRefreshDelay + const Duration(milliseconds: 100));
      expect(repo.queries.length, beforeResync + 1);
      expect(read(c, host: true).chatOff, isFalse);
      expect(hostOps.availabilityReads, 0);
      expect(hostOps.leases, isEmpty);
      expect((read(c, host: true).requests! as RequestsLoaded).requests.items, isNotEmpty);
    });
  });

  group('ChatListScreen', () {
    final en = lookupAppLocalizations(const Locale('en'));

    Future<void> pumpScreen(
      WidgetTester t,
      _FakeRepo repo, {
      String location = '/screen/27',
      bool online = true,
      bool host = false,
      _FakeHostOps? hostOps,
      HttpClientAdapter? peerApi,
    }) async {
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          chatRepositoryProvider.overrideWithValue(repo),
          if (peerApi != null) dioProvider.overrideWithValue(Dio()..httpClientAdapter = peerApi),
          chatEventsProvider.overrideWithValue(const NoChatEvents()),
          hostOpsRepositoryProvider.overrideWithValue(hostOps ?? _FakeHostOps(chat: true)),
          shellRepositoryProvider.overrideWithValue(_ShellRepo()),
          onlineProvider.overrideWith((ref) => Stream.value(online)),
          clockProvider.overrideWithValue(() => DateTime(2026, 10, 28, 9, 41)),
        ],
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      c
          .read(sessionProvider.notifier)
          .set(
            SessionInfo(
              status: AccountStatus.active,
              role: host ? UserRole.host : UserRole.user,
              onboardingStep: OnboardingStep.done,
              legalAcceptanceRequired: false,
              strikePending: false,
            ),
          );
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '27' => ChatListScreen(params: state.uri.queryParameters),
              final id => Text('screen $id ${state.uri.queryParameters}'),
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

    testWidgets('a row opens 28; delete asks first and removes the row', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()
        ..pages[null] = ChatPage(
          items: [
            _chat('a', name: 'Priya'),
            _chat('b', name: 'Ananya'),
          ],
          nextCursor: null,
        );
      await pumpScreen(t, repo);
      expect(find.text('Priya'), findsOneWidget);

      final row = find.ancestor(of: find.text('Ananya'), matching: find.byType(GestureDetector)).first;
      await t.drag(row, const Offset(-200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text(en.chatListDelete));
      await t.pumpAndSettle();
      expect(find.text(en.chatListDeleteTitle), findsOneWidget);
      await t.tap(find.text(en.chatListDelete).last);
      await t.pumpAndSettle();
      expect(repo.deleted, isEmpty);
      expect(find.text(en.chatListUndo), findsOneWidget);
      await t.pump(ChatDeletion.undoWindow);
      await t.pumpAndSettle();
      expect(repo.deleted, ['b']);
      expect(find.text('Ananya'), findsNothing);

      await t.tap(find.text('Priya'));
      await t.pumpAndSettle();
      expect(find.text('screen 28 {chat: a}'), findsOneWidget);
    });

    testWidgets('Undo returns a deleted row to its position without sending a delete request', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()
        ..pages[null] = ChatPage(
          items: [
            _chat('a', name: 'Priya'),
            _chat('b', name: 'Ananya'),
          ],
          nextCursor: null,
        );
      await pumpScreen(t, repo);
      final slot = t.getTopLeft(find.text('Ananya'));
      final row = find.ancestor(of: find.text('Ananya'), matching: find.byType(GestureDetector)).first;
      await t.drag(row, const Offset(-200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text(en.chatListDelete));
      await t.pumpAndSettle();
      await t.tap(find.text(en.chatListDelete).last);
      await t.pumpAndSettle();
      expect(find.text('Ananya'), findsNothing);
      expect(repo.deleted, isEmpty);
      await t.tap(find.text(en.chatListUndo));
      await t.pumpAndSettle();
      expect(find.text('Ananya'), findsOneWidget);
      expect(t.getTopLeft(find.text('Ananya')), slot);
      await t.pump(const Duration(seconds: 6));
      expect(repo.deleted, isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('back from 28 the list is read again', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a', name: 'Priya')], nextCursor: null);
      await pumpScreen(t, repo);
      final before = repo.queries.length;
      await t.tap(find.text('Priya'));
      await t.pumpAndSettle();
      expect(find.text('screen 28 {chat: a}'), findsOneWidget);
      final router = GoRouter.of(t.element(find.text('screen 28 {chat: a}')));
      router.pop();
      await t.pumpAndSettle();
      expect(repo.queries.length, before + 1);
    });

    testWidgets('Requests stays visible and opens an empty state beside an existing user chat', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a', name: 'Shreya M')], nextCursor: null);
      await pumpScreen(t, repo);
      expect(find.text(en.chatListTabRequests), findsOneWidget);
      expect(find.text('Shreya M'), findsOneWidget);
      await t.tap(find.text(en.chatListTabRequests));
      await t.pumpAndSettle();
      expect(find.text(en.chatListRequestsEmptyTitle), findsOneWidget);
      expect(find.text(en.chatListRequestsEmptyBody), findsNothing);
      expect(repo.requestCalls, 0);
      await t.tap(find.text(en.chatListTabChats));
      await t.pumpAndSettle();
      expect(find.text('Shreya M'), findsOneWidget);
      expect(repo.deleted, isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('a user Requests deep link opens empty without fetching host data', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo();
      await pumpScreen(t, repo, location: '/screen/27?tab=requests');
      expect(find.text(en.chatListTabRequests), findsOneWidget);
      expect(find.text(en.chatListRequestsEmptyTitle), findsOneWidget);
      expect(repo.requestCalls, 0);
      expect(t.takeException(), isNull);
    });

    testWidgets('an empty list offers Explore hosts, which opens 13', (t) async {
      await loadAppFonts();
      await pumpScreen(t, _FakeRepo());
      expect(find.text(en.chatListEmptyTitle), findsOneWidget);
      await t.tap(find.text(en.chatListExplore));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 13'), findsOneWidget);
    });

    testWidgets('host requests remain visible with no chat-off banner, switch or toggle copy', (t) async {
      await loadAppFonts();
      final hostOps = _FakeHostOps(chat: false);
      await pumpScreen(t, _FakeRepo(), host: true, hostOps: hostOps, location: '/screen/27?tab=requests');
      expect(find.text('Rohan_K'), findsWidgets);
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text(en.chatListChatOff), findsNothing);
      expect(find.text(en.chatListTurnOn), findsNothing);
      expect(find.text(en.chatAcceptRequests), findsNothing);
      expect(find.text(en.chatAcceptRequestsBody), findsNothing);
      expect(hostOps.availabilityReads, 0);
      expect(hostOps.leases, isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('offline shows the banner over the saved copy', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()
        ..chatsFailure = const NetworkFailure()
        ..cached = ChatPage(items: [_chat('a', name: 'Priya')], nextCursor: null);
      await pumpScreen(t, repo, online: false);
      expect(find.text(en.chatListOffline), findsOneWidget);
      expect(find.text('Priya'), findsOneWidget);
    });

    testWidgets('peer= opens the conversation with that person on top, by its thread id', (t) async {
      await loadAppFonts();
      final withPeer = ChatSummary.fromJson(
        Json.of({
          ..._chatJson,
          'id': 'chat_9',
          'peer': {..._chatJson['peer']! as Map, 'id': 'user_7', 'name': 'Rohan_K'},
        }),
      );
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a')], nextCursor: 'page-2');
      expect(withPeer.id, 'chat_9');
      await pumpScreen(t, repo, location: '/screen/27?peer=user_7', peerApi: _Server(200, {'chat_id': 'chat_9'}));
      expect(find.text('screen 28 {chat: chat_9}'), findsOneWidget);
    });

    testWidgets('peer= without a conversation stays on 27 and says so', (t) async {
      await loadAppFonts();
      final repo = _FakeRepo()..pages[null] = ChatPage(items: [_chat('a')], nextCursor: null);
      await pumpScreen(
        t,
        repo,
        location: '/screen/27?peer=user_7',
        peerApi: _Server(404, {
          'error': {'code': 'CHAT_NOT_FOUND'},
        }),
      );
      expect(find.textContaining('screen 28'), findsNothing);
      expect(find.text(en.chatListNoConversation), findsOneWidget);
    });
  });
}
