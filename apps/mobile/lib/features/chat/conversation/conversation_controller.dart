import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_repository.dart';

sealed class ConvState {
  const ConvState();
}

class ConvLoading extends ConvState {
  const ConvLoading();
}

class ConvFailed extends ConvState {
  const ConvFailed();
}

class ConvReady extends ConvState {
  const ConvReady({
    required this.meta,
    required this.messages,
    required this.nextCursor,
    this.loadingOlder = false,
    this.peerTyping = false,
  });

  final ChatMeta meta;

  /// Oldest first.
  final List<ChatMessage> messages;

  /// Null when the oldest message is loaded.
  final String? nextCursor;
  final bool loadingOlder;
  final bool peerTyping;

  ConvReady copyWith({
    ChatMeta? meta,
    List<ChatMessage>? messages,
    String? nextCursor,
    bool clearCursor = false,
    bool? loadingOlder,
    bool? peerTyping,
  }) => ConvReady(
    meta: meta ?? this.meta,
    messages: messages ?? this.messages,
    nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
    loadingOlder: loadingOlder ?? this.loadingOlder,
    peerTyping: peerTyping ?? this.peerTyping,
  );

  /// The viewer may type and send (the composer is enabled).
  bool get canSend => meta.state == ChatThreadState.open && !meta.balanceTooLow;
}

/// 28 Chat Conversation for one chat id (`GET /chats/{id}/messages`). Sends are optimistic:
/// the message shows as Sending at once, becomes the server's copy on success and Failed on an
/// error; a retry resends with the same `client_msg_id`. While the device is offline messages
/// wait as Sending and go out in order when it is back.
class ConversationController extends Notifier<ConvState> {
  ConversationController(this.chatId);

  /// The id the screen was opened with; after the first load the thread's own id.
  final String chatId;

  String? _threadId;
  final _inFlight = <String>{};
  Timer? _typingTimer;
  bool _online = true;

  /// How long a typing indicator stays without a new `chat.typing`.
  static const typingTimeout = Duration(seconds: 6);

  ConversationRepository get _repo => ref.read(conversationRepositoryProvider);

  String get _id => _threadId ?? chatId;

  @override
  ConvState build() {
    _online = ref.read(onlineProvider).value ?? true;
    ref.listen<AsyncValue<bool>>(onlineProvider, (_, next) {
      final online = next.value;
      if (online == null) return;
      final was = _online;
      _online = online;
      if (online && !was) unawaited(_flushQueued());
    });
    final sub = ref.read(chatEventsProvider).events.listen(_onEvent);
    ref.onDispose(() {
      unawaited(sub.cancel());
      _typingTimer?.cancel();
    });
    unawaited(Future.microtask(_load));
    return const ConvLoading();
  }

  Future<void> _load() async {
    state = const ConvLoading();
    ConvState next;
    try {
      final page = await _repo.messages(chatId);
      _threadId = page.meta.id;
      next = ConvReady(meta: page.meta, messages: page.items, nextCursor: page.nextCursor);
    } on AppFailure {
      next = const ConvFailed();
    }
    if (!ref.mounted) return;
    state = next;
  }

  Future<void> retryLoad() => _load();

  /// Pages back in time; a failed page leaves the thread as it was so scrolling up tries again.
  Future<void> loadOlder() async {
    final s = state;
    if (s is! ConvReady || s.loadingOlder || s.nextCursor == null) return;
    state = s.copyWith(loadingOlder: true);
    try {
      final page = await _repo.messages(_id, cursor: s.nextCursor);
      if (!ref.mounted) return;
      final now = _ready;
      if (now == null) return;
      final older = page.items.where((m) => !now.messages.any(m.sameAs));
      state = now.copyWith(
        messages: [...older, ...now.messages],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        loadingOlder: false,
      );
    } on AppFailure {
      if (!ref.mounted) return;
      final now = _ready;
      if (now != null) state = now.copyWith(loadingOlder: false);
    }
  }

  ConvReady? get _ready => switch (state) {
    final ConvReady r => r,
    _ => null,
  };

  /// Adds [text] as a Sending message and sends it. Blank text, or a thread that does not take
  /// messages, does nothing.
  Future<void> send(String text) async {
    final s = _ready;
    final body = text.trim();
    if (s == null || body.isEmpty || !s.canSend) return;
    final message = ChatMessage(
      id: null,
      clientMsgId: _repo.newClientMsgId(),
      fromMe: true,
      text: body,
      createdAt: ref.read(clockProvider)(),
      status: MessageStatus.sending,
    );
    state = s.copyWith(messages: [...s.messages, message]);
    if (_online) await _deliver(message);
  }

  /// Resends a Failed message with its own `client_msg_id`.
  Future<void> retry(ChatMessage message) async {
    if (message.status != MessageStatus.failed) return;
    final sending = message.withStatus(MessageStatus.sending);
    _replace(sending);
    if (_online) await _deliver(sending);
  }

  Future<void> _flushQueued() async {
    final s = _ready;
    if (s == null) return;
    for (final m in s.messages.where((m) => m.status == MessageStatus.sending && m.id == null)) {
      if (!ref.mounted || !_online) return;
      await _deliver(m);
    }
  }

  Future<void> _deliver(ChatMessage message) async {
    final key = message.clientMsgId;
    if (key == null || !_inFlight.add(key)) return;
    try {
      final sent = await _repo.send(_id, clientMsgId: key, text: message.text);
      if (!ref.mounted) return;
      _threadId = sent.meta.id;
      _replace(sent.message, matching: message, meta: sent.meta);
    } on AppFailure catch (e) {
      if (!ref.mounted) return;
      // Lost the network on the way: keep it queued for the reconnect.
      if (e is NetworkFailure && !_online) return;
      _replace(message.withStatus(MessageStatus.failed));
    } finally {
      _inFlight.remove(key);
    }
  }

  void _replace(ChatMessage message, {ChatMessage? matching, ChatMeta? meta}) {
    final s = _ready;
    if (s == null) return;
    final target = matching ?? message;
    var found = false;
    final list = <ChatMessage>[];
    for (final m in s.messages) {
      if (!found && m.sameAs(target)) {
        found = true;
        list.add(message);
      } else if (!m.sameAs(message)) {
        list.add(m);
      }
    }
    state = s.copyWith(messages: found ? list : s.messages, meta: meta);
  }

  void _onEvent(ChatEvent event) {
    final s = _ready;
    if (s == null || event.chatId != _id) return;
    switch (event) {
      case MessageArrived(:final message):
        if (s.messages.any(message.sameAs)) {
          _replace(message);
        } else {
          state = s.copyWith(messages: [...s.messages, message], peerTyping: message.fromMe ? null : false);
        }
      case MessageStatusChanged(:final messageId, :final status):
        state = s.copyWith(messages: [for (final m in s.messages) m.id == messageId ? m.withStatus(status) : m]);
      case PeerTyping(:final typing):
        _typingTimer?.cancel();
        if (typing) _typingTimer = Timer(typingTimeout, () => _setTyping(false));
        _setTyping(typing);
    }
  }

  void _setTyping(bool typing) {
    if (!ref.mounted) return;
    final s = _ready;
    if (s != null && s.peerTyping != typing) state = s.copyWith(peerTyping: typing);
  }

  /// `PATCH /chats/{id}` mute. Throws the [AppFailure] for the screen's toast.
  Future<void> mute(MuteDuration duration) async {
    final meta = await _repo.mute(_id, duration);
    if (!ref.mounted) return;
    final s = _ready;
    if (s != null) state = s.copyWith(meta: s.meta.copyWith(muted: meta.muted));
  }

  /// `PATCH /chats/{id}` clear: the thread empties on this phone only.
  Future<void> clear() async {
    await _repo.clear(_id);
    if (!ref.mounted) return;
    final s = _ready;
    if (s != null) state = s.copyWith(messages: const [], clearCursor: true);
  }

  Future<void> block() async {
    final s = _ready;
    if (s == null) return;
    final blockId = await _repo.block(s.meta.peer.id);
    if (!ref.mounted) return;
    final now = _ready;
    if (now == null) return;
    state = now.copyWith(
      meta: now.meta.copyWith(state: ChatThreadState.blocked, blockId: blockId),
    );
  }

  /// Unblocks, then reloads: the thread may be open, pending or closed again.
  Future<void> unblock() async {
    final s = _ready;
    final blockId = s?.meta.blockId;
    if (blockId == null) return;
    await _repo.unblock(blockId);
    if (!ref.mounted) return;
    await _load();
  }

  /// After a recharge (30) the balance and quota are read again; the thread stays on screen.
  Future<void> refresh() async {
    final s = _ready;
    if (s == null) return _load();
    try {
      final page = await _repo.messages(_id);
      if (!ref.mounted) return;
      final now = _ready;
      if (now == null) return;
      final local = now.messages.where((m) => m.id == null);
      state = now.copyWith(meta: page.meta, messages: [...page.items, ...local], nextCursor: page.nextCursor);
    } on AppFailure {
      // Keep what is on screen; the next send reports any problem.
    }
  }
}

final conversationControllerProvider = NotifierProvider.autoDispose.family<ConversationController, ConvState, String>(
  ConversationController.new,
);
