import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// The `/ws` address next to the REST base URL (`architecture.md` §7.4): `https://h/v1` is
/// `wss://h/ws`, `http://10.0.2.2:8080/v1` is `ws://10.0.2.2:8080/ws`.
Uri socketUriFor(String apiBaseUrl) {
  final base = Uri.parse(apiBaseUrl);
  final segments = [...base.pathSegments.where((s) => s.isNotEmpty)];
  if (segments.isNotEmpty && segments.last == 'v1') segments.removeLast();
  return base.replace(scheme: base.scheme == 'https' ? 'wss' : 'ws', pathSegments: [...segments, 'ws']);
}

/// The [ChatThreadEvent] of one server frame, or null for frames the chat does not use
/// (`auth.ok`, `pong`, presence and call events) and for frames that do not parse.
/// Sockets are hints and REST is the source of truth, so a bad frame is dropped, never thrown.
ChatThreadEvent? chatEventOf(Object? frame) {
  try {
    return _threadEvent(Json.of(frame is String ? jsonDecode(frame) : frame));
  } on Object {
    return null;
  }
}

ChatThreadEvent? _threadEvent(Json j) {
  final p = j.obj('payload');
  return switch (j.str('type')) {
    'message.new' => MessageArrived(p.str('chat_id'), ChatMessage.fromJson(p.obj('message'))),
    'message.delivered' => MessageStatusChanged(
      p.str('chat_id'),
      messageId: p.str('message_id'),
      status: MessageStatus.delivered,
    ),
    'message.read' => MessageStatusChanged(
      p.str('chat_id'),
      messageId: p.str('message_id'),
      status: MessageStatus.read,
    ),
    'chat.typing' => PeerTyping(p.str('chat_id'), typing: p.boolean('typing')),
    'chat.changed' => ChatThreadChanged(p.str('chat_id')),
    _ => null,
  };
}

/// [ChatEvents] over the app WebSocket (`architecture.md` §7.4, §12.1). Connects on the first
/// listener and closes when the last one leaves.
///
/// - The access token is the first frame. Only `auth.ok` counts as connected: it resets the
///   backoff and emits [ChatResync], so open threads reload what the gap may have missed. A
///   socket the server closes before `auth.ok` was refused, so the access token is refreshed
///   (over REST, [refreshAccess]) before the next try.
/// - `ping` every [pingEvery]; when nothing arrives for [pongTimeout] the socket is treated as
///   dead (a half-open connection after a network change) and replaced.
/// - Reconnects with exponential backoff and jitter while someone listens, and sends the
///   highest `seq` seen as `last_seq`; a server `resync` also emits [ChatResync].
/// - A failed connect, a failed token read and a bad frame never escape as errors.
class SocketChatEvents implements ChatEvents, ChatTypingEvents {
  SocketChatEvents({
    required this.uri,
    required Future<String?> Function() accessToken,
    Future<void> Function()? refreshAccess,
    WebSocketChannel Function(Uri uri)? connect,
    math.Random? random,
    this.pingEvery = const Duration(seconds: 15),
    Duration? pongTimeout,
    this.minBackoff = const Duration(seconds: 1),
    this.maxBackoff = const Duration(seconds: 30),
  }) : _token = accessToken,
       _refresh = refreshAccess,
       _connect = connect ?? WebSocketChannel.connect,
       _random = random ?? math.Random(),
       pongTimeout = pongTimeout ?? pingEvery * 2 + const Duration(seconds: 5) {
    _controller = StreamController<ChatEvent>.broadcast(onListen: _start, onCancel: _stop);
  }

  final Uri uri;
  final Duration pingEvery;
  final Duration pongTimeout;
  final Duration minBackoff;
  final Duration maxBackoff;
  final Future<String?> Function() _token;
  final Future<void> Function()? _refresh;
  final WebSocketChannel Function(Uri) _connect;
  final math.Random _random;
  late final StreamController<ChatEvent> _controller;

  /// The current attempt. Every start, loss and stop bumps it, so callbacks of an older
  /// socket (and an open still waiting for its token) see they are stale and do nothing.
  int _generation = 0;
  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _ping;
  Timer? _retry;
  int _attempt = 0;
  bool _authed = false;
  bool _opened = false;
  int? _lastSeq;
  final _sinceFrame = Stopwatch();
  final _typingClock = Stopwatch()..start();
  final _typingSentAt = <String, Duration>{};

  @override
  Stream<ChatEvent> get events => _controller.stream;

  /// Typing is an authenticated, disposable hint, never an offline queued message.
  @override
  void typing(String chatId, {required bool typing}) {
    final channel = _channel;
    if (!_authed || channel == null || chatId.isEmpty || !_controller.hasListener) return;
    final now = _typingClock.elapsed;
    final previous = _typingSentAt[chatId];
    if (typing && previous != null && now - previous < const Duration(seconds: 1)) return;
    try {
      channel.sink.add(
        jsonEncode({
          'type': 'chat.typing',
          'payload': {'chat_id': chatId, 'typing': typing},
        }),
      );
      if (typing) {
        // Keep throttle bookkeeping bounded when a session opens many threads.
        if (!_typingSentAt.containsKey(chatId) && _typingSentAt.length >= 100) {
          _typingSentAt.remove(_typingSentAt.keys.first);
        }
        _typingSentAt[chatId] = now;
      } else {
        _typingSentAt.remove(chatId);
      }
    } on Object {
      _lost(_generation);
    }
  }

  void _start() => unawaited(_open());

  void _stop() {
    _generation++;
    _retry?.cancel();
    _retry = null;
    _teardown();
  }

  /// Closes the socket and the stream for good (the provider is disposed).
  Future<void> dispose() async {
    _stop();
    await _controller.close();
  }

  Future<void> _open() async {
    final generation = ++_generation;
    _retry?.cancel();
    _retry = null;
    _teardown();
    String? token;
    try {
      token = await _token();
    } on Object {
      // Secure storage could not be read: try again later.
      if (generation == _generation) _lost(generation);
      return;
    }
    // Signed out, nobody listens any more, or a newer open took over: no socket.
    if (generation != _generation || token == null || !_controller.hasListener) return;
    final WebSocketChannel channel;
    try {
      channel = _connect(uri);
    } on Object {
      _lost(generation);
      return;
    }
    _channel = channel;
    _authed = false;
    _opened = false;
    _sub = channel.stream.listen(
      (frame) => _onFrame(generation, frame),
      onError: (Object _) => _lost(generation),
      onDone: () => _lost(generation),
      cancelOnError: true,
    );
    try {
      // A failed connect completes `ready` with the error; waiting here keeps it handled.
      await channel.ready;
    } on Object {
      _lost(generation);
      return;
    }
    if (generation != _generation) return;
    _opened = true;
    _sinceFrame
      ..reset()
      ..start();
    channel.sink.add(jsonEncode({'type': 'auth', 'token': token, 'last_seq': ?_lastSeq}));
    _ping = Timer.periodic(pingEvery, (_) {
      if (generation != _generation) return;
      if (_sinceFrame.elapsed > pongTimeout) {
        _lost(generation);
      } else {
        channel.sink.add(jsonEncode({'type': 'ping'}));
      }
    });
  }

  void _onFrame(int generation, Object? frame) {
    if (generation != _generation) return;
    _sinceFrame
      ..reset()
      ..start();
    final Json j;
    try {
      j = Json.of(frame is String ? jsonDecode(frame) : frame);
    } on Object {
      return;
    }
    final seq = j.raw['seq'];
    if (seq is int && seq > (_lastSeq ?? -1)) _lastSeq = seq;
    switch (j.raw['type']) {
      case 'auth.ok':
        _authed = true;
        _attempt = 0;
        _emit(const ChatResync());
      case 'wallet.updated':
        _emit(const WalletUpdated());
      case 'resync':
        _emit(const ChatResync());
      default:
        final ChatThreadEvent? event;
        try {
          event = _threadEvent(j);
        } on Object {
          return;
        }
        if (event != null) _emit(event);
    }
  }

  void _emit(ChatEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  /// The socket is gone (error, close, dead) or could not be opened: reconnect while someone
  /// listens. A socket that opened but closed before `auth.ok` was refused: refresh first.
  void _lost(int generation) {
    if (generation != _generation) return;
    final refused = _opened && !_authed;
    _generation++;
    _teardown();
    if (!_controller.hasListener) return;
    final step = minBackoff.inMilliseconds << math.min(_attempt, 10);
    final cap = math.min(step, maxBackoff.inMilliseconds);
    _attempt++;
    // Half to all of the step: phones that lost the same gateway do not come back in step.
    final wait = Duration(milliseconds: cap ~/ 2 + _random.nextInt(cap - cap ~/ 2 + 1));
    final next = _generation;
    _retry = Timer(wait, () async {
      if (next != _generation || !_controller.hasListener) return;
      final refresh = _refresh;
      if (refused && refresh != null) {
        try {
          await refresh();
        } on Object {
          // The next answer of the socket decides again.
        }
        if (next != _generation || !_controller.hasListener) return;
      }
      unawaited(_open());
    });
  }

  void _teardown() {
    _authed = false;
    _typingSentAt.clear();
    _ping?.cancel();
    _ping = null;
    _sinceFrame.stop();
    unawaited(_sub?.cancel());
    _sub = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) unawaited(channel.sink.close().then<void>((_) {}, onError: (Object _) {}));
  }
}

final socketChatEventsProvider = Provider<ChatEvents>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const NoChatEvents();
  final env = ref.watch(appEnvironmentProvider);
  if (!env.isConfigured || ref.watch(onlineProvider).value == false) return const NoChatEvents();
  final store = ref.watch(secureStoreProvider);
  final events = SocketChatEvents(
    uri: socketUriFor(env.apiBaseUrl),
    accessToken: () async => (await store.readTokens())?.accessToken,
    // A REST call through the API client: on a 401 its single shared refresh renews the token
    // pair, so the socket never refreshes on its own (a second refresh would reuse the token).
    refreshAccess: () async {
      await ref.read(dioProvider).get<Object?>('/auth/session');
    },
  );
  ref.onDispose(() => unawaited(events.dispose()));
  return events;
});
