import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class ConvState {
  const ConvState();
}

class ConvLoading extends ConvState {
  const ConvLoading();
}

class ConvFailed extends ConvState {
  const ConvFailed([this.failure]);

  final AppFailure? failure;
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
///
/// Socket events are hints (`architecture.md` §7.4): after every (re)connect or `resync` the
/// thread reloads over REST, and so it does after a load that events arrived during.
class ConversationController extends Notifier<ConvState> {
  ConversationController(this.chatId);

  /// The id the screen was opened with; after the first load the thread's own id.
  final String chatId;

  String? _threadId;
  final _inFlight = <String>{};
  Timer? _typingTimer;
  bool _online = true;

  /// Set when an event arrived while the thread was loading: it reloads once the load is in.
  bool _reloadAfterLoad = false;

  /// Delivered/read that arrived before the send's answer gave the message its id.
  final _earlyStatus = <String, MessageStatus>{};

  Future<void>? _refreshRun;
  bool _refreshAgain = false;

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
    final previous = _ready;
    if (previous == null) state = const ConvLoading();
    _reloadAfterLoad = false;
    ConvState next;
    try {
      final page = await _repo.messages(chatId);
      _threadId = page.meta.id;
      next = ConvReady(meta: page.meta, messages: page.items, nextCursor: page.nextCursor);
    } on AppFailure catch (failure) {
      next = previous ?? ConvFailed(failure);
    }
    if (!ref.mounted) return;
    state = next;
    if (next is ConvReady && _reloadAfterLoad) unawaited(refresh());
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
      var stored = sent.message;
      // The peer's phone can confirm before the answer reaches this one.
      final early = stored.id == null ? null : _earlyStatus.remove(stored.id);
      if (early != null && stored.status.isBehind(early)) stored = stored.withStatus(early);
      _replace(stored, matching: message, meta: sent.meta);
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
    if (!ref.mounted) return;
    final s = _ready;
    switch (event) {
      case ChatResync():
        if (s == null) {
          _reloadAfterLoad = true;
        } else {
          unawaited(refresh());
        }
        return;
      case ChatThreadEvent(:final chatId) when chatId != _id:
        return;
      case ChatThreadEvent() when s == null:
        // The load in flight may have been answered before this: read again once it is in.
        _reloadAfterLoad = true;
        return;
      case MessageArrived(:final message):
        if (s!.messages.any(message.sameAs)) {
          _replace(message);
        } else {
          state = s.copyWith(messages: [...s.messages, message], peerTyping: message.fromMe ? null : false);
        }
        // A reply in a pending thread means the host accepted: the composer opens after a reload.
        if (!message.fromMe && s.meta.state == ChatThreadState.requestPending) unawaited(refresh());
      case MessageStatusChanged(:final messageId, :final status):
        if (!s!.messages.any((m) => m.id == messageId)) {
          final before = _earlyStatus[messageId];
          if (before == null || before.isBehind(status)) _earlyStatus[messageId] = status;
          return;
        }
        state = s.copyWith(
          messages: [
            for (final m in s.messages) m.id == messageId && m.status.isBehind(status) ? m.withStatus(status) : m,
          ],
        );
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

  /// `PATCH /chats/{id}` mute ([MuteDuration.off] unmutes). Throws the [AppFailure] for the screen's toast.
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
    await _repo.block(s.meta.peer.id);
    if (!ref.mounted) return;
    final now = _ready;
    if (now == null) return;
    state = now.copyWith(meta: now.meta.copyWith(state: ChatThreadState.blocked));
  }

  /// Unblocks, then reloads: the thread may be open, pending or closed again.
  Future<void> unblock() async {
    final s = _ready;
    if (s == null || s.meta.state != ChatThreadState.blocked) return;
    await _repo.unblock(s.meta.peer.id);
    if (!ref.mounted) return;
    await _load();
  }

  /// Reads the newest page again, keeping the thread on screen: after a recharge (30) for the
  /// balance and quota, and after a socket resync for what it may have missed. A refresh asked
  /// for while one runs runs once more after it, so nothing sent in between is skipped.
  Future<void> refresh() {
    final running = _refreshRun;
    if (running != null) {
      _refreshAgain = true;
      return running;
    }
    return _refreshRun = () async {
      do {
        _refreshAgain = false;
        await _refreshOnce();
      } while (_refreshAgain && ref.mounted);
    }().whenComplete(() => _refreshRun = null);
  }

  Future<void> _refreshOnce() async {
    if (_ready == null) return _load();
    try {
      final page = await _repo.messages(_id);
      if (!ref.mounted) return;
      final now = _ready;
      if (now == null) return;
      _threadId = page.meta.id;
      // Older pages already loaded stay (with their cursor); the newest page replaces the rest,
      // and messages not sent yet stay at the end.
      final oldest = page.items.firstOrNull?.createdAt;
      final older = oldest == null
          ? const <ChatMessage>[]
          : [
              for (final m in now.messages)
                if (m.id != null && m.createdAt.isBefore(oldest) && !page.items.any(m.sameAs)) m,
            ];
      final local = [
        for (final m in now.messages)
          if (m.id == null) m,
      ];
      state = ConvReady(
        meta: page.meta,
        messages: [...older, ...page.items, ...local],
        nextCursor: older.isEmpty ? page.nextCursor : now.nextCursor,
        loadingOlder: now.loadingOlder,
        peerTyping: now.peerTyping,
      );
    } on AppFailure {
      // Keep what is on screen; the next send reports any problem.
    }
  }
}

final conversationControllerProvider = NotifierProvider.autoDispose.family<ConversationController, ConvState, String>(
  ConversationController.new,
);
