import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

// Chat list models (27 Chat List). Contract drafted in tool/mock_api/modules/chats.md.

DateTime _dateTime(Json j, String key) =>
    DateTime.tryParse(j.str(key)) ?? (throw ContractFailure('"$key" must be an ISO 8601 date-time'));

List<Json> _objects(Json j, String key) {
  final v = j.raw[key];
  if (v is! List) throw ContractFailure('"$key" must be a list');
  return [for (final e in v) Json.of(e, '"$key" item')];
}

int _nonNegative(Json j, String key) {
  final n = j.integer(key);
  if (n < 0) throw ContractFailure('"$key" must not be negative');
  return n;
}

/// The other side of a conversation: a host (user side) or a user (host side).
class ChatPeer {
  const ChatPeer({required this.id, required this.name, required this.photoUrl, required this.verified});

  factory ChatPeer.fromJson(Json j) {
    final name = j.str('name');
    if (name.trim().isEmpty) throw const ContractFailure('"name" must not be empty');
    return ChatPeer(id: j.str('id'), name: name, photoUrl: j.strOrNull('photo_url'), verified: j.boolean('verified'));
  }

  final String id;
  final String name;
  final String? photoUrl;

  /// A verified host: the badge after the name.
  final bool verified;
}

/// The newest message of a conversation, as the server already masked it.
class ChatPreview {
  const ChatPreview({required this.text, required this.at});

  factory ChatPreview.fromJson(Json j) => ChatPreview(text: j.str('text'), at: _dateTime(j, 'at').toLocal());

  final String text;

  /// In the device's time zone.
  final DateTime at;
}

/// One row of `GET /chats`.
class ChatSummary {
  const ChatSummary({
    required this.id,
    required this.peer,
    required this.lastMessage,
    required this.unreadCount,
    required this.typing,
    required this.muted,
  });

  factory ChatSummary.fromJson(Json j) {
    final last = j.objOrNull('last_message');
    return ChatSummary(
      id: j.str('id'),
      peer: ChatPeer.fromJson(j.obj('peer')),
      lastMessage: last == null ? null : ChatPreview.fromJson(last),
      unreadCount: _nonNegative(j, 'unread_count'),
      typing: j.boolean('typing'),
      muted: j.boolean('muted'),
    );
  }

  final String id;
  final ChatPeer peer;

  /// Null for a conversation without messages yet: the row has no preview and no time.
  final ChatPreview? lastMessage;
  final int unreadCount;

  /// The peer is typing right now (the preview reads "Typing…").
  final bool typing;

  /// Notifications are off for this conversation.
  final bool muted;

  ChatSummary withMuted(bool value) =>
      ChatSummary(id: id, peer: peer, lastMessage: lastMessage, unreadCount: unreadCount, typing: typing, muted: value);
}

/// A page of a cursor-paged list.
class ChatPage<T> {
  const ChatPage({required this.items, required this.nextCursor});

  final List<T> items;

  /// Null on the last page.
  final String? nextCursor;
}

ChatPage<ChatSummary> chatPageFromJson(Object? body) {
  final j = Json.of(body);
  return ChatPage(
    items: [for (final c in _objects(j, 'items')) ChatSummary.fromJson(c)],
    nextCursor: j.strOrNull('next_cursor'),
  );
}

/// One message request of `GET /host/chat-requests` (host side): someone the host has not
/// talked to yet.
class ChatRequest {
  const ChatRequest({
    required this.id,
    required this.user,
    required this.rechargedTier,
    required this.newUser,
    required this.preview,
    required this.createdAt,
  });

  factory ChatRequest.fromJson(Json j) {
    final tier = j.raw['recharged_tier'] == null ? null : j.integer('recharged_tier');
    if (tier != null && tier <= 0) throw const ContractFailure('"recharged_tier" must be positive');
    return ChatRequest(
      id: j.str('id'),
      user: ChatPeer.fromJson(j.obj('user')),
      rechargedTier: tier,
      newUser: j.boolean('new_user'),
      preview: j.str('preview'),
      createdAt: _dateTime(j, 'created_at').toLocal(),
    );
  }

  final String id;
  final ChatPeer user;

  /// The sender's recharge tier in diamonds ("Recharged 5,000+"); null when there is none.
  final int? rechargedTier;

  /// The sender joined recently ("New user"); shown only without a recharge tier.
  final bool newUser;

  /// The first message, masked by the server.
  final String preview;
  final DateTime createdAt;
}

class ChatRequests {
  const ChatRequests({required this.items, required this.expiryDays, this.nextCursor});

  factory ChatRequests.fromJson(Object? body) {
    final j = Json.of(body);
    final days = j.integer('expiry_days');
    if (days < 1) throw const ContractFailure('"expiry_days" must be positive');
    return ChatRequests(
      items: [for (final r in _objects(j, 'items')) ChatRequest.fromJson(r)],
      expiryDays: days,
      nextCursor: j.strOrNull('next_cursor'),
    );
  }

  final List<ChatRequest> items;

  /// Pending requests expire after this many days.
  final int expiryDays;
  final String? nextCursor;

  ChatRequests without(String id) => ChatRequests(
    items: [
      for (final r in items)
        if (r.id != id) r,
    ],
    expiryDays: expiryDays,
    nextCursor: nextCursor,
  );
}

/// What a system notice is about; picks its icon.
enum NoticeKind {
  recharge('RECHARGE'),
  verification('VERIFICATION'),
  safety('SAFETY'),
  announcement('ANNOUNCEMENT');

  const NoticeKind(this.wire);

  final String wire;

  static NoticeKind parse(String v) =>
      values.firstWhere((k) => k.wire == v, orElse: () => throw ContractFailure('unknown notice kind "$v"'));
}

/// One item of the System Notices tab (`GET /notices`).
class SystemNotice {
  const SystemNotice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  factory SystemNotice.fromJson(Json j) => SystemNotice(
    id: j.str('id'),
    kind: NoticeKind.parse(j.str('kind')),
    title: j.str('title'),
    body: j.str('body'),
    createdAt: _dateTime(j, 'created_at').toLocal(),
  );

  final String id;
  final NoticeKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
}

ChatPage<SystemNotice> noticePageFromJson(Object? body) {
  final j = Json.of(body);
  return ChatPage(
    items: [for (final n in _objects(j, 'items')) SystemNotice.fromJson(n)],
    nextCursor: j.strOrNull('next_cursor'),
  );
}
