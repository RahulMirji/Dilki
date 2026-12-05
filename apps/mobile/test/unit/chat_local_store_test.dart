import 'dart:async';
import 'dart:convert';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _accountA = '00000000-0000-4000-8000-000000000001';
const _accountB = '00000000-0000-4000-8000-000000000002';
const _keyA = 'dilki.chat.local.$_accountA';

ChatQueuedMessage _message(String id, {String chat = 'chat-a', String text = 'Hello'}) =>
    ChatQueuedMessage(chatId: chat, clientMsgId: id, text: text, createdAt: DateTime.utc(2026, 12, 3, 10));

class _MemoryStorage implements ChatLocalStorage {
  final values = <String, String>{};
  Completer<void>? readStarted;
  Completer<void>? releaseRead;
  Completer<void>? writeStarted;
  Completer<void>? releaseWrite;
  bool failNextWrite = false;

  @override
  Future<String?> read(String key) async {
    final value = values[key];
    readStarted?.complete();
    readStarted = null;
    final release = releaseRead;
    releaseRead = null;
    if (release != null) await release.future;
    return value;
  }

  @override
  Future<void> write(String key, String value) async {
    writeStarted?.complete();
    writeStarted = null;
    final release = releaseWrite;
    releaseWrite = null;
    if (release != null) await release.future;
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('platform write failed');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('quoted sends keep the original pricing across process restart, stop and resume', () async {
    final storage = _MemoryStorage(), store = ChatLocalStore(storage: _MemoryStorage());
    final quoted = ChatQueuedMessage(
      chatId: 'chat-a',
      clientMsgId: 'priced-attempt',
      text: 'Accepted price',
      createdAt: DateTime.utc(2026, 12, 4),
      pricingVersion: _accountB,
    );
    final durable = ChatLocalStore(storage: storage);
    await durable.upsertPending(_accountA, quoted);
    await durable.stopPending(_accountA, 'chat-a', 'priced-attempt');
    final reopened = ChatLocalStore(storage: storage);
    await reopened.resumePending(_accountA, 'chat-a', 'priced-attempt');
    expect((await reopened.pending(_accountA)).single.pricingVersion, _accountB);
    final old = _message('legacy-free');
    await store.upsertPending(_accountA, old);
    expect((await store.pending(_accountA)).single.pricingVersion, isNull);
  });

  test('default secure storage survives a new store and isolates both accounts', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = ChatLocalStore();
    await store.saveDraft(_accountA, 'chat-a', 'Draft with spaces  ');
    await store.upsertPending(_accountA, _message('attempt-a'));
    await store.saveDraft(_accountB, 'chat-a', 'Other draft');
    await store.upsertPending(_accountB, _message('attempt-b'));

    final reopened = ChatLocalStore();
    expect(await reopened.readDraft(_accountA, 'chat-a'), 'Draft with spaces  ');
    expect(await reopened.readDraft(_accountB, 'chat-a'), 'Other draft');
    expect((await reopened.pending(_accountA)).single.clientMsgId, 'attempt-a');
    expect((await reopened.pending(_accountB)).single.clientMsgId, 'attempt-b');
  });

  test('draft removal preserves pending attempts and pending removal preserves drafts', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    await store.saveDraft(_accountA, 'chat-a', 'Keep this draft');
    await store.upsertPending(_accountA, _message('attempt-a'));
    await store.removePending(_accountA, 'chat-a', 'attempt-a');
    expect(await store.readDraft(_accountA, 'chat-a'), 'Keep this draft');
    await store.upsertPending(_accountA, _message('attempt-b'));
    await store.removeDraft(_accountA, 'chat-a');
    expect(await store.readDraft(_accountA, 'chat-a'), isNull);
    expect((await store.pending(_accountA)).single.clientMsgId, 'attempt-b');
  });

  test('concurrent independent writes preserve all drafts and attempts', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    await Future.wait([
      store.saveDraft(_accountA, 'chat-a', 'First draft'),
      store.saveDraft(_accountA, 'chat-b', 'Second draft'),
      store.upsertPending(_accountA, _message('attempt-a')),
      store.upsertPending(_accountA, _message('attempt-b', chat: 'chat-b')),
    ]);
    expect(await store.readDraft(_accountA, 'chat-a'), 'First draft');
    expect(await store.readDraft(_accountA, 'chat-b'), 'Second draft');
    expect((await store.pending(_accountA)).map((message) => message.clientMsgId), ['attempt-a', 'attempt-b']);
  });

  test('retry identity is immutable and scoped to its conversation', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    await store.upsertPending(_accountA, _message('same-id'));
    await store.upsertPending(_accountA, _message('same-id'));
    await store.upsertPending(_accountA, _message('same-id', chat: 'chat-b'));
    expect(await store.pending(_accountA), hasLength(2));
    await expectLater(
      store.upsertPending(_accountA, _message('same-id', text: 'Changed text')),
      throwsA(isA<StorageFailure>()),
    );
    await store.removePending(_accountA, 'chat-a', 'same-id');
    expect((await store.pending(_accountA)).single.chatId, 'chat-b');
  });

  test('restored attempts retain identity, text, timestamp and queue order', () async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    final first = _message('attempt-a', text: 'ನಮಸ್ಕಾರ 👋');
    await store.upsertPending(_accountA, first);
    await store.upsertPending(_accountA, _message('attempt-b', chat: 'chat-b'));
    final pending = await ChatLocalStore(storage: storage).pending(_accountA);
    expect(pending.map((message) => message.clientMsgId), ['attempt-a', 'attempt-b']);
    expect(pending.first.text, first.text);
    expect(pending.first.createdAt, first.createdAt);
    expect((await store.pending(_accountA, chatId: 'chat-b')).single.clientMsgId, 'attempt-b');
    expect(() => pending.clear(), throwsUnsupportedError);
  });

  test('draft bound evicts only least recently saved drafts', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    for (var i = 0; i < ChatLocalStore.maxDrafts; i++) {
      await store.saveDraft(_accountA, 'chat-$i', 'Draft $i');
    }
    await store.saveDraft(_accountA, 'chat-0', 'Recently edited');
    await store.saveDraft(_accountA, 'extra-chat', 'New draft');
    expect(await store.readDraft(_accountA, 'chat-0'), 'Recently edited');
    expect(await store.readDraft(_accountA, 'chat-1'), isNull);
    expect(await store.readDraft(_accountA, 'extra-chat'), 'New draft');
  });

  test('full outbox refuses new attempts without dropping retry identities', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    for (var i = 0; i < ChatLocalStore.maxPending; i++) {
      await store.upsertPending(_accountA, _message('attempt-$i'));
    }
    await expectLater(store.upsertPending(_accountA, _message('extra-attempt')), throwsA(isA<StorageFailure>()));
    await store.upsertPending(_accountA, _message('attempt-0'));
    expect(await store.pending(_accountA), hasLength(ChatLocalStore.maxPending));
    await store.removePending(_accountA, 'chat-a', 'attempt-0');
    await store.upsertPending(_accountA, _message('extra-attempt'));
    expect((await store.pending(_accountA)).last.clientMsgId, 'extra-attempt');
  });

  test('length limit counts Unicode codepoints instead of UTF-16 code units', () async {
    final store = ChatLocalStore(storage: _MemoryStorage());
    final text = '👋' * ChatLocalStore.maxTextLength;
    await store.saveDraft(_accountA, 'chat-a', text);
    await store.upsertPending(_accountA, _message('attempt-a', text: text));
    expect(await store.readDraft(_accountA, 'chat-a'), text);
    await expectLater(store.saveDraft(_accountA, 'chat-a', '${text}a'), throwsA(isA<StorageFailure>()));
    expect((await store.pending(_accountA)).single.text, text);
  });

  test('corrupt stored data never discards an unknown committed attempt', () async {
    final storage = _MemoryStorage()..values[_keyA] = '{broken-json';
    final store = ChatLocalStore(storage: storage);
    await expectLater(store.pending(_accountA), throwsA(isA<StorageFailure>()));
    await expectLater(store.saveDraft(_accountA, 'chat-a', 'New draft'), throwsA(isA<StorageFailure>()));
    expect(storage.values[_keyA], '{broken-json');
  });

  test('cross-account envelopes and malformed entries cannot be restored', () async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    await store.upsertPending(_accountA, _message('attempt-a'));
    final data = jsonDecode(storage.values[_keyA]!) as Map<String, dynamic>;
    data['account_id'] = _accountB;
    storage.values[_keyA] = jsonEncode(data);
    await expectLater(store.pending(_accountA), throwsA(isA<StorageFailure>()));
    data['account_id'] = _accountA;
    final pending = data['pending'] as List<dynamic>;
    (pending.first as Map<String, dynamic>)['created_at'] = 'not-a-date';
    storage.values[_keyA] = jsonEncode(data);
    await expectLater(store.pending(_accountA), throwsA(isA<StorageFailure>()));
  });

  test('storage errors do not poison the serialized operation queue', () async {
    final storage = _MemoryStorage()..failNextWrite = true;
    final store = ChatLocalStore(storage: storage);
    await expectLater(store.saveDraft(_accountA, 'chat-a', 'First draft'), throwsA(isA<StorageFailure>()));
    await store.saveDraft(_accountA, 'chat-b', 'Second draft');
    expect(await store.readDraft(_accountA, 'chat-b'), 'Second draft');
  });

  test('clear fences in-flight and queued writes then removes only its account', () async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    await store.saveDraft(_accountB, 'chat-b', 'Other account');
    final writeStarted = Completer<void>();
    final releaseWrite = Completer<void>();
    storage.writeStarted = writeStarted;
    storage.releaseWrite = releaseWrite;
    final firstWrite = store.upsertPending(_accountA, _message('attempt-a'));
    final firstFailure = expectLater(firstWrite, throwsA(isA<StorageFailure>()));
    await writeStarted.future;
    final waitingWrite = store.saveDraft(_accountA, 'chat-a', 'Must not return');
    final waitingFailure = expectLater(waitingWrite, throwsA(isA<StorageFailure>()));
    final cleared = store.clearAccount(_accountA);
    releaseWrite.complete();
    await Future.wait([firstFailure, waitingFailure, cleared]);
    expect(storage.values[_keyA], isNull);
    expect(await store.readDraft(_accountB, 'chat-b'), 'Other account');
    expect(await ChatLocalStore(storage: storage).pending(_accountA), isEmpty);
    await expectLater(store.saveDraft(_accountA, 'chat-a', 'Old session'), throwsA(isA<StorageFailure>()));
  });

  test('account invalidation fences a read already waiting on the platform', () async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    await store.saveDraft(_accountA, 'chat-a', 'Private draft');
    final readStarted = Completer<void>();
    final releaseRead = Completer<void>();
    storage.readStarted = readStarted;
    storage.releaseRead = releaseRead;
    final reading = store.readDraft(_accountA, 'chat-a');
    final failure = expectLater(reading, throwsA(isA<StorageFailure>()));
    await readStarted.future;
    store.invalidateAccount(_accountA);
    releaseRead.complete();
    await failure;
    await expectLater(store.pending(_accountA), throwsA(isA<StorageFailure>()));
  });

  test('invalid account, empty identities and blank pending messages never persist', () async {
    final storage = _MemoryStorage();
    final store = ChatLocalStore(storage: storage);
    expect(() => store.saveDraft('not-an-account-uuid', 'chat-a', 'Text'), throwsA(isA<StorageFailure>()));
    await expectLater(store.saveDraft(_accountA, '', 'Text'), throwsA(isA<StorageFailure>()));
    await expectLater(
      store.upsertPending(_accountA, _message('attempt-a', text: '   ')),
      throwsA(isA<StorageFailure>()),
    );
    expect(storage.values, isEmpty);
  });
}
