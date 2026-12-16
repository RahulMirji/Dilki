import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The conversations, message requests and system notices of 27 Chat List
/// (architecture.md section 7.3; draft contract in tool/mock_api/modules/chats.md).
/// Every method throws only [AppFailure]s.
abstract interface class ChatRepository {
  /// `GET /chats`: newest first. [query] filters by name or message text on the server.
  Future<ChatPage<ChatSummary>> chats({String? query, String? cursor});

  /// The last unfiltered first page the API returned on this account, or null (27 Offline).
  Future<ChatPage<ChatSummary>?> cachedChats();

  /// `PATCH /chats/{id}` `{"mute": "always" | "off"}` (the 28 contract): notifications only, the conversation stays.
  Future<void> setMuted(String chatId, {required bool muted});

  /// `DELETE /chats/{id}`: removes the conversation from this account's list.
  Future<void> delete(String chatId);

  /// `GET /host/chat-requests` (host side).
  Future<ChatRequests> requests();

  /// `POST /host/chat-requests/{id}/accept`: answers with the conversation it opened.
  Future<String> accept(String requestId);

  /// `POST /host/chat-requests/{id}/decline`: silent for the sender.
  Future<void> decline(String requestId);

  /// `GET /notices`: account, wallet and safety notices, newest first.
  Future<ChatPage<SystemNotice>> notices({String? cursor});
}

/// New-request consent is independent of the host's live calling availability.
abstract interface class ChatPreferenceRepository {
  Future<bool> acceptsNewRequests();
  Future<bool> setAcceptNewRequests(bool accept);
}

/// Additive capability keeps older backends and isolated inbox fakes compatible.
abstract interface class PagedChatRequestsRepository {
  Future<ChatRequests> requestPage({String? cursor});
}

/// Saves the body of the last unfiltered first page of `GET /chats` per account.
class ChatListCache {
  ChatListCache(this._prefs);

  final Future<SharedPreferences> Function() _prefs;

  static String _key(String scope) => 'dilki.chats.$scope';

  Future<Object?> read(String scope) async {
    final saved = (await _prefs()).getString(_key(scope));
    if (saved == null) return null;
    try {
      return jsonDecode(saved);
    } on FormatException {
      return null; // A copy this build cannot read counts as no copy.
    }
  }

  Future<void> write(String scope, Object? body) async {
    await (await _prefs()).setString(_key(scope), jsonEncode(body));
  }
}

/// Production inbox previews use Keychain/Keystore. Plain legacy copies are discarded.
class EncryptedChatListCache extends ChatListCache {
  EncryptedChatListCache(this.secure) : super(SharedPreferences.getInstance);
  final SecureStore secure;
  int get revision => secure.tokenRevision;
  @override
  Future<Object?> read(String scope) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((key) => key.startsWith('dilki.chats.'))) {
      await prefs.remove(key);
    }
    final value = await secure.readChatCopy(scope);
    return value == null ? null : jsonDecode(value);
  }

  Future<void> writeGuarded(String scope, Object? body, int revision) =>
      secure.writeChatCopy(scope, jsonEncode(body), expectedRevision: revision);
  @override
  Future<void> write(String scope, Object? body) => writeGuarded(scope, body, revision);
}

class ChatRemote implements ChatRepository, ChatPreferenceRepository, PagedChatRequestsRepository {
  ChatRemote(this._dio, this._cache, this._scope, {this.accountId});

  final Dio _dio;
  final String? accountId;
  Options get _options => Options(extra: {if (accountId != null) 'expectedAccountId': accountId});
  final ChatListCache _cache;

  /// The signed-in account (public ID); null while unknown: nothing is cached then.
  final String? Function() _scope;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  static String _id(String id) => Uri.encodeComponent(id);

  @override
  Future<ChatPage<ChatSummary>> chats({String? query, String? cursor}) => _call(() async {
    final q = query?.trim();
    final scope = _scope();
    final cache = _cache;
    final revision = cache is EncryptedChatListCache ? cache.revision : 0;
    final res = await _dio.get<Object?>(
      '/chats',
      queryParameters: {if (q != null && q.isNotEmpty) 'q': q, 'cursor': ?cursor},
      options: _options,
    );
    final page = chatPageFromJson(res.data);
    if ((q == null || q.isEmpty) && cursor == null && scope != null && _scope() == scope) {
      try {
        if (cache is EncryptedChatListCache) {
          await cache.writeGuarded(scope, res.data, revision);
        } else {
          await cache.write(scope, res.data);
        }
      } on Object {
        // A copy that cannot be saved only costs the offline view.
      }
    }
    return page;
  });

  @override
  Future<ChatPage<ChatSummary>?> cachedChats() async {
    final scope = _scope();
    if (scope == null) return null;
    try {
      final body = await _cache.read(scope);
      if (_scope() != scope) return null;
      return body == null ? null : chatPageFromJson(body);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> setMuted(String chatId, {required bool muted}) => _call(
    () => _dio.patch<Object?>('/chats/${_id(chatId)}', data: {'mute': muted ? 'always' : 'off'}, options: _options),
  );

  @override
  Future<void> delete(String chatId) => _call(() => _dio.delete<Object?>('/chats/${_id(chatId)}', options: _options));

  @override
  Future<ChatRequests> requests() => requestPage();

  @override
  Future<ChatRequests> requestPage({String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>('/host/chat-requests', options: _options, queryParameters: {'cursor': ?cursor});
    return ChatRequests.fromJson(res.data);
  });

  @override
  Future<String> accept(String requestId) => _call(() async {
    final res = await _dio.post<Object?>('/host/chat-requests/${_id(requestId)}/accept', options: _options);
    final body = res.data;
    if (body is Map && body['chat_id'] is String) return body['chat_id'] as String;
    throw const ContractFailure('"chat_id" must be a string');
  });

  @override
  Future<void> decline(String requestId) =>
      _call(() => _dio.post<Object?>('/host/chat-requests/${_id(requestId)}/decline', options: _options));

  bool _acceptsNewRequests(Object? body) {
    if (body is Map && body['accept_new_requests'] is bool) return body['accept_new_requests'] as bool;
    throw const ContractFailure('"accept_new_requests" must be a bool');
  }

  @override
  Future<bool> acceptsNewRequests() => _call(() async {
    final response = await _dio.get<Object?>('/host/chat-preferences', options: _options);
    return _acceptsNewRequests(response.data);
  });

  @override
  Future<bool> setAcceptNewRequests(bool accept) => _call(() async {
    final response = await _dio.patch<Object?>(
      '/host/chat-preferences',
      data: {'accept_new_requests': accept},
      options: _options,
    );
    return _acceptsNewRequests(response.data);
  });

  @override
  Future<ChatPage<SystemNotice>> notices({String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>('/notices', queryParameters: {'cursor': ?cursor}, options: _options);
    return noticePageFromJson(res.data);
  });
}

final chatListCacheProvider = Provider<ChatListCache>((ref) => EncryptedChatListCache(ref.watch(secureStoreProvider)));

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final account = ref.watch(chatAccountProvider);
  return ChatRemote(ref.watch(dioProvider), ref.watch(chatListCacheProvider), () => account, accountId: account);
});
