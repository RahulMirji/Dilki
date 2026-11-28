import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Applies a server transition only while the request still belongs to the same session.
class SessionReply {
  SessionReply(this._read, this._write);
  final SessionInfo? Function() _read;
  final void Function(SessionInfo) _write;
  SessionInfo? capture() => _read();
  void apply(Object? body, SessionInfo? expected) {
    if (expected == null || !identical(_read(), expected)) return;
    final session = Json.of(body).objOrNull('session');
    if (session != null) _write(SessionInfo.fromJson(session));
  }
}

final sessionReplyProvider = Provider<SessionReply>(
  (ref) => SessionReply(() => ref.read(sessionProvider), (session) {
    if (ref.mounted) ref.read(sessionProvider.notifier).set(session);
  }),
);
