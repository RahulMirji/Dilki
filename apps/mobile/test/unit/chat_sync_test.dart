import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/chat/data/chat_sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const account = '00000000-0000-4000-8000-000000000001';

class Memory implements ChatLocalStorage {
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

class Repository extends Fake implements ConversationRepository {
  int? failure;
  int calls = 0;
  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) async {
    calls++;
    if (failure != null) throw ApiFailure(code: 'test', status: failure);
    return SentMessage(
      message: ChatMessage(
        id: 'message',
        clientMsgId: clientMsgId,
        fromMe: true,
        text: text,
        createdAt: DateTime.utc(2026),
        status: MessageStatus.sent,
      ),
      meta: const ChatMeta(
        id: 'chat',
        peer: ChatPeer(id: 'peer', name: 'Peer', online: false),
        viewerIsHost: false,
        state: ChatThreadState.open,
        muted: false,
        freeTest: true,
      ),
    );
  }
}

void main() {
  for (final status in [401, 403]) {
    testWidgets('sync $status keeps recovery without blocking unrelated sends', (tester) async {
      final repo = Repository()..failure = status;
      final store = ChatLocalStore(storage: Memory());
      await store.upsertPending(
        account,
        ChatQueuedMessage(chatId: 'chat', clientMsgId: 'attempt', text: 'Hello', createdAt: DateTime.utc(2026)),
      );
      final events = ChatEventBus();
      final container = ProviderContainer(
        overrides: [
          chatAccountProvider.overrideWithValue(account),
          chatLocalStoreProvider.overrideWithValue(store),
          conversationRepositoryProvider.overrideWithValue(repo),
          chatEventsProvider.overrideWithValue(events),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );
      addTearDown(events.close);
      container.read(chatSyncProvider);
      await tester.pump();
      await tester.pump();
      expect(repo.calls, 1);
      final pending = await store.pending(account);
      expect(pending.single.stopped, status == 403);
      if (status == 401) {
        repo.failure = null;
        events.add(const ChatResync());
        await tester.pump();
        await tester.pump();
        expect(repo.calls, 2);
        expect(await store.pending(account), isEmpty);
      } else {
        events.add(const ChatResync());
        await tester.pump();
        await tester.pump();
        expect(repo.calls, 1);
        for (var i = 0; i < ChatLocalStore.maxPending; i++) {
          await store.upsertPending(
            account,
            ChatQueuedMessage(chatId: 'other', clientMsgId: 'next-$i', text: 'Next', createdAt: DateTime.utc(2026)),
          );
        }
        expect((await store.pending(account, includeStopped: false)).length, 100);
        expect((await store.pending(account)).first.text, 'Hello');
      }
      container.dispose();
      await tester.pump();
    });
  }
}
