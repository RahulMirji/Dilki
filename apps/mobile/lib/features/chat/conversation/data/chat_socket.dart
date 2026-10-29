import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// The `/ws` address next to the REST base URL (`architecture.md` §7.4): `https://h/v1` is
/// `wss://h/ws`, `http://10.0.2.2:8080/v1` is `ws://10.0.2.2:8080/ws`.
Uri socketUriFor(String apiBaseUrl) {
  final base = Uri.parse(apiBaseUrl);
  final segments = [...base.pathSegments.where((s) => s.isNotEmpty)];
  if (segments.isNotEmpty && segments.last == 'v1') segments.removeLast();
  return base.replace(scheme: base.scheme == 'https' ? 'wss' : 'ws', pathSegments: [...segments, 'ws']);
}

/// The [ChatEvent] of one server frame, or null for frames the chat does not use
/// (`auth.ok`, `pong`, presence and call events) and for frames that do not parse.
/// Sockets are hints and REST is the source of truth, so a bad frame is dropped, never thrown.
ChatEvent? chatEventOf(Object? frame) {
  try {
    final j = Json.of(frame is String ? jsonDecode(frame) : frame);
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
      _ => null,
    };
  } on Object {
    return null;
  }
}

/// [ChatEvents] over the app WebSocket. Connects on the first listener, sends the access token
/// as the first frame, pings every 15 s and reconnects with backoff while someone listens.
/// Closes when the last listener leaves.
class SocketChatEvents implements ChatEvents {
  SocketChatEvents({
    required this.uri,
    required Future<String?> Function() accessToken,
    WebSocketChannel Function(Uri uri)? connect,
  }) : _token = accessToken,
       _connect = connect ?? WebSocketChannel.connect {
    _controller = StreamController<ChatEvent>.broadcast(onListen: _open, onCancel: _close);
  }

  final Uri uri;
  final Future<String?> Function() _token;
  final WebSocketChannel Function(Uri) _connect;
  late final StreamController<ChatEvent> _controller;

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _ping;
  Timer? _retry;
  int _attempt = 0;

  static const pingEvery = Duration(seconds: 15);

  @override
  Stream<ChatEvent> get events => _controller.stream;

  Future<void> _open() async {
    _retry?.cancel();
    final token = await _token();
    // Signed out, or nobody listens any more: no socket.
    if (token == null || !_controller.hasListener) return;
    final channel = _connect(uri);
    _channel = channel;
    _sub = channel.stream.listen(
      (frame) {
        _attempt = 0;
        final event = chatEventOf(frame);
        if (event != null && !_controller.isClosed) _controller.add(event);
      },
      onError: (_) => _reconnect(),
      onDone: _reconnect,
    );
    channel.sink.add(jsonEncode({'type': 'auth', 'token': token}));
    _ping = Timer.periodic(pingEvery, (_) => channel.sink.add(jsonEncode({'type': 'ping'})));
  }

  void _reconnect() {
    _teardown();
    if (!_controller.hasListener) return;
    // 1 s, 2 s, 4 s ... up to 30 s; the thread reloads over REST when it opens again anyway.
    final seconds = 1 << (_attempt < 5 ? _attempt : 5);
    _attempt++;
    _retry = Timer(Duration(seconds: seconds > 30 ? 30 : seconds), () => unawaited(_open()));
  }

  void _teardown() {
    _ping?.cancel();
    _ping = null;
    unawaited(_sub?.cancel());
    _sub = null;
    unawaited(_channel?.sink.close());
    _channel = null;
  }

  void _close() {
    _retry?.cancel();
    _teardown();
  }
}

final socketChatEventsProvider = Provider<ChatEvents>((ref) {
  final env = ref.watch(appEnvironmentProvider);
  final store = ref.watch(secureStoreProvider);
  return SocketChatEvents(
    uri: socketUriFor(env.apiBaseUrl),
    accessToken: () async => (await store.readTokens())?.accessToken,
  );
});
