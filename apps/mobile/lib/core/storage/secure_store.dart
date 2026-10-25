import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frndu_mobile/core/storage/token_pair.dart';
import 'package:uuid/uuid.dart';

/// Keychain / Keystore backed values: the token pair and the device id.
class SecureStore {
  SecureStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _access = 'frndu.access_token';
  static const _refresh = 'frndu.refresh_token';
  static const _device = 'frndu.device_id';

  String? _deviceId;

  Future<TokenPair?> readTokens() async {
    final access = await _storage.read(key: _access);
    final refresh = await _storage.read(key: _refresh);
    if (access == null || refresh == null) return null;
    return TokenPair(accessToken: access, refreshToken: refresh);
  }

  Future<void> writeTokens(TokenPair tokens) async {
    await _storage.write(key: _access, value: tokens.accessToken);
    await _storage.write(key: _refresh, value: tokens.refreshToken);
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }

  /// A random id for this install, sent as `X-Device-Id`.
  Future<String> deviceId() async {
    if (_deviceId != null) return _deviceId!;
    var id = await _storage.read(key: _device);
    if (id == null) {
      id = const Uuid().v4();
      await _storage.write(key: _device, value: id);
    }
    return _deviceId = id;
  }
}
