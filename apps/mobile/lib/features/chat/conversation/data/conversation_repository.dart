import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/conversation/data/chat_socket.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

export 'package:dilki_mobile/features/chat/conversation/data/conversation_models.dart';

/// 28 Chat Conversation (draft contract in `tool/mock_api/modules/chat_messages.md`,
/// `architecture.md` §9.10). Every method throws an [AppFailure]; a send can fail with
/// [ApiFailure.code] `CHAT_INSUFFICIENT_BALANCE`, `CHAT_HOST_NOT_ACCEPTING` or `CHAT_BLOCKED`.
abstract class ConversationRepository {
  /// `GET /chats/{id}/messages`: the thread and its newest page; [cursor] pages back in time.
  Future<MessagePage> messages(String chatId, {String? cursor});

  /// `POST /chats/{id}/messages`. Resending with the same [clientMsgId] never makes a second
  /// message (the server dedupes on it).
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text});

  /// `PATCH /chats/{id}` `{"mute": ...}`: mutes notifications only.
  Future<ChatMeta> mute(String chatId, MuteDuration duration);

  /// `PATCH /chats/{id}` `{"clear": true}`: hides the messages for this viewer only.
  Future<void> clear(String chatId);

  /// `POST /blocks` `{"user_id": ...}`.
  Future<void> block(String userId);

  /// `DELETE /blocks/{user_id}`, the same call as 41 Blocked Users.
  Future<void> unblock(String userId);

  /// A new `client_msg_id`.
  String newClientMsgId();
}

/// Explicitly accepted prices travel with each durable send attempt.
abstract interface class PricedConversationRepository {
  Future<SentMessage> sendQuoted(
    String chatId, {
    required String clientMsgId,
    required String text,
    required String? pricingVersion,
  });
}

/// Realtime events of the chats; the WebSocket implementation lands with the gateway.
abstract interface class ChatEvents {
  Stream<ChatEvent> get events;
}

abstract interface class ChatTypingEvents {
  void typing(String chatId, {required bool typing});
}

/// Writes and acknowledgments used by the real durable chat service.
abstract interface class ChatLifecycleRepository {
  Future<String> openHost(String hostId);
  Future<void> acknowledge(String chatId, String messageId, {required bool read});
}

class NoChatEvents implements ChatEvents {
  const NoChatEvents();

  @override
  Stream<ChatEvent> get events => const Stream.empty();
}

/// An in-memory [ChatEvents] for tests and the dev harness.
class ChatEventBus implements ChatEvents {
  final _controller = StreamController<ChatEvent>.broadcast();

  @override
  Stream<ChatEvent> get events => _controller.stream;

  void add(ChatEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> close() => _controller.close();
}

class ConversationRemote implements ConversationRepository, ChatLifecycleRepository, PricedConversationRepository {
  ConversationRemote(this._dio, {String Function()? clientMsgId, this.accountId})
    : _id = clientMsgId ?? (() => const Uuid().v4());

  final Dio _dio;
  final String? accountId;
  Options get _options => Options(extra: {if (accountId != null) 'expectedAccountId': accountId});
  final String Function() _id;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  static String _chat(String id) => '/chats/${Uri.encodeComponent(id)}';

  @override
  String newClientMsgId() => _id();

  @override
  Future<String> openHost(String hostId) => _call(() async {
    final response = await _dio.post<Object?>('/chats', data: {'host_id': hostId}, options: _options);
    return Json.of(response.data).str('chat_id');
  });

  @override
  Future<void> acknowledge(String chatId, String messageId, {required bool read}) => _call(
    () => _dio.post<Object?>(
      '${_chat(chatId)}/${read ? 'read' : 'delivered'}',
      data: {'up_to_message_id': messageId},
      options: _options,
    ),
  );

  @override
  Future<MessagePage> messages(String chatId, {String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>(
      '${_chat(chatId)}/messages',
      queryParameters: {'cursor': ?cursor},
      options: _options,
    );
    final j = Json.of(res.data);
    final raw = j.raw['items'];
    if (raw is! List) throw const ContractFailure('"items" must be a list');
    return MessagePage(
      meta: ChatMeta.fromJson(j.obj('chat')),
      items: [for (final (i, m) in raw.indexed) ChatMessage.fromJson(Json.of(m, '"items[$i]"'))],
      nextCursor: j.strOrNull('next_cursor'),
    );
  });

  @override
  Future<SentMessage> send(String chatId, {required String clientMsgId, required String text}) =>
      sendQuoted(chatId, clientMsgId: clientMsgId, text: text, pricingVersion: null);

  @override
  Future<SentMessage> sendQuoted(
    String chatId, {
    required String clientMsgId,
    required String text,
    required String? pricingVersion,
  }) => _call(() async {
    final res = await _dio.post<Object?>(
      '${_chat(chatId)}/messages',
      data: {'client_msg_id': clientMsgId, 'text': text, 'pricing_version': ?pricingVersion},
      options: _options,
    );
    final j = Json.of(res.data);
    return SentMessage(message: ChatMessage.fromJson(j.obj('message')), meta: ChatMeta.fromJson(j.obj('chat')));
  });

  @override
  Future<ChatMeta> mute(String chatId, MuteDuration duration) => _call(() async {
    final res = await _dio.patch<Object?>(_chat(chatId), data: {'mute': duration.wire}, options: _options);
    return ChatMeta.fromJson(Json.of(res.data).obj('chat'));
  });

  @override
  Future<void> clear(String chatId) =>
      _call(() => _dio.patch<Object?>(_chat(chatId), data: {'clear': true}, options: _options));

  @override
  Future<void> block(String userId) =>
      _call(() => _dio.post<Object?>('/blocks', data: {'user_id': userId}, options: _options));

  @override
  Future<void> unblock(String userId) =>
      _call(() => _dio.delete<Object?>('/blocks/${Uri.encodeComponent(userId)}', options: _options));
}

final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => ConversationRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider)),
);

/// The app WebSocket (`chat_socket.dart`). Tests override it with a [ChatEventBus].
final chatEventsProvider = Provider<ChatEvents>((ref) => ref.watch(socketChatEventsProvider));
