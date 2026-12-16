import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// Where a message is. [sending] and [failed] exist only on this phone (not sent yet, or the
/// send failed); the server answers [sent], [delivered] or [read].
enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed;

  static MessageStatus parse(String v) => switch (v) {
    'SENT' => sent,
    'DELIVERED' => delivered,
    'READ' => read,
    _ => throw ContractFailure('"status" is unknown: $v'),
  };

  /// Whether a server status may replace this one: only forward (sent, delivered, read), so
  /// a `delivered` that arrives after `read` does not move the message back.
  bool isBehind(MessageStatus server) => switch (this) {
    sent || delivered || read => server.index > index,
    sending || failed => false,
  };
}

/// One message of the thread. [text] is shown exactly as the server sends it: contact details
/// are already redacted to `XXXXXXXX` and [masked] says so.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.clientMsgId,
    required this.fromMe,
    required this.text,
    required this.createdAt,
    required this.status,
    this.masked = false,
    this.sequence,
  });

  factory ChatMessage.fromJson(Json j) {
    final created = j.dateTimeOrNull('created_at');
    if (created == null) throw const ContractFailure('"created_at" is required');
    return ChatMessage(
      id: j.str('id'),
      clientMsgId: j.strOrNull('client_msg_id'),
      fromMe: j.boolean('from_me'),
      text: j.str('text'),
      createdAt: created,
      status: MessageStatus.parse(j.str('status')),
      masked: j.boolean('masked'),
      sequence: j.strOrNull('sequence') == null ? null : int.tryParse(j.str('sequence')),
    );
  }

  /// Null until the server has stored it.
  final String? id;

  /// The dedupe key of a message sent from this phone (`chat_messages` unique per thread).
  final String? clientMsgId;
  final bool fromMe;
  final String text;
  final DateTime createdAt;
  final MessageStatus status;
  final bool masked;
  final int? sequence;

  ChatMessage withStatus(MessageStatus s) => ChatMessage(
    id: id,
    clientMsgId: clientMsgId,
    fromMe: fromMe,
    text: text,
    createdAt: createdAt,
    status: s,
    masked: masked,
    sequence: sequence,
  );

  /// The same message: same server id, or the same `client_msg_id`.
  bool sameAs(ChatMessage other) {
    if (id != null && other.id != null) return id == other.id;
    return fromMe == other.fromMe && clientMsgId != null && clientMsgId == other.clientMsgId;
  }
}

/// What the viewer can do in the thread.
enum ChatThreadState {
  open,

  /// The user's first message is a request until the host accepts it (`chat_requests` PENDING).
  requestPending,

  /// The host has Chat Mode off.
  hostNotAccepting,

  /// The viewer blocked the other person.
  blocked;

  static ChatThreadState parse(String v) => switch (v) {
    'OPEN' => open,
    'REQUEST_PENDING' => requestPending,
    'HOST_NOT_ACCEPTING' => hostNotAccepting,
    'BLOCKED' => blocked,
    _ => throw ContractFailure('"state" is unknown: $v'),
  };
}

class ChatPeer {
  const ChatPeer({required this.id, required this.name, required this.online, this.photoUrl});

  factory ChatPeer.fromJson(Json j) =>
      ChatPeer(id: j.str('id'), name: j.str('name'), online: j.boolean('online'), photoUrl: j.strOrNull('photo_url'));

  final String id;
  final String name;
  final bool online;
  final String? photoUrl;
}

/// The free daily messages of a user with this host (`chat_daily_counters`) and the price of a
/// message once they are used up.
/// Block pricing uses the shared daily allowance and this conversation's reserved block.
class ChatQuota {
  const ChatQuota({
    required this.freeLimit,
    required this.freeUsed,
    required this.pricePerMessage,
    this.pricePaise,
    this.resetAt,
    this.messagesPerBlock = 1,
    this.pricePerBlockDiamonds = 0,
    this.blockSent = 0,
    this.blockDelivered = 0,
    this.nextSendRequiredSubunits,
    this.pendingBlocks = 0,
    this.pendingDelivered = 0,
    this.pendingMessages = 0,
  });

  factory ChatQuota.fromJson(Json j) {
    final limit = j.integer('free_limit');
    final used = j.integer('free_used');
    final price = j.integer('price_per_message');
    int optionalInteger(String key, int fallback) => j.raw[key] == null ? fallback : j.integer(key);
    final blockSize = optionalInteger('messages_per_block', 1);
    final blockPrice = optionalInteger('price_per_block_diamonds', 0);
    final sent = optionalInteger('block_sent', 0);
    final delivered = optionalInteger('block_delivered', 0);
    final nextRequired = j.raw['next_send_required_subunits'] == null ? null : j.integer('next_send_required_subunits');
    final pendingBlocks = optionalInteger('pending_blocks', 0);
    final pendingDelivered = optionalInteger('pending_delivered', 0);
    final pendingMessages = optionalInteger('pending_messages', 0);
    if (pendingBlocks < 0 ||
        pendingDelivered < 0 ||
        pendingMessages < pendingDelivered ||
        (pendingBlocks == 0) != (pendingMessages == 0)) {
      throw const ContractFailure('invalid pending paid blocks');
    }
    final pricePaise = j.raw['price_paise'] == null ? null : j.integer('price_paise');
    if (limit < 0 || used < 0 || price < 0 || (pricePaise != null && pricePaise < 0)) {
      throw const ContractFailure('"quota" values must not be negative');
    }
    if (blockSize < 1 ||
        blockPrice < 0 ||
        sent < 0 ||
        sent > blockSize ||
        delivered < 0 ||
        delivered > sent ||
        (nextRequired != null && nextRequired < 0) ||
        (blockSize > 1 && (blockPrice == 0 || nextRequired == null))) {
      throw const ContractFailure('"quota" block values are invalid');
    }
    return ChatQuota(
      freeLimit: limit,
      freeUsed: used,
      pricePerMessage: price,
      pricePaise: pricePaise,
      resetAt: j.dateTimeOrNull('reset_at'),
      messagesPerBlock: blockSize,
      pricePerBlockDiamonds: blockPrice,
      blockSent: sent,
      blockDelivered: delivered,
      nextSendRequiredSubunits: nextRequired,
      pendingBlocks: pendingBlocks,
      pendingDelivered: pendingDelivered,
      pendingMessages: pendingMessages,
    );
  }

  final int freeLimit;
  final int freeUsed;
  final int pricePerMessage;
  final int? pricePaise;
  final DateTime? resetAt;
  final int messagesPerBlock;
  final int pricePerBlockDiamonds;
  final int blockSent;
  final int blockDelivered;
  final int? nextSendRequiredSubunits;
  final int pendingBlocks, pendingDelivered, pendingMessages;

  int get freeLeft => freeUsed >= freeLimit ? 0 : freeLimit - freeUsed;
}

/// The thread around the messages: who, what the viewer may do, and (users only) the quota
/// and the diamond balance.
class ChatMeta {
  const ChatMeta({
    required this.id,
    required this.peer,
    required this.viewerIsHost,
    required this.state,
    required this.muted,
    this.quota,
    this.balance,
    this.freeTest = false,
    this.canUnblock = true,
    this.canSendIntro = false,
    this.pricingVersion,
  });

  factory ChatMeta.fromJson(Json j) {
    final host = switch (j.str('viewer_role')) {
      'HOST' => true,
      'USER' => false,
      final r => throw ContractFailure('"viewer_role" is unknown: $r'),
    };
    final state = ChatThreadState.parse(j.str('state'));
    return ChatMeta(
      id: j.str('id'),
      peer: ChatPeer.fromJson(j.obj('peer')),
      viewerIsHost: host,
      state: state,
      muted: j.boolean('muted'),
      freeTest: j.strOrNull('billing_mode') == 'FREE_TEST',
      canUnblock: j.raw['can_unblock'] == null ? true : j.boolean('can_unblock'),
      canSendIntro: j.raw['can_send_intro'] == true,
      pricingVersion: j.strOrNull('pricing_version'),
      // Users pay per message after the free ones; hosts never do.
      // New pricing instead reserves and settles delivered-message blocks.
      quota: host || j.strOrNull('billing_mode') == 'FREE_TEST' ? null : ChatQuota.fromJson(j.obj('quota')),
      balance: host || j.strOrNull('billing_mode') == 'FREE_TEST' ? null : j.integer('balance'),
    );
  }

  final String id;
  final ChatPeer peer;
  final bool viewerIsHost;
  final ChatThreadState state;
  final bool muted;
  final ChatQuota? quota;
  final int? balance;
  final bool freeTest;
  final bool canUnblock;
  final bool canSendIntro;
  final String? pricingVersion;

  ChatMeta copyWith({ChatThreadState? state, bool? muted}) => ChatMeta(
    id: id,
    peer: peer,
    viewerIsHost: viewerIsHost,
    state: state ?? this.state,
    muted: muted ?? this.muted,
    quota: quota,
    balance: balance,
    freeTest: freeTest,
    canUnblock: canUnblock,
    canSendIntro: canSendIntro,
    pricingVersion: pricingVersion,
  );

  /// The free messages are used up and the balance does not cover one more.
  bool get balanceTooLow {
    final q = quota;
    final b = balance;
    return q != null && b != null && q.freeLeft == 0 && b < (q.nextSendRequiredSubunits ?? q.pricePerMessage);
  }
}

/// A page of `GET /chats/{id}/messages`: oldest first, [nextCursor] pages back in time.
class MessagePage {
  const MessagePage({required this.meta, required this.items, required this.nextCursor});

  final ChatMeta meta;
  final List<ChatMessage> items;
  final String? nextCursor;
}

/// The answer to a send: the stored message and the thread after it (quota, balance, and the
/// request created by a first message).
class SentMessage {
  const SentMessage({required this.message, required this.meta});

  final ChatMessage message;
  final ChatMeta meta;
}

enum MuteDuration {
  hour('1h'),
  eightHours('8h'),
  week('1w'),
  always('always'),

  /// Unmute.
  off('off');

  const MuteDuration(this.wire);

  final String wire;
}

/// Realtime events of the chats: the socket's resync signal and the events of one thread.
sealed class ChatEvent {
  const ChatEvent();
}

/// The socket is in sync again: it (re)authenticated, or the server answered `resync` because
/// the gap was too long to replay. Events sent meanwhile may be missing, and REST is the source
/// of truth (`architecture.md` §7.4), so every open thread reloads.
class WalletUpdated extends ChatEvent {
  const WalletUpdated();
}

class ChatResync extends ChatEvent {
  const ChatResync();
}

/// An event of one thread (`message.new`, `message.delivered`, `message.read`, `chat.typing`).
sealed class ChatThreadEvent extends ChatEvent {
  const ChatThreadEvent(this.chatId);

  final String chatId;
}

class MessageArrived extends ChatThreadEvent {
  const MessageArrived(super.chatId, this.message);

  final ChatMessage message;
}

class MessageStatusChanged extends ChatThreadEvent {
  const MessageStatusChanged(super.chatId, {required this.messageId, required this.status});

  final String messageId;
  final MessageStatus status;
}

class PeerTyping extends ChatThreadEvent {
  const PeerTyping(super.chatId, {required this.typing});

  final bool typing;
}

/// Canonical thread state or unread position changed; reload without inferring acceptance from a reply.
class ChatThreadChanged extends ChatThreadEvent {
  const ChatThreadChanged(super.chatId);
}
