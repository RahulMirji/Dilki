import 'dart:convert';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A send attempt keeps its original identity until the server acknowledges it.
class ChatQueuedMessage {
  const ChatQueuedMessage({
    required this.chatId,
    required this.clientMsgId,
    required this.text,
    required this.createdAt,
    this.stopped = false,
    this.pricingVersion,
  });

  final String chatId;
  final String clientMsgId;
  final String text;
  final DateTime createdAt;
  final bool stopped;
  final String? pricingVersion;

  Map<String, Object> toJson() => {
    'chat_id': chatId,
    'client_msg_id': clientMsgId,
    'text': text,
    'created_at': createdAt.toUtc().toIso8601String(),
    if (stopped) 'stopped': true,
    'pricing_version': ?pricingVersion,
  };
}

/// Injectable persistence; the default implementation uses Keychain/Keystore.
abstract interface class ChatLocalStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class _SecureChatLocalStorage implements ChatLocalStorage {
  final _storage = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Encrypted drafts and outbox entries, isolated by the account's UUID.
///
/// Keep one instance for a session. Clearing or invalidating an account fences
/// every operation already waiting for storage; a later session needs a new
/// instance. The caller must clear the old instance before reusing that account.
class ChatLocalStore {
  ChatLocalStore({ChatLocalStorage? storage}) : _storage = storage ?? _SecureChatLocalStorage();

  static const maxDrafts = 20;
  static const maxPending = 100;
  static const maxTextLength = 2000;
  static const _maxEncodedLength = 2 * 1024 * 1024;
  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  final ChatLocalStorage _storage;
  final _invalid = <String>{};
  Future<void> _operations = Future.value();

  String _account(String value) {
    if (!_uuid.hasMatch(value)) throw const StorageFailure('invalid chat account');
    return value.toLowerCase();
  }

  String _key(String account) => 'dilki.chat.local.$account';

  void _checkId(String value) {
    if (value.isEmpty || value.length > 128) throw const StorageFailure('invalid chat identity');
  }

  void _checkText(String value) {
    if (value.runes.length > maxTextLength) throw const StorageFailure('chat text is too long');
  }

  void _checkActive(String account) {
    if (_invalid.contains(account)) throw const StorageFailure('chat session changed');
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _operations.then((_) => operation());
    _operations = result.then<void>((_) {}, onError: (Object error, StackTrace stack) {});
    return result;
  }

  Future<_ChatLocalData> _read(String account) async {
    final raw = await _storage.read(_key(account));
    _checkActive(account);
    if (raw == null) return _ChatLocalData();
    try {
      if (raw.length > _maxEncodedLength) throw const FormatException();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['version'] != 1 || json['account_id'] != account) throw const FormatException();
      final drafts = json['drafts'] as List<dynamic>;
      final pending = json['pending'] as List<dynamic>;
      if (drafts.length > maxDrafts || pending.length > maxPending * 2) throw const FormatException();
      final data = _ChatLocalData();
      for (final value in drafts) {
        final item = value as Map<String, dynamic>;
        final chatId = item['chat_id'] as String;
        final text = item['text'] as String;
        _checkId(chatId);
        _checkText(text);
        if (data.drafts.containsKey(chatId)) throw const FormatException();
        data.drafts[chatId] = text;
      }
      for (final value in pending) {
        final item = value as Map<String, dynamic>;
        final message = ChatQueuedMessage(
          chatId: item['chat_id'] as String,
          clientMsgId: item['client_msg_id'] as String,
          text: item['text'] as String,
          createdAt: DateTime.parse(item['created_at'] as String),
          stopped: item['stopped'] == true,
          pricingVersion: item['pricing_version'] as String?,
        );
        _validateMessage(message);
        if (data.pending.any((entry) => _sameAttempt(entry, message.chatId, message.clientMsgId))) {
          throw const FormatException();
        }
        data.pending.add(message);
      }
      if (data.pending.where((message) => !message.stopped).length > maxPending ||
          data.pending.where((message) => message.stopped).length > maxPending) {
        throw const FormatException();
      }
      return data;
    } on Object {
      // A corrupt outbox might contain a committed send. Never replace its retry IDs.
      throw const StorageFailure('unreadable chat data');
    }
  }

  Future<void> _write(String account, _ChatLocalData data) async {
    _checkActive(account);
    if (data.drafts.isEmpty && data.pending.isEmpty) {
      await _storage.delete(_key(account));
    } else {
      await _storage.write(
        _key(account),
        jsonEncode({
          'version': 1,
          'account_id': account,
          'drafts': [
            for (final entry in data.drafts.entries) {'chat_id': entry.key, 'text': entry.value},
          ],
          'pending': [for (final message in data.pending) message.toJson()],
        }),
      );
    }
    _checkActive(account);
  }

  Future<T> _run<T>(String account, Future<T> Function(String owner) operation) {
    final owner = _account(account);
    return _serialize(() async {
      _checkActive(owner);
      try {
        return await operation(owner);
      } on StorageFailure {
        rethrow;
      } on Object catch (error) {
        throw StorageFailure('chat storage: ${error.runtimeType}');
      }
    });
  }

  Future<String?> readDraft(String accountId, String chatId) => _run(accountId, (account) async {
    _checkId(chatId);
    return (await _read(account)).drafts[chatId];
  });

  /// The least recently saved draft is discarded when the draft limit is reached.
  Future<void> saveDraft(String accountId, String chatId, String text) => _run(accountId, (account) async {
    _checkId(chatId);
    _checkText(text);
    final data = await _read(account);
    data.drafts.remove(chatId);
    if (text.isNotEmpty) data.drafts[chatId] = text;
    while (data.drafts.length > maxDrafts) {
      data.drafts.remove(data.drafts.keys.first);
    }
    await _write(account, data);
  });

  Future<void> removeDraft(String accountId, String chatId) => saveDraft(accountId, chatId, '');

  /// Attempts remain in original enqueue order; filtering never changes that order.
  Future<List<ChatQueuedMessage>> pending(String accountId, {String? chatId, bool includeStopped = true}) =>
      _run(accountId, (account) async {
        if (chatId != null) _checkId(chatId);
        final data = await _read(account);
        return List.unmodifiable(
          data.pending.where(
            (message) => (chatId == null || message.chatId == chatId) && (includeStopped || !message.stopped),
          ),
        );
      });

  void _validateMessage(ChatQueuedMessage message) {
    _checkId(message.chatId);
    _checkId(message.clientMsgId);
    _checkText(message.text);
    if (message.text.trim().isEmpty) throw const StorageFailure('empty queued chat message');
  }

  bool _sameAttempt(ChatQueuedMessage message, String chatId, String clientMsgId) =>
      message.chatId == chatId && message.clientMsgId == clientMsgId;

  /// A full outbox refuses new attempts instead of dropping unacknowledged sends.
  Future<void> upsertPending(String accountId, ChatQueuedMessage message, {String? clearDraftText}) =>
      _run(accountId, (account) async {
        _validateMessage(message);
        final data = await _read(account);
        if (clearDraftText != null && data.drafts[message.chatId] == clearDraftText) {
          data.drafts.remove(message.chatId);
        }
        final index = data.pending.indexWhere((entry) => _sameAttempt(entry, message.chatId, message.clientMsgId));
        if (index < 0) {
          if (data.pending.where((entry) => !entry.stopped).length >= maxPending) {
            throw const StorageFailure('chat outbox is full');
          }
          data.pending.add(message);
        } else {
          final previous = data.pending[index];
          if (previous.text != message.text ||
              previous.createdAt != message.createdAt ||
              previous.pricingVersion != message.pricingVersion) {
            throw const StorageFailure('chat retry identity changed');
          }
        }
        await _write(account, data);
      });

  Future<void> removePending(String accountId, String chatId, String clientMsgId) => _run(accountId, (account) async {
    _checkId(chatId);
    _checkId(clientMsgId);
    final data = await _read(account);
    data.pending.removeWhere((entry) => _sameAttempt(entry, chatId, clientMsgId));
    await _write(account, data);
  });

  Future<void> resumePending(String accountId, String chatId, String clientMsgId) => _run(accountId, (account) async {
    final data = await _read(account);
    final index = data.pending.indexWhere((entry) => _sameAttempt(entry, chatId, clientMsgId));
    if (index < 0 || !data.pending[index].stopped) return;
    if (data.pending.where((entry) => !entry.stopped).length >= maxPending) {
      throw const StorageFailure('chat outbox is full');
    }
    final message = data.pending[index];
    data.pending[index] = ChatQueuedMessage(
      chatId: message.chatId,
      clientMsgId: message.clientMsgId,
      text: message.text,
      createdAt: message.createdAt,
      pricingVersion: message.pricingVersion,
    );
    await _write(account, data);
  });

  /// Preserve server-rejected text for manual retry without occupying the active outbox.
  Future<void> stopPending(String accountId, String chatId, String clientMsgId) => _run(accountId, (account) async {
    final data = await _read(account);
    final index = data.pending.indexWhere((entry) => _sameAttempt(entry, chatId, clientMsgId));
    if (index < 0) return;
    final message = data.pending[index];
    data.pending[index] = ChatQueuedMessage(
      chatId: message.chatId,
      clientMsgId: message.clientMsgId,
      text: message.text,
      createdAt: message.createdAt,
      pricingVersion: message.pricingVersion,
      stopped: true,
    );
    while (data.pending.where((entry) => entry.stopped).length > maxPending) {
      data.pending.removeAt(data.pending.indexWhere((entry) => entry.stopped));
    }
    await _write(account, data);
  });

  /// Synchronously stops old session work, including reads waiting on the platform.
  void invalidateAccount(String accountId) => _invalid.add(_account(accountId));

  /// Delete after every queued operation, so a pending write cannot restore cleared data.
  Future<void> clearAccount(String accountId) {
    final account = _account(accountId);
    _invalid.add(account);
    return _serialize(() async {
      try {
        await _storage.delete(_key(account));
      } on Object catch (error) {
        throw StorageFailure('clear chat storage: ${error.runtimeType}');
      }
    });
  }
}

class _ChatLocalData {
  final drafts = <String, String>{};
  final pending = <ChatQueuedMessage>[];
}
