import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/storage/token_pair.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Keychain / Keystore backed values: the token pair and the device id.
///
/// Storage errors never escape as platform exceptions (review M-04):
/// - a failed read wipes the keys and reports "signed out" (null), since unreadable tokens
///   (a restored backup, a reset Keystore) can never become readable again;
/// - a failed write throws [StorageFailure], which screens handle like any request failure.
///
/// The tokens are cached in memory, so requests do not cross the platform channel twice
/// each (review L-11).
class SecureStore {
  SecureStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _access = 'dilki.access_token';
  static const _refresh = 'dilki.refresh_token';
  static const _device = 'dilki.device_id';

  /// shared_preferences flag: set once this install has run. Unlike the Keychain, app
  /// preferences are removed with the app.
  static const installMarkerKey = 'dilki.install_marker';

  String? _deviceId;
  TokenPair? _tokens;
  bool _tokensLoaded = false;

  Future<TokenPair?> readTokens() async {
    if (_tokensLoaded) return _tokens;
    try {
      final access = await _storage.read(key: _access);
      final refresh = await _storage.read(key: _refresh);
      _tokens = access == null || refresh == null ? null : TokenPair(accessToken: access, refreshToken: refresh);
    } on Exception {
      await _wipeTokens();
      _tokens = null;
    }
    _tokensLoaded = true;
    return _tokens;
  }

  Future<void> writeTokens(TokenPair tokens) async {
    try {
      await _storage.write(key: _access, value: tokens.accessToken);
      await _storage.write(key: _refresh, value: tokens.refreshToken);
    } on Exception catch (e) {
      await _wipeTokens();
      throw StorageFailure('write tokens: ${e.runtimeType}');
    }
    _tokens = tokens;
    _tokensLoaded = true;
  }

  Future<void> clearTokens() async {
    _tokens = null;
    _tokensLoaded = true;
    await _wipeTokens();
  }

  Future<void> _wipeTokens() async {
    try {
      await _storage.delete(key: _access);
      await _storage.delete(key: _refresh);
    } on Exception {
      // Nothing more to do: the memory cache already says "signed out".
    }
  }

  /// A random id for this install, sent as `X-Device-Id`. Decision (review M-06): it lives
  /// as long as the install, like the tokens, and is cleared by [clearIfNewInstall]. If the
  /// store cannot be read or written, this run uses an id kept in memory only.
  Future<String> deviceId() async {
    if (_deviceId != null) return _deviceId!;
    String? id;
    try {
      id = await _storage.read(key: _device);
    } on Exception {
      id = null;
    }
    if (id == null) {
      id = const Uuid().v4();
      try {
        await _storage.write(key: _device, value: id);
      } on Exception {
        // Kept in memory for this run.
      }
    }
    return _deviceId = id;
  }

  /// iOS keeps Keychain items after the app is deleted, so a reinstall would bring back the
  /// old session and device id without the user signing in (review M-06). On the first run
  /// of an install (no preferences flag yet) this deletes them, then sets the flag.
  Future<void> clearIfNewInstall(SharedPreferencesAsync prefs) async {
    try {
      if (await prefs.getBool(installMarkerKey) ?? false) return;
      await _wipeTokens();
      try {
        await _storage.delete(key: _device);
      } on Exception {
        // Unreadable anyway.
      }
      _tokens = null;
      _tokensLoaded = true;
      _deviceId = null;
      await prefs.setBool(installMarkerKey, true);
    } on Exception {
      // Preferences unavailable: try again on the next launch.
    }
  }
}
