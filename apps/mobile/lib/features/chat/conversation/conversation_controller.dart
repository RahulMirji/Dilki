import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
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
  bool get canSend =>
      (meta.state == ChatThreadState.open ||
          ((meta.freeTest || meta.canSendIntro) &&
              !meta.viewerIsHost &&
              meta.state == ChatThreadState.requestPending)) &&
      (meta.canSendIntro || !meta.balanceTooLow);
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
  bool _visible = false;
  String? _account;
  ChatLocalStore? _store;
  int _generation = 0;
  int _historyRevision = 0;
  bool _clearing = false;
  final _receipts = <String>{};
  final _receiptPending = <String>{};

  /// Set when an event arrived while the thread was loading: it reloads once the load is in.
  bool _reloadAfterLoad = false;

  /// Delivered/read that arrived before the send's answer gave the message its id.
  final _earlyStatus = <String, MessageStatus>{};

  Future<void>? _refreshRun;
  bool _refreshAgain = false;
  final _acceptedPrices = <String, String?>{};
  Timer? _quotaReset;
  void _scheduleQuota(ChatMeta meta) {
    _quotaReset?.cancel();
    final reset = meta.quota?.resetAt;
    if (reset == null) return;
    final remaining = reset.difference(DateTime.now());
    _quotaReset = Timer(remaining.isNegative ? const Duration(seconds: 1) : remaining, () => unawaited(refresh()));
  }

  /// How long a typing indicator stays without a new `chat.typing`.
  static const typingTimeout = Duration(seconds: 6);

  ConversationRepository get _repo => ref.read(conversationRepositoryProvider);

  String get _id => _threadId ?? chatId;

  @override
  ConvState build() {
    _generation++;
    _historyRevision++;
    _clearing = false;
    _account = ref.watch(chatAccountProvider);
    _store = ref.watch(chatLocalStoreProvider);
    _threadId = null;
    _earlyStatus.clear();
    _inFlight.clear();
    _receipts.clear();
    _receiptPending.clear();
    _refreshRun = null;
    _refreshAgain = false;
    _online = ref.read(onlineProvider).value ?? true;
    ref.listen<AsyncValue<bool>>(onlineProvider, (_, next) {
      final online = next.value;
      if (online == null) return;
      final was = _online;
      _online = online;
      if (online && !was) unawaited(_flushQueued());
    });
    StreamSubscription<ChatEvent>? sub;
    void connect(ChatEvents source) {
      unawaited(sub?.cancel());
      sub = source.events.listen(_onEvent);
    }

    connect(ref.read(chatEventsProvider));
    ref.listen<ChatEvents>(chatEventsProvider, (_, next) {
      connect(next);
      if (next is! NoChatEvents) _onEvent(const ChatResync());
    });
    ref.onDispose(() {
      unawaited(sub?.cancel());
      _typingTimer?.cancel();
      _quotaReset?.cancel();
      _visible = false;
    });
    unawaited(Future.microtask(_load));
    return const ConvLoading();
  }

  Future<void> _load() async {
    final generation = _generation;
    final history = _historyRevision;
    if (_clearing) return;
    final store = _store, account = _account;
    final previous = _ready;
    if (previous == null) state = const ConvLoading();
    _reloadAfterLoad = false;
    ConvState next;
    try {
      final repo = _repo;
      final resolved =
          _threadId ??
          (chatId.startsWith('host:') && repo is ChatLifecycleRepository
              ? await (repo as ChatLifecycleRepository).openHost(chatId.substring(5))
              : chatId.startsWith('host:')
              ? chatId.substring(5)
              : chatId);
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
      final page = await repo.messages(resolved);
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
      _threadId = page.meta.id;
      final pending = account == null
          ? const <ChatQueuedMessage>[]
          : await store!.pending(account, chatId: page.meta.id);
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
      final restored = <ChatMessage>[];
      for (final attempt in pending) {
        _acceptedPrices[attempt.clientMsgId] = attempt.pricingVersion;
        if (page.items.any((m) => m.fromMe && m.clientMsgId == attempt.clientMsgId)) {
          await store!.removePending(account!, attempt.chatId, attempt.clientMsgId);
          if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
        } else {
          restored.add(
            ChatMessage(
              id: null,
              clientMsgId: attempt.clientMsgId,
              fromMe: true,
              text: attempt.text,
              createdAt: attempt.createdAt,
              status: MessageStatus.failed,
            ),
          );
        }
      }
      next = ConvReady(meta: page.meta, messages: [...page.items, ...restored], nextCursor: page.nextCursor);
    } on AppFailure catch (failure) {
      next = previous ?? ConvFailed(failure);
    }
    if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
    state = next;
    if (next is ConvReady) _scheduleQuota(next.meta);
    if (next is ConvReady) unawaited(_acknowledge());
    if (next is ConvReady && _reloadAfterLoad) unawaited(refresh());
  }

  Future<void> retryLoad() => _load();

  /// Pages back in time; a failed page leaves the thread as it was so scrolling up tries again.
  Future<void> loadOlder() async {
    final generation = _generation;
    final history = _historyRevision;
    if (_clearing) return;
    final s = state;
    if (s is! ConvReady || s.loadingOlder || s.nextCursor == null) return;
    state = s.copyWith(loadingOlder: true);
    try {
      final page = await _repo.messages(_id, cursor: s.nextCursor);
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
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
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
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
  Future<bool> send(String text, {void Function()? onQueued}) async {
    final s = _ready;
    final body = text.trim();
    if (s == null || body.isEmpty || !s.canSend || body.runes.length > 2000) return false;
    final generation = _generation, store = _store, account = _account, id = _id;
    final message = ChatMessage(
      id: null,
      clientMsgId: _repo.newClientMsgId(),
      fromMe: true,
      text: body,
      createdAt: ref.read(clockProvider)(),
      status: MessageStatus.sending,
    );
    _acceptedPrices[message.clientMsgId!] = s.meta.pricingVersion;
    if (account != null) {
      await store!.upsertPending(
        account,
        ChatQueuedMessage(
          chatId: id,
          clientMsgId: message.clientMsgId!,
          text: body,
          createdAt: message.createdAt,
          pricingVersion: s.meta.pricingVersion,
        ),
        clearDraftText: text,
      );
    }
    if (!ref.mounted) {
      // Route disposal does not revoke an explicit Send. The session outbox owns
      // delivery after persistence, and the composer must not restore this draft.
      onQueued?.call();
      return true;
    }
    final current = generation == _generation ? _ready : null;
    if (current == null || !current.canSend) {
      // No network submission owns this attempt yet. It must not become background work
      // when a block, request expiry or account change won the storage race.
      if (account != null) {
        try {
          await store!.removePending(account, id, message.clientMsgId!);
        } on StorageFailure {
          // Session invalidation already fences this account's retired store.
        }
      }
      return false;
    }
    state = current.copyWith(messages: [...current.messages, message]);
    onQueued?.call();
    typing(false);
    if (_online) await _deliver(message);
    return true;
  }

  /// Resends a Failed message with its own `client_msg_id`.
  Future<void> retry(ChatMessage message) async {
    if (message.status != MessageStatus.failed) return;
    final account = _account, key = message.clientMsgId, generation = _generation;
    if (key != null) _acceptedPrices[key] = _ready?.meta.pricingVersion;
    if (account != null && key != null) await _store!.resumePending(account, _id, key);
    if (!ref.mounted || generation != _generation) return;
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
    final generation = _generation, store = _store, account = _account, id = _id;
    final key = message.clientMsgId;
    if (key == null || !_inFlight.add(key)) return;
    try {
      final repo = _repo;
      final sent = repo is PricedConversationRepository
          ? await (repo as PricedConversationRepository).sendQuoted(
              _id,
              clientMsgId: key,
              text: message.text,
              pricingVersion: _acceptedPrices[key],
            )
          : await repo.send(_id, clientMsgId: key, text: message.text);
      if (account != null) await store!.removePending(account, id, key);
      if (!ref.mounted || generation != _generation) return;
      _threadId = sent.meta.id;
      var stored = sent.message;
      // The peer's phone can confirm before the answer reaches this one.
      final early = stored.id == null ? null : _earlyStatus.remove(stored.id);
      if (early != null && stored.status.isBehind(early)) stored = stored.withStatus(early);
      _replace(stored, matching: message, meta: sent.meta);
    } on AppFailure catch (e) {
      if (account != null &&
          e is ApiFailure &&
          e.status != 401 &&
          e.status != 429 &&
          (e.status ?? 500) >= 400 &&
          (e.status ?? 500) < 500) {
        await store!.stopPending(account, id, key);
      }
      if (!ref.mounted || generation != _generation) return;
      // Lost the network on the way: keep it queued for the reconnect.
      if (e is NetworkFailure && !_online) return;
      _replace(message.withStatus(MessageStatus.failed));
      if (e is ApiFailure &&
          [
            'INTERACTION_BLOCKED',
            'CHAT_HOST_NOT_ACCEPTING',
            'CHAT_REQUEST_EXPIRED',
            'CHAT_REQUEST_PENDING',
            'WALLET_PRICING_CONFIRMATION_REQUIRED',
            'WALLET_INSUFFICIENT_BALANCE',
            'WALLET_FROZEN',
          ].contains(e.code)) {
        unawaited(refresh());
      }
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
        if (message.id != null && message.id == m.id && message.status.isBehind(m.status)) {
          message = message.withStatus(m.status);
        }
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
      case WalletUpdated():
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
        if (!message.fromMe) unawaited(_acknowledge());
      case MessageStatusChanged(:final messageId, :final status):
        if (!s!.messages.any((m) => m.id == messageId)) {
          final before = _earlyStatus[messageId];
          if (_earlyStatus.length >= 200) _earlyStatus.remove(_earlyStatus.keys.first);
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
      case ChatThreadChanged():
        unawaited(refresh());
    }
  }

  void _setTyping(bool typing) {
    if (!ref.mounted) return;
    final s = _ready;
    if (s != null && s.peerTyping != typing) state = s.copyWith(peerTyping: typing);
  }

  /// `PATCH /chats/{id}` mute ([MuteDuration.off] unmutes). Throws the [AppFailure] for the screen's toast.
  Future<void> mute(MuteDuration duration) async {
    final generation = _generation;
    final meta = await _repo.mute(_id, duration);
    if (!ref.mounted || generation != _generation) return;
    final s = _ready;
    if (s != null) state = s.copyWith(meta: s.meta.copyWith(muted: meta.muted));
  }

  /// `PATCH /chats/{id}` clear: the thread empties on this phone only.
  Future<void> clear() async {
    final generation = _generation, account = _account, store = _store, id = _id;
    if (_clearing) return;
    _clearing = true;
    _historyRevision++;
    try {
      await _repo.clear(_id);
      if (account != null) {
        for (final item in await store!.pending(account, chatId: id)) {
          await store.removePending(account, id, item.clientMsgId);
        }
      }
      if (!ref.mounted || generation != _generation) return;
      final s = _ready;
      if (s != null) state = s.copyWith(messages: const [], clearCursor: true, loadingOlder: false);
    } finally {
      if (ref.mounted && generation == _generation) {
        _historyRevision++;
        _clearing = false;
        final current = _ready;
        if (current != null && current.loadingOlder) state = current.copyWith(loadingOlder: false);
        unawaited(refresh());
      }
    }
  }

  /// Only a resumed, visible thread acknowledges reads. Background delivery never implies a read.
  void setVisible(bool value) {
    if (_visible == value) return;
    _visible = value;
    if (value) {
      unawaited(_acknowledge());
    } else {
      typing(false);
    }
  }

  Future<void> _acknowledge() async {
    final s = _ready;
    if (s == null) return;
    final repo = _repo;
    if (repo is! ChatLifecycleRepository) return;
    final last = s.messages.where((m) => !m.fromMe && m.id != null).lastOrNull;
    if (last?.id == null) return;
    final read = _visible, key = '${last!.id}:$read', generation = _generation;
    if (_receipts.contains(key) || !_receiptPending.add(key)) return;
    try {
      await (repo as ChatLifecycleRepository).acknowledge(_id, last.id!, read: read);
      if (ref.mounted && generation == _generation) {
        _receipts.add(key);
        if (read) _receipts.add('${last.id}:false');
        while (_receipts.length > 200) {
          _receipts.remove(_receipts.first);
        }
      }
    } on AppFailure {
      /* Canonical reload retries. */
    } finally {
      _receiptPending.remove(key);
    }
  }

  void typing(bool value) {
    if (_ready == null) return;
    final events = ref.read(chatEventsProvider);
    if (events is ChatTypingEvents && _ready?.canSend == true) (events as ChatTypingEvents).typing(_id, typing: value);
  }

  Future<String?> draft() async => _account == null ? null : _store!.readDraft(_account!, _id);
  Future<void> saveDraft(String text) async {
    if (_account != null) await _store!.saveDraft(_account!, _id, text);
  }

  Future<void> block() async {
    final generation = _generation;
    final s = _ready;
    if (s == null) return;
    await _repo.block(s.meta.peer.id);
    if (!ref.mounted || generation != _generation) return;
    final now = _ready;
    if (now == null) return;
    state = now.copyWith(meta: now.meta.copyWith(state: ChatThreadState.blocked));
  }

  /// Unblocks, then reloads: the thread may be open, pending or closed again.
  Future<void> unblock() async {
    final generation = _generation;
    final s = _ready;
    if (s == null || s.meta.state != ChatThreadState.blocked) return;
    await _repo.unblock(s.meta.peer.id);
    if (!ref.mounted || generation != _generation) return;
    await _load();
  }

  /// Reads the newest page again, keeping the thread on screen: after a recharge (30) for the
  /// balance and quota, and after a socket resync for what it may have missed. A refresh asked
  /// for while one runs runs once more after it, so nothing sent in between is skipped.
  Future<void> refresh() {
    final generation = _generation;
    final running = _refreshRun;
    if (running != null) {
      _refreshAgain = true;
      return running;
    }
    return _refreshRun =
        () async {
          do {
            _refreshAgain = false;
            await _refreshOnce();
          } while (_refreshAgain && ref.mounted && generation == _generation);
        }().whenComplete(() {
          if (generation == _generation) _refreshRun = null;
        });
  }

  Future<void> _refreshOnce() async {
    final generation = _generation;
    final history = _historyRevision;
    if (_clearing) return;
    if (_ready == null) return _load();
    try {
      final page = await _repo.messages(_id);
      if (!ref.mounted || generation != _generation || history != _historyRevision || _clearing) return;
      final now = _ready;
      if (now == null) return;
      _threadId = page.meta.id;
      // Older pages already loaded stay (with their cursor); the newest page replaces the rest,
      // and messages not sent yet stay at the end.
      final oldest = page.items.firstOrNull?.createdAt;
      // Only the oldest remote edge proves the retained prefix is contiguous. A new optimistic
      // send or one late socket message cannot prove that an entire reconnect gap was received.
      final edge = page.items.firstOrNull;
      final overlaps = edge != null && now.messages.any((m) => m.id != null && m.id == edge.id);
      final older = oldest == null || (!overlaps && now.messages.any((m) => m.id != null))
          ? const <ChatMessage>[]
          : [
              for (final m in now.messages)
                if (m.id != null &&
                    (m.sequence != null && edge?.sequence != null
                        ? m.sequence! < edge!.sequence!
                        : m.createdAt.isBefore(oldest)) &&
                    !page.items.any(m.sameAs))
                  m,
            ];
      final local = [
        for (final m in now.messages)
          if (m.id == null && !page.items.any(m.sameAs)) m,
      ];
      state = ConvReady(
        meta: page.meta,
        messages: [...older, ...page.items, ...local],
        nextCursor: older.isEmpty ? page.nextCursor : now.nextCursor,
        loadingOlder: now.loadingOlder,
        peerTyping: now.peerTyping,
      );
      _scheduleQuota(page.meta);
      unawaited(_acknowledge());
    } on AppFailure {
      // Keep what is on screen; the next send reports any problem.
    }
  }
}

final conversationControllerProvider = NotifierProvider.autoDispose.family<ConversationController, ConvState, String>(
  ConversationController.new,
);
