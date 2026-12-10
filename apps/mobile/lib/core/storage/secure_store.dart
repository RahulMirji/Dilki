import 'dart:async';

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
  SecureStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device));

  final FlutterSecureStorage _storage;

  static const _access = 'dilki.access_token';
  static const _refresh = 'dilki.refresh_token';
  static const _device = 'dilki.device_id';
  static const _financialPrefix = 'dilki.financial.';
  static final _financialKey = RegExp(
    r'^(?:payout|payout-method)\.[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
  );

  /// shared_preferences flag: set once this install has run. Unlike the Keychain, app
  /// preferences are removed with the app.
  static const installMarkerKey = 'dilki.install_marker';

  String? _deviceId;
  TokenPair? _tokens;
  bool _tokensLoaded = false;
  int _tokenRevision = 0;
  Future<void> _writes = Future.value();

  /// Changes synchronously when sign-in, rotation or sign-out starts.
  int get tokenRevision => _tokenRevision;

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _writes.then((_) => operation());
    _writes = result.then<void>((_) {}, onError: (Object error, StackTrace stack) {});
    return result;
  }

  Future<TokenPair?> readTokens() => _serialize(() async {
    if (_tokensLoaded) return _tokens;
    final revision = _tokenRevision;
    try {
      final access = await _storage.read(key: _access);
      final refresh = await _storage.read(key: _refresh);
      if (revision != _tokenRevision) return _tokens;
      _tokens = access == null || refresh == null ? null : TokenPair(accessToken: access, refreshToken: refresh);
    } on Exception {
      if (revision != _tokenRevision) return _tokens;
      ++_tokenRevision;
      _tokens = null;
      await _wipeTokens();
    }
    _tokensLoaded = true;
    return _tokens;
  });

  Future<void> writeTokens(TokenPair tokens) {
    final revision = ++_tokenRevision;
    return _serialize(() async {
      if (revision != _tokenRevision) return;
      await _writeTokens(tokens, revision);
    });
  }

  Future<void> _writeTokens(TokenPair tokens, int revision) async {
    try {
      await _storage.write(key: _access, value: tokens.accessToken);
      await _storage.write(key: _refresh, value: tokens.refreshToken);
    } on Exception catch (e) {
      await _wipeTokens();
      _tokens = null;
      _tokensLoaded = true;
      throw StorageFailure('write tokens: ${e.runtimeType}');
    }
    if (revision != _tokenRevision) return;
    _tokens = tokens;
    _tokensLoaded = true;
  }

  Future<bool> replaceTokensIfCurrent(String refreshToken, int revision, TokenPair tokens) => _serialize(() async {
    if (revision != _tokenRevision || _tokens?.refreshToken != refreshToken) return false;
    final nextRevision = ++_tokenRevision;
    await _writeTokens(tokens, nextRevision);
    return nextRevision == _tokenRevision;
  });

  Future<bool> clearTokensIfCurrent(String refreshToken, int revision) => _serialize(() async {
    if (revision != _tokenRevision || _tokens?.refreshToken != refreshToken) return false;
    final nextRevision = ++_tokenRevision;
    _tokens = null;
    _tokensLoaded = true;
    await _wipeTokens();
    return nextRevision == _tokenRevision;
  });

  Future<void> clearTokens() {
    ++_tokenRevision;
    _tokens = null;
    _tokensLoaded = true;
    return _serialize(_wipeTokens);
  }

  Future<void> _wipeTokens() async {
    try {
      await _storage.delete(key: _access);
      await _storage.delete(key: _refresh);
    } on Exception {
      // Nothing more to do: the memory cache already says "signed out".
    }
    try {
      // Financial recovery metadata survives session retirement until its outcome is resolved.
      for (final key
          in (await _storage.readAll()).keys
              .where((key) => key.startsWith('dilki.report.') || key.startsWith('dilki.chat.'))
              .toList()) {
        await _storage.delete(key: key);
      }
    } on Exception {
      // Account-scoped keys cannot be read by the next account even if cleanup fails.
    }
  }

  /// Encrypted inbox copies share the token lifecycle and serialized logout cleanup.
  Future<String?> readChatCopy(String account) => _serialize(() async {
    try {
      return await _storage.read(key: 'dilki.chat.inbox.$account');
    } on Exception catch (e) {
      throw StorageFailure('read chat cache: ${e.runtimeType}');
    }
  });

  Future<void> writeChatCopy(String account, String value, {required int expectedRevision}) => _serialize(() async {
    if (expectedRevision != _tokenRevision) throw const StorageFailure('chat session changed');
    try {
      await _storage.write(key: 'dilki.chat.inbox.$account', value: value);
    } on Exception catch (e) {
      throw StorageFailure('write chat cache: ${e.runtimeType}');
    }
  });

  /// Sensitive report attempts use the existing Keychain/Keystore, never plain preferences.
  Future<String?> readReportAttempt(String key, {required int expectedRevision}) => _serialize(() async {
    if (expectedRevision != _tokenRevision) throw const StorageFailure('report session changed');
    try {
      return await _storage.read(key: 'dilki.report.$key');
    } on Exception catch (e) {
      throw StorageFailure('read report attempt: ${e.runtimeType}');
    }
  });

  Future<void> writeReportAttempt(String key, String? value, {required int expectedRevision}) => _serialize(() async {
    if (expectedRevision != _tokenRevision) throw const StorageFailure('report session changed');
    try {
      if (value == null) {
        await _storage.delete(key: 'dilki.report.$key');
      } else {
        await _storage.write(key: 'dilki.report.$key', value: value);
      }
    } on Exception catch (e) {
      throw StorageFailure('write report attempt: ${e.runtimeType}');
    }
  });

  void _financialSession(String key, int expectedRevision) {
    if (expectedRevision != _tokenRevision) throw const StorageFailure('financial session changed');
    if (!_financialKey.hasMatch(key)) throw const StorageFailure('invalid financial attempt key');
  }

  /// Account-scoped recovery metadata only: never PAN, bank details, OTP codes or proof tokens.
  /// Unlike report/chat drafts, unresolved financial operations must survive logout and relogin.
  Future<String?> readFinancialAttempt(String key, {required int expectedRevision}) => _serialize(() async {
    _financialSession(key, expectedRevision);
    try {
      final value = await _storage.read(key: '$_financialPrefix$key');
      _financialSession(key, expectedRevision);
      return value;
    } on Exception catch (error) {
      throw StorageFailure('read financial attempt: ${error.runtimeType}');
    }
  });

  Future<void> writeFinancialAttempt(String key, String? value, {required int expectedRevision}) =>
      _serialize(() async {
        _financialSession(key, expectedRevision);
        try {
          if (value == null) {
            await _storage.delete(key: '$_financialPrefix$key');
          } else {
            await _storage.write(key: '$_financialPrefix$key', value: value);
          }
          _financialSession(key, expectedRevision);
        } on Exception catch (error) {
          throw StorageFailure('write financial attempt: ${error.runtimeType}');
        }
      });

  Future<void> _wipeFinancialAttempts() async {
    final keys = (await _storage.readAll()).keys.where((key) => key.startsWith(_financialPrefix)).toList();
    for (final key in keys) {
      await _storage.delete(key: key);
    }
  }

  /// Explicit account-data reset only; ordinary sign-out must retain unknown financial outcomes.
  Future<void> clearFinancialAttempts({required int expectedRevision}) => _serialize(() async {
    if (expectedRevision != _tokenRevision) throw const StorageFailure('financial session changed');
    final revision = ++_tokenRevision;
    try {
      await _wipeFinancialAttempts();
      if (revision != _tokenRevision) throw const StorageFailure('financial session changed');
    } on Exception catch (error) {
      throw StorageFailure('clear financial attempts: ${error.runtimeType}');
    }
  });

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
  Future<void> clearIfNewInstall(SharedPreferencesAsync prefs) => _serialize(() async {
    try {
      if (await prefs.getBool(installMarkerKey) ?? false) return;
      ++_tokenRevision;
      _tokens = null;
      _tokensLoaded = true;
      _deviceId = null;
      await _wipeTokens();
      await _wipeFinancialAttempts();
      try {
        await _storage.delete(key: _device);
      } on Exception {
        // Unreadable anyway.
      }
      await prefs.setBool(installMarkerKey, true);
    } on Exception {
      // Preferences unavailable: try again on the next launch.
    }
  });
}
