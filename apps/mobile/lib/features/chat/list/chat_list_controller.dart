import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart'
    show
        ChatEvent,
        ChatEvents,
        NoChatEvents,
        ChatResync,
        ChatThreadChanged,
        MessageArrived,
        MessageStatusChanged,
        chatEventsProvider;
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The tabs of 27. Requests stays visible for both roles; incoming requests are host-only.
enum ChatListTab { chats, requests, notices }

/// A cursor-paged list of 27 (conversations or notices). Exclusive cases.
sealed class PagedBody<T> {
  const PagedBody();
}

class PagedLoading<T> extends PagedBody<T> {
  const PagedLoading();
}

class PagedFailed<T> extends PagedBody<T> {
  const PagedFailed([this.failure]);

  final AppFailure? failure;
}

class PagedLoaded<T> extends PagedBody<T> {
  const PagedLoaded({required this.items, required this.nextCursor, this.cached = false, this.loadingMore = false});

  final List<T> items;

  /// Null on the last page.
  final String? nextCursor;

  /// The saved copy of the last response (the device is offline).
  final bool cached;
  final bool loadingMore;

  PagedLoaded<T> copyWith({List<T>? items, bool? loadingMore}) => PagedLoaded(
    items: items ?? this.items,
    nextCursor: nextCursor,
    cached: cached,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

/// The host's message requests. Exclusive cases.
sealed class RequestsBody {
  const RequestsBody();
}

class RequestsLoading extends RequestsBody {
  const RequestsLoading();
}

class RequestsFailed extends RequestsBody {
  const RequestsFailed([this.failure]);

  final AppFailure? failure;
}

class RequestsLoaded extends RequestsBody {
  const RequestsLoaded(this.requests, {this.busy = const {}});

  final ChatRequests requests;

  /// Requests with an accept or decline on its way.
  final Set<String> busy;
}

class ChatListState {
  const ChatListState({
    required this.host,
    required this.tab,
    required this.query,
    required this.chats,
    required this.notices,
    required this.requests,
    this.chatOff = false,
    this.turningOn = false,
    this.preferenceLoaded = false,
    this.preferenceFailure,
    this.openSwipe,
  });

  /// The host side: Requests tab, users instead of hosts, the Chat-off banner.
  final bool host;
  final ChatListTab tab;

  /// The search text as typed.
  final String query;
  final PagedBody<ChatSummary> chats;
  final PagedBody<SystemNotice> notices;

  /// Host side only; null on the user side.
  final RequestsBody? requests;

  /// The host's Chat channel is off: no new requests arrive.
  final bool chatOff;
  final bool turningOn;
  final bool preferenceLoaded;
  final AppFailure? preferenceFailure;

  bool get acceptNewRequests => !chatOff;

  /// The conversation whose swipe actions are showing.
  final String? openSwipe;

  bool get searching => query.trim().isNotEmpty;

  ChatListState copyWith({
    ChatListTab? tab,
    String? query,
    PagedBody<ChatSummary>? chats,
    PagedBody<SystemNotice>? notices,
    RequestsBody? requests,
    bool? chatOff,
    bool? turningOn,
    bool? preferenceLoaded,
    AppFailure? Function()? preferenceFailure,
    String? Function()? openSwipe,
  }) => ChatListState(
    host: host,
    tab: tab ?? this.tab,
    query: query ?? this.query,
    chats: chats ?? this.chats,
    notices: notices ?? this.notices,
    requests: requests ?? this.requests,
    chatOff: chatOff ?? this.chatOff,
    turningOn: turningOn ?? this.turningOn,
    preferenceLoaded: preferenceLoaded ?? this.preferenceLoaded,
    preferenceFailure: preferenceFailure == null ? this.preferenceFailure : preferenceFailure(),
    openSwipe: openSwipe == null ? this.openSwipe : openSwipe(),
  );
}

/// 27 Chat List: conversations of `GET /chats` (searchable, paged, cached for offline), the
/// System Notices of `GET /notices`, and on the host side the requests of
/// `GET /host/chat-requests`. New requests are enabled by default; consent is per request.
class ChatListController extends Notifier<ChatListState> {
  ChatListController(this.host);

  final bool host;

  static const searchDelay = Duration(milliseconds: 300);

  /// Bumped by every new first page of conversations; an answer of an older one is dropped.
  int _chatsGeneration = 0;
  int _noticesGeneration = 0;
  int _requestsGeneration = 0;
  int _sessionGeneration = 0;
  Timer? _search;

  /// Waits a moment after a socket event, so a burst of messages reads the list once.
  static const liveRefreshDelay = Duration(seconds: 1);
  Timer? _live;

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  bool _current(int session) => ref.mounted && session == _sessionGeneration;

  @override
  ChatListState build() {
    ref.watch(
      sessionProvider.select((session) {
        final user = session?.raw['user'];
        return (session != null, session?.raw['account_id'] ?? (user is Map ? user['id'] : null), session?.role);
      }),
    );
    final session = ++_sessionGeneration;
    ++_chatsGeneration;
    ++_noticesGeneration;
    ++_requestsGeneration;
    _refreshing.clear();
    // New messages and a socket resync change previews, unread counts and the order.
    void onEvent(ChatEvent e) {
      if (!_current(session)) return;
      if (e is! ChatResync && e is! MessageArrived && e is! MessageStatusChanged && e is! ChatThreadChanged) return;
      _live?.cancel();
      _live = Timer(liveRefreshDelay, () {
        if (!_current(session)) return;
        unawaited(loadChats(keepList: true));
        if (host) unawaited(loadRequests(keepList: true));
      });
    }

    StreamSubscription<ChatEvent>? events;
    void connect(ChatEvents source) {
      unawaited(events?.cancel());
      events = source.events.listen(onEvent);
    }

    connect(ref.read(chatEventsProvider));
    ref.listen<ChatEvents>(chatEventsProvider, (_, next) {
      connect(next);
      if (next is! NoChatEvents) onEvent(const ChatResync());
    });
    // Notices come in the app language: load them again on a switch.
    ref.listen(localeControllerProvider, (_, _) {
      if (_current(session) && state.notices is PagedLoaded<SystemNotice>) unawaited(loadNotices(keepList: true));
    });
    ref.onDispose(() {
      if (session == _sessionGeneration) ++_sessionGeneration;
      _search?.cancel();
      _live?.cancel();
      unawaited(events?.cancel());
    });
    unawaited(
      Future.microtask(() async {
        if (!_current(session)) return;
        await Future.wait([loadChats(), if (host) loadRequests()]);
      }),
    );
    return ChatListState(
      host: host,
      tab: ChatListTab.chats,
      query: '',
      chats: const PagedLoading(),
      notices: const PagedLoading(),
      requests: host ? const RequestsLoading() : null,
    );
  }

  // ---------------------------------------------------------------- conversations

  /// First page of conversations for the current search. Shows Loading unless a list is there.
  Future<void> loadChats({bool keepList = false}) async {
    final generation = ++_chatsGeneration;
    final query = state.query.trim();
    final keep = keepList && state.chats is PagedLoaded<ChatSummary>;
    if (!keep) state = state.copyWith(chats: const PagedLoading(), openSwipe: () => null);
    PagedBody<ChatSummary> next;
    try {
      final page = await _repo.chats(query: query.isEmpty ? null : query);
      next = PagedLoaded(items: page.items, nextCursor: page.nextCursor);
    } on NetworkFailure catch (failure) {
      // Offline over a live list: keep the live list (the saved copy is older).
      final saved = query.isEmpty && !keep ? await _repo.cachedChats() : null;
      if (saved != null) {
        next = PagedLoaded(items: saved.items, nextCursor: saved.nextCursor, cached: true);
      } else if (keep) {
        _endLoadMore(generation);
        return;
      } else {
        next = PagedFailed(failure);
      }
    } on AppFailure catch (failure) {
      if (keep) {
        _endLoadMore(generation);
        return;
      }
      next = PagedFailed(failure);
    }
    if (!ref.mounted || generation != _chatsGeneration) return;
    state = state.copyWith(chats: next);
  }

  /// A refresh that failed over the list dropped the page that was loading: its spinner goes too.
  void _endLoadMore(int generation) {
    if (!ref.mounted || generation != _chatsGeneration) return;
    final body = state.chats;
    if (body is PagedLoaded<ChatSummary> && body.loadingMore) {
      state = state.copyWith(chats: body.copyWith(loadingMore: false));
    }
  }

  final _refreshing = <ChatListTab, Future<void>>{};

  /// Pull to refresh on the current tab; keeps what is shown on a failure. One per tab at a time.
  Future<void> refresh() {
    final tab = state.tab;
    final session = _sessionGeneration;
    return _refreshing[tab] ??=
        switch (tab) {
          ChatListTab.chats => loadChats(keepList: true),
          ChatListTab.requests => loadRequests(keepList: true),
          ChatListTab.notices => loadNotices(keepList: true),
        }.whenComplete(
          // Not `remove`: it returns this very future, which whenComplete would then wait for.
          () {
            if (_current(session)) _refreshing.removeWhere((t, _) => t == tab);
          },
        );
  }

  /// Retry of the current tab after its error state.
  Future<void> retry() => switch (state.tab) {
    ChatListTab.chats => loadChats(),
    ChatListTab.requests => loadRequests(),
    ChatListTab.notices => loadNotices(),
  };

  /// Typing in the search field: searches conversations after a short pause.
  void setQuery(String text) {
    if (text == state.query) return;
    final before = state.query.trim();
    state = state.copyWith(query: text, tab: ChatListTab.chats, openSwipe: () => null);
    _search?.cancel();
    if (text.trim() == before) return;
    _search = Timer(searchDelay, () => unawaited(loadChats()));
  }

  Future<void> loadMore() async {
    switch (state.tab) {
      case ChatListTab.chats:
        await _loadMoreChats();
      case ChatListTab.notices:
        await _loadMoreNotices();
      case ChatListTab.requests:
        return;
    }
  }

  Future<void> _loadMoreChats() async {
    final body = state.chats;
    if (body is! PagedLoaded<ChatSummary> || body.cached || body.loadingMore || body.nextCursor == null) return;
    final generation = _chatsGeneration;
    final query = state.query.trim();
    state = state.copyWith(chats: body.copyWith(loadingMore: true));
    PagedLoaded<ChatSummary> next;
    try {
      final page = await _repo.chats(query: query.isEmpty ? null : query, cursor: body.nextCursor);
      next = PagedLoaded(items: [...body.items, ...page.items], nextCursor: page.nextCursor);
    } on AppFailure {
      next = body; // Scrolling to the end again tries again.
    }
    if (!ref.mounted || generation != _chatsGeneration) return;
    state = state.copyWith(chats: next);
  }

  void openSwipe(String? chatId) => state = state.copyWith(openSwipe: () => chatId);

  /// Mutes or unmutes a conversation. False when the server refused (the row is unchanged).
  Future<bool> toggleMute(ChatSummary chat) async {
    final session = _sessionGeneration;
    final muted = !chat.muted;
    _replaceChat(chat.withMuted(muted));
    state = state.copyWith(openSwipe: () => null);
    try {
      await _repo.setMuted(chat.id, muted: muted);
      return _current(session);
    } on AppFailure {
      if (_current(session)) _replaceChat(chat);
      return false;
    }
  }

  /// Deletes a conversation from the list. False when the server refused (the row comes back).
  Future<bool> delete(ChatSummary chat) async {
    final session = _sessionGeneration;
    final body = state.chats;
    if (body is! PagedLoaded<ChatSummary>) return false;
    final index = body.items.indexWhere((c) => c.id == chat.id);
    if (index < 0) return false;
    state = state.copyWith(
      chats: body.copyWith(items: [...body.items]..removeAt(index)),
      openSwipe: () => null,
    );
    try {
      await _repo.delete(chat.id);
      return _current(session);
    } on AppFailure {
      if (!_current(session)) return false;
      final now = state.chats;
      if (now is PagedLoaded<ChatSummary> && now.items.every((c) => c.id != chat.id)) {
        final items = [...now.items]..insert(index.clamp(0, now.items.length), chat);
        state = state.copyWith(chats: now.copyWith(items: items));
      }
      return false;
    }
  }

  void _replaceChat(ChatSummary chat) {
    final body = state.chats;
    if (body is! PagedLoaded<ChatSummary>) return;
    state = state.copyWith(chats: body.copyWith(items: [for (final c in body.items) c.id == chat.id ? chat : c]));
  }

  // ---------------------------------------------------------------- tabs

  Future<void> setTab(ChatListTab tab) async {
    if (tab == state.tab) return;
    state = state.copyWith(tab: tab, openSwipe: () => null);
    if (tab == ChatListTab.notices && state.notices is! PagedLoaded<SystemNotice>) await loadNotices();
    if (tab == ChatListTab.requests && state.requests is RequestsFailed) await loadRequests();
  }

  // ---------------------------------------------------------------- notices

  Future<void> loadNotices({bool keepList = false}) async {
    final generation = ++_noticesGeneration;
    final keep = keepList && state.notices is PagedLoaded<SystemNotice>;
    if (!keep) state = state.copyWith(notices: const PagedLoading());
    PagedBody<SystemNotice> next;
    try {
      final page = await _repo.notices();
      next = PagedLoaded(items: page.items, nextCursor: page.nextCursor);
    } on AppFailure catch (failure) {
      if (keep) return;
      next = PagedFailed(failure);
    }
    if (!ref.mounted || generation != _noticesGeneration) return;
    state = state.copyWith(notices: next);
  }

  Future<void> _loadMoreNotices() async {
    final body = state.notices;
    if (body is! PagedLoaded<SystemNotice> || body.loadingMore || body.nextCursor == null) return;
    final generation = _noticesGeneration;
    state = state.copyWith(notices: body.copyWith(loadingMore: true));
    PagedLoaded<SystemNotice> next;
    try {
      final page = await _repo.notices(cursor: body.nextCursor);
      next = PagedLoaded(items: [...body.items, ...page.items], nextCursor: page.nextCursor);
    } on AppFailure {
      next = body;
    }
    if (!ref.mounted || generation != _noticesGeneration) return;
    state = state.copyWith(notices: next);
  }

  // ---------------------------------------------------------------- requests (host)

  Future<void> loadRequests({bool keepList = false}) async {
    if (!host) return;
    final session = _sessionGeneration;
    final generation = ++_requestsGeneration;
    final before = state.requests;
    final keep = keepList && state.requests is RequestsLoaded;
    if (!keep) state = state.copyWith(requests: const RequestsLoading());
    RequestsBody next;
    try {
      next = RequestsLoaded(await _repo.requests());
    } on AppFailure catch (failure) {
      if (keep) return;
      next = RequestsFailed(failure);
    }
    if (!_current(session) || generation != _requestsGeneration) return;
    if (next is RequestsLoaded && before is RequestsLoaded) {
      final now = state.requests;
      if (now is RequestsLoaded) {
        next = RequestsLoaded(next.requests, busy: now.busy);
      }
    }
    state = state.copyWith(requests: next);
  }

  /// Accepts a request: it leaves Requests and its conversation appears in Chats. Returns the
  /// conversation ID, or null when the server refused.
  Future<String?> accept(ChatRequest request) async {
    if (!_markBusy(request.id)) return null;
    final session = _sessionGeneration;
    try {
      final chatId = await _repo.accept(request.id);
      if (!_current(session)) return null;
      ++_requestsGeneration;
      _remove(request.id);
      unawaited(loadChats(keepList: true));
      return chatId;
    } on AppFailure {
      if (_current(session)) _unmarkBusy(request.id);
      return null;
    }
  }

  /// Declines a request (the sender is not told). False when the server refused.
  Future<bool> decline(ChatRequest request) async {
    if (!_markBusy(request.id)) return false;
    final session = _sessionGeneration;
    try {
      await _repo.decline(request.id);
      if (!_current(session)) return false;
      ++_requestsGeneration;
      _remove(request.id);
      return true;
    } on AppFailure {
      if (_current(session)) _unmarkBusy(request.id);
      return false;
    }
  }

  bool _markBusy(String id) {
    final body = state.requests;
    if (body is! RequestsLoaded || body.busy.contains(id)) return false;
    state = state.copyWith(requests: RequestsLoaded(body.requests, busy: {...body.busy, id}));
    return true;
  }

  void _unmarkBusy(String id) {
    final body = state.requests;
    if (body is! RequestsLoaded) return;
    state = state.copyWith(requests: RequestsLoaded(body.requests, busy: {...body.busy}..remove(id)));
  }

  void _remove(String id) {
    final body = state.requests;
    if (body is! RequestsLoaded) return;
    state = state.copyWith(requests: RequestsLoaded(body.requests.without(id), busy: {...body.busy}..remove(id)));
  }
}

final chatListControllerProvider = NotifierProvider.autoDispose.family<ChatListController, ChatListState, bool>(
  ChatListController.new,
);
