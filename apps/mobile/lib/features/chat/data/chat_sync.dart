import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A session owns delivery acknowledgments and bounded retries, even outside the Messages tab.
final chatSyncProvider = Provider<void>((ref) {
  final account = ref.watch(chatAccountProvider);
  if (account == null) return;
  final store = ref.watch(chatLocalStoreProvider), repo = ref.watch(conversationRepositoryProvider);
  var alive = true, running = false;
  final attempts = <String, int>{}, nextTry = <String, DateTime>{}, stopped = <String>{};
  Future<void> flush() async {
    if (!alive || running || !(ref.read(onlineProvider).value ?? true)) return;
    running = true;
    try {
      for (final item in await store.pending(account, includeStopped: false)) {
        if (!alive || !(ref.read(onlineProvider).value ?? true)) break;
        final key = item.clientMsgId;
        if (stopped.contains(key) || (nextTry[key]?.isAfter(DateTime.now()) ?? false)) continue;
        try {
          if (repo is PricedConversationRepository) {
            await (repo as PricedConversationRepository).sendQuoted(
              item.chatId,
              clientMsgId: key,
              text: item.text,
              pricingVersion: item.pricingVersion,
            );
          } else {
            await repo.send(item.chatId, clientMsgId: key, text: item.text);
          }
          if (!alive) break;
          await store.removePending(account, item.chatId, key);
          attempts.remove(key);
          nextTry.remove(key);
        } on AppFailure catch (error) {
          final count = (attempts[key] ?? 0) + 1;
          attempts[key] = count;
          if (error is ApiFailure && error.status != 401 && error.status != 429 && (error.status ?? 500) < 500) {
            await store.stopPending(account, item.chatId, key);
            stopped.add(key);
          } else if (count >= 5) {
            stopped.add(key);
          } else {
            nextTry[key] = DateTime.now().add(Duration(seconds: 5 * (1 << count)));
          }
        }
      }
    } on Object {
      /* Keep persisted attempts when storage or connectivity is unavailable. */
    } finally {
      running = false;
    }
  }

  final sub = ref.watch(chatEventsProvider).events.listen((event) {
    if (!alive) return;
    if (event is ChatResync) {
      attempts.clear();
      stopped.clear();
      nextTry.clear();
      unawaited(flush());
    }
    if (event is MessageArrived &&
        !event.message.fromMe &&
        event.message.id != null &&
        repo is ChatLifecycleRepository) {
      unawaited(
        (repo as ChatLifecycleRepository)
            .acknowledge(event.chatId, event.message.id!, read: false)
            .catchError((Object _) {}),
      );
    }
  });
  ref.listen(onlineProvider, (_, next) {
    if (next.value == true) unawaited(flush());
  });
  final timer = Timer.periodic(const Duration(seconds: 20), (_) => unawaited(flush()));
  ref.onDispose(() {
    alive = false;
    timer.cancel();
    unawaited(sub.cancel());
  });
  unawaited(Future.microtask(flush));
});
