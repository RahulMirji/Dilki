import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The authenticated account UUID; never substitute a host ID or a public display identifier.
final chatAccountProvider = Provider<String?>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return null;
  final direct = session.raw['account_id'] ?? session.raw['id'];
  if (direct is String) return direct;
  final user = session.raw['user'];
  if (user is Map && user['id'] is String) return user['id'] as String;
  return null;
});

/// One encrypted store per signed-in account lifecycle. The guard fences writes synchronously on logout.
class _AfterCleanupStorage implements ChatLocalStorage {
  _AfterCleanupStorage(this.ready);
  final Future<void> ready;
  final storage = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );
  @override
  Future<String?> read(String key) async {
    await ready;
    return storage.read(key: key);
  }

  @override
  Future<void> write(String key, String value) async {
    await ready;
    await storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) async {
    await ready;
    await storage.delete(key: key);
  }
}

class _StoreLifecycle {
  Future<void> cleanup = Future.value();
  void retire(ChatLocalStore store, String account) {
    cleanup = store.clearAccount(account).catchError((Object _) {});
  }
}

final _lifecycleProvider = Provider<_StoreLifecycle>((ref) => _StoreLifecycle());
final chatLocalStoreProvider = Provider<ChatLocalStore>((ref) {
  final account = ref.watch(chatAccountProvider);
  final lifecycle = ref.read(_lifecycleProvider);
  final store = ChatLocalStore(storage: _AfterCleanupStorage(lifecycle.cleanup));
  ref.onDispose(() {
    if (account != null) lifecycle.retire(store, account);
  });
  return store;
});

final chatStorageGuardProvider = Provider<void>((ref) {
  ref.watch(chatLocalStoreProvider);
});
