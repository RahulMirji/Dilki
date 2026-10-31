import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/chat/conversation/data/chat_socket.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_models.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// A local WebSocket server; [onSocket] decides what each connection does.
class _Server {
  _Server._(this._http);

  final HttpServer _http;
  final sockets = <WebSocket>[];
  final frames = <Map<String, Object?>>[];
  var open = 0;

  static Future<_Server> start(Future<void> Function(_Server s, WebSocket ws) onSocket) async {
    final s = _Server._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    s._http.listen((req) async {
      final ws = await WebSocketTransformer.upgrade(req);
      s.sockets.add(ws);
      s.open++;
      unawaited(ws.done.then((_) => s.open--));
      await onSocket(s, ws);
    });
    addTearDown(() => s._http.close(force: true));
    return s;
  }

  Uri get uri => Uri.parse('ws://127.0.0.1:${_http.port}/ws');

  /// Answers auth with auth.ok and ping with pong, and records every frame.
  static Future<void> friendly(_Server s, WebSocket ws) async {
    ws.listen((data) {
      final f = (jsonDecode(data as String) as Map).cast<String, Object?>();
      s.frames.add(f);
      if (f['type'] == 'auth') ws.add(jsonEncode({'type': 'auth.ok', 'seq': 1, 'payload': <String, Object?>{}}));
      if (f['type'] == 'ping') ws.add(jsonEncode({'type': 'pong', 'payload': <String, Object?>{}}));
    });
  }
}

SocketChatEvents _events(
  Uri uri, {
  Future<String?> Function()? token,
  Future<void> Function()? refresh,
  Duration pingEvery = const Duration(seconds: 15),
  Duration? pongTimeout,
}) => SocketChatEvents(
  uri: uri,
  accessToken: token ?? () async => 'access',
  refreshAccess: refresh,
  pingEvery: pingEvery,
  pongTimeout: pongTimeout,
  minBackoff: const Duration(milliseconds: 40),
  maxBackoff: const Duration(milliseconds: 160),
);

Future<void> _until(bool Function() done, {Duration max = const Duration(seconds: 3)}) async {
  final end = DateTime.now().add(max);
  while (!done() && DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  test('socketUriFor puts /ws next to /v1', () {
    expect(socketUriFor('https://api.frndu.app/v1').toString(), 'wss://api.frndu.app/ws');
    expect(socketUriFor('http://10.0.2.2:8080/v1/').toString(), 'ws://10.0.2.2:8080/ws');
  });

  test('a refused connection is retried and never escapes as an uncaught error', () async {
    final uncaught = <Object>[];
    var connects = 0;
    await runZonedGuarded(() async {
      final events = SocketChatEvents(
        uri: Uri.parse('ws://127.0.0.1:1/ws'),
        accessToken: () async => 'access',
        connect: (uri) {
          connects++;
          return WebSocketChannel.connect(uri);
        },
        minBackoff: const Duration(milliseconds: 20),
        maxBackoff: const Duration(milliseconds: 40),
      );
      final sub = events.events.listen((_) {});
      await _until(() => connects >= 3);
      await sub.cancel();
      await events.dispose();
    }, (e, _) => uncaught.add(e));
    expect(uncaught, isEmpty);
    expect(connects, greaterThanOrEqualTo(3));
  });

  test('auth goes first, auth.ok is a resync, and the thread events follow', () async {
    final server = await _Server.start((s, ws) async {
      await _Server.friendly(s, ws);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      ws.add(
        jsonEncode({
          'type': 'message.read',
          'seq': 2,
          'payload': {'chat_id': 'C-1', 'message_id': 'M-1'},
        }),
      );
    });
    final events = _events(server.uri);
    addTearDown(events.dispose);
    final got = <ChatEvent>[];
    final sub = events.events.listen(got.add);
    await _until(() => got.length >= 2);
    await sub.cancel();
    expect(server.frames.first, {'type': 'auth', 'token': 'access'});
    expect(got.first, isA<ChatResync>());
    expect(got[1], isA<MessageStatusChanged>().having((e) => e.status, 'status', MessageStatus.read));
  });

  test('listening again while the token is read opens one socket, and the last leave closes it', () async {
    final server = await _Server.start(_Server.friendly);
    final events = _events(
      server.uri,
      token: () => Future<String?>.delayed(const Duration(milliseconds: 50), () => 'access'),
    );
    addTearDown(events.dispose);
    final a = events.events.listen((_) {});
    await a.cancel();
    final b = events.events.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(server.sockets.length, 1);
    await b.cancel();
    await _until(() => server.open == 0);
    expect(server.open, 0);
  });

  test('a socket closed before auth.ok refreshes the token and backs off', () async {
    final tokens = <String>[];
    final server = await _Server.start((s, ws) async {
      ws.listen((data) {
        final f = (jsonDecode(data as String) as Map).cast<String, Object?>();
        tokens.add(f['token']! as String);
        // An error frame first, then the close: the old client reset its backoff on any frame.
        ws.add(jsonEncode({'type': 'auth.error', 'payload': <String, Object?>{}}));
        unawaited(ws.close(4401, 'token expired'));
      });
    });
    var refreshes = 0;
    var token = 'expired';
    final events = _events(
      server.uri,
      token: () async => token,
      refresh: () async {
        refreshes++;
        token = 'fresh-$refreshes';
      },
    );
    addTearDown(events.dispose);
    final sub = events.events.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 900));
    await sub.cancel();
    expect(tokens.first, 'expired');
    expect(tokens[1], 'fresh-1', reason: 'the token is refreshed before the next try');
    // One refresh before each retry; the last close can land as the window ends, before its
    // refresh runs, so the count may trail by one.
    expect(refreshes, inInclusiveRange(tokens.length - 2, tokens.length - 1));
    // 40, 80, 160, 160 ... ms (at least half of each): about 7 tries in 0.9 s, not one per frame.
    expect(tokens.length, lessThanOrEqualTo(9));
  });

  test('after a drop it reconnects with last_seq, and the new auth.ok is a resync', () async {
    final server = await _Server.start((s, ws) async {
      await _Server.friendly(s, ws);
      if (s.sockets.length == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await ws.close();
      }
    });
    final events = _events(server.uri);
    addTearDown(events.dispose);
    final resyncs = <ChatEvent>[];
    final sub = events.events.listen((e) => e is ChatResync ? resyncs.add(e) : null);
    await _until(() => resyncs.length >= 2);
    await sub.cancel();
    final auths = server.frames.where((f) => f['type'] == 'auth').toList();
    expect(auths.length, 2);
    expect(auths[1]['last_seq'], 1);
    expect(resyncs.length, 2);
  });

  test('a server resync frame is a resync', () async {
    final server = await _Server.start((s, ws) async {
      await _Server.friendly(s, ws);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      ws.add(jsonEncode({'type': 'resync', 'payload': <String, Object?>{}}));
    });
    final events = _events(server.uri);
    addTearDown(events.dispose);
    var resyncs = 0;
    final sub = events.events.listen((e) => e is ChatResync ? resyncs++ : null);
    await _until(() => resyncs >= 2);
    await sub.cancel();
    expect(resyncs, 2);
  });

  test('a socket that stops answering pings is replaced', () async {
    final server = await _Server.start((s, ws) async {
      // auth.ok, then silence: pings get no pong (a half-open connection).
      ws.listen((data) {
        final f = (jsonDecode(data as String) as Map).cast<String, Object?>();
        if (f['type'] == 'auth') ws.add(jsonEncode({'type': 'auth.ok', 'payload': <String, Object?>{}}));
      });
    });
    final events = _events(
      server.uri,
      pingEvery: const Duration(milliseconds: 40),
      pongTimeout: const Duration(milliseconds: 100),
    );
    addTearDown(events.dispose);
    final sub = events.events.listen((_) {});
    await _until(() => server.sockets.length >= 2);
    await sub.cancel();
    expect(server.sockets.length, greaterThanOrEqualTo(2));
  });

  test('frames it cannot read are dropped', () {
    expect(chatEventOf('not json'), isNull);
    expect(chatEventOf(jsonEncode({'type': 'message.new', 'payload': <String, Object?>{}})), isNull);
    expect(chatEventOf(jsonEncode({'type': 'presence.update', 'payload': <String, Object?>{}})), isNull);
  });
}
