import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/core/storage/token_pair.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _accountA = '11111111-1111-4111-8111-111111111111';
const _accountB = '22222222-2222-4222-8222-222222222222';
const _withdrawA = 'payout.$_accountA';
const _methodA = 'payout-method.$_accountA';
const _withdrawB = 'payout.$_accountB';
const _metadata =
    '{"schema":1,"request_key":"33333333-3333-4333-8333-333333333333","intent_id":"44444444-4444-4444-8444-444444444444"}';
const _pairA = TokenPair(accessToken: 'synthetic-access-a', refreshToken: 'synthetic-refresh-a');
const _pairB = TokenPair(accessToken: 'synthetic-access-b', refreshToken: 'synthetic-refresh-b');
const _secure = FlutterSecureStorage();

/// Uses the plugin's actual in-memory platform, adding controllable channel failures and one read barrier.
class _ControlledStorage extends FlutterSecureStorage {
  String? failReadKey, failWriteKey, failDeleteKey, blockedReadKey;
  final readStarted = Completer<void>();
  final releaseRead = Completer<void>();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == blockedReadKey) {
      if (!readStarted.isCompleted) readStarted.complete();
      await releaseRead.future;
    }
    if (key == failReadKey) throw PlatformException(code: 'synthetic-read-error', message: 'private platform detail');
    return super.read(key: key);
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == failWriteKey) throw PlatformException(code: 'synthetic-write-error', message: 'private platform detail');
    await super.write(key: key, value: value);
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == failDeleteKey) {
      throw PlatformException(code: 'synthetic-delete-error', message: 'private platform detail');
    }
    await super.delete(key: key);
  }
}

Future<void> _save(SecureStore store, String key, [String value = _metadata]) =>
    store.writeFinancialAttempt(key, value, expectedRevision: store.tokenRevision);
Future<String?> _read(SecureStore store, String key) =>
    store.readFinancialAttempt(key, expectedRevision: store.tokenRevision);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  });

  test('logout and same-account relogin retain both financial attempts while report/chat drafts are removed', () async {
    final store = SecureStore();
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    await _save(store, _methodA, 'method-metadata');
    await store.writeReportAttempt('report-a', 'report', expectedRevision: store.tokenRevision);
    await store.writeChatCopy(_accountA, 'chat', expectedRevision: store.tokenRevision);
    await store.clearTokens();
    expect(await store.readTokens(), isNull);
    final persisted = await _secure.readAll();
    expect(persisted['dilki.financial.$_withdrawA'], _metadata);
    expect(persisted['dilki.financial.$_methodA'], 'method-metadata');
    expect(persisted.keys.any((key) => key.startsWith('dilki.report.') || key.startsWith('dilki.chat.')), isFalse);
    final relaunched = SecureStore();
    await relaunched.writeTokens(_pairA);
    expect(await _read(relaunched, _withdrawA), _metadata);
    expect(await _read(relaunched, _methodA), 'method-metadata');
    expect(await _secure.read(key: 'dilki.report.$_withdrawA'), isNull);
  });

  test('another signed-in account gets its own recovery key without overwriting the prior account', () async {
    final store = SecureStore();
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA, 'account-a-metadata');
    await store.clearTokens();
    await store.writeTokens(_pairB);
    expect(await _read(store, _withdrawB), isNull);
    await _save(store, _withdrawB, 'account-b-metadata');
    await store.clearTokens();
    await store.writeTokens(_pairA);
    expect(await _read(store, _withdrawA), 'account-a-metadata');
    expect(await _secure.read(key: 'dilki.financial.$_withdrawB'), 'account-b-metadata');
    await store.writeFinancialAttempt(_withdrawA, null, expectedRevision: store.tokenRevision);
    expect(await _read(store, _withdrawA), isNull);
    expect(await _secure.read(key: 'dilki.financial.$_withdrawB'), 'account-b-metadata');
  });

  test('rejected refresh clears tokens and retains unresolved financial metadata', () async {
    final store = SecureStore();
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    expect(await store.clearTokensIfCurrent(_pairA.refreshToken, store.tokenRevision), isTrue);
    expect(await store.readTokens(), isNull);
    expect(await _read(store, _withdrawA), _metadata);
  });

  test('failed token rotation wipes credentials while keeping the financial claim', () async {
    final storage = _ControlledStorage(), store = SecureStore(storage);
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    storage.failWriteKey = 'dilki.refresh_token';
    await expectLater(
      store.replaceTokensIfCurrent(_pairA.refreshToken, store.tokenRevision, _pairB),
      throwsA(isA<StorageFailure>()),
    );
    expect(await store.readTokens(), isNull);
    expect(await _read(store, _withdrawA), _metadata);
    expect(await _secure.read(key: 'dilki.access_token'), isNull);
    expect(await _secure.read(key: 'dilki.refresh_token'), isNull);
  });

  test('unreadable tokens retire the session without wiping financial attempts', () async {
    FlutterSecureStorage.setMockInitialValues({
      'dilki.access_token': 'old-access',
      'dilki.refresh_token': 'old-refresh',
      'dilki.financial.$_withdrawA': _metadata,
    });
    final storage = _ControlledStorage()..failReadKey = 'dilki.access_token';
    final store = SecureStore(storage);
    expect(await store.readTokens(), isNull);
    expect(await _read(store, _withdrawA), _metadata);
    expect(await _secure.read(key: 'dilki.refresh_token'), isNull);
  });

  test('logout fences an outstanding read and rejects an old queued write before touching storage', () async {
    final storage = _ControlledStorage(), store = SecureStore(storage);
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    final revision = store.tokenRevision;
    storage.blockedReadKey = 'dilki.financial.$_withdrawA';
    final reading = expectLater(
      store.readFinancialAttempt(_withdrawA, expectedRevision: revision),
      throwsA(isA<StorageFailure>()),
    );
    await storage.readStarted.future;
    final writing = expectLater(
      store.writeFinancialAttempt(_withdrawA, 'stale-overwrite', expectedRevision: revision),
      throwsA(isA<StorageFailure>()),
    );
    final logout = store.clearTokens();
    storage.releaseRead.complete();
    await Future.wait([reading, writing, logout]);
    expect(await _secure.read(key: 'dilki.financial.$_withdrawA'), _metadata);
    expect(await store.readTokens(), isNull);
  });

  test('financial read, write and delete failures surface StorageFailure and preserve the original metadata', () async {
    final storage = _ControlledStorage(), store = SecureStore(storage);
    await _save(store, _withdrawA);
    storage.failReadKey = 'dilki.financial.$_withdrawA';
    await expectLater(
      _read(store, _withdrawA),
      throwsA(
        isA<StorageFailure>().having(
          (error) => error.detail,
          'sanitized detail',
          isNot(contains('private platform detail')),
        ),
      ),
    );
    storage.failReadKey = null;
    storage.failWriteKey = 'dilki.financial.$_withdrawA';
    await expectLater(_save(store, _withdrawA, 'replacement'), throwsA(isA<StorageFailure>()));
    storage.failWriteKey = null;
    storage.failDeleteKey = 'dilki.financial.$_withdrawA';
    await expectLater(
      store.writeFinancialAttempt(_withdrawA, null, expectedRevision: store.tokenRevision),
      throwsA(isA<StorageFailure>()),
    );
    expect(await _read(store, _withdrawA), _metadata);
  });

  test('only the two financial account-key shapes can be read, written or deleted', () async {
    final store = SecureStore();
    for (final key in [
      'payout.',
      'payout.public-host-id',
      'payout.$_accountA.extra',
      '../dilki.access_token',
      'report.$_accountA',
      'dilki.financial.$_withdrawA',
    ]) {
      await expectLater(
        store.readFinancialAttempt(key, expectedRevision: store.tokenRevision),
        throwsA(isA<StorageFailure>()),
      );
      await expectLater(
        store.writeFinancialAttempt(key, _metadata, expectedRevision: store.tokenRevision),
        throwsA(isA<StorageFailure>()),
      );
      await expectLater(
        store.writeFinancialAttempt(key, null, expectedRevision: store.tokenRevision),
        throwsA(isA<StorageFailure>()),
      );
    }
    expect(await _secure.readAll(), isEmpty);
  });

  test(
    'a new install clears every financial namespace entry, auth/device data and existing report/chat drafts',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'dilki.access_token': 'old-access',
        'dilki.refresh_token': 'old-refresh',
        'dilki.device_id': 'old-device',
        'dilki.financial.$_withdrawA': _metadata,
        'dilki.financial.$_withdrawB': 'other-account',
        'dilki.financial.future-schema': 'legacy-metadata',
        'dilki.report.case': 'report',
        'dilki.chat.inbox.$_accountA': 'chat',
        'unrelated.preference': 'preserved',
      });
      final store = SecureStore(), prefs = SharedPreferencesAsync();
      expect(await store.readTokens(), isNotNull);
      final revision = store.tokenRevision;
      await store.clearIfNewInstall(prefs);
      expect(store.tokenRevision, greaterThan(revision));
      expect(await store.readTokens(), isNull);
      expect(await _secure.readAll(), {'unrelated.preference': 'preserved'});
      expect(await prefs.getBool(SecureStore.installMarkerKey), isTrue);
      await _save(store, _withdrawA);
      await store.clearIfNewInstall(prefs);
      expect(await _read(store, _withdrawA), _metadata, reason: 'existing installs keep pending financial work');
    },
  );

  test('failed reinstall cleanup does not mark completion and remains safe to retry', () async {
    final storage = _ControlledStorage(), store = SecureStore(storage), prefs = SharedPreferencesAsync();
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    storage.failDeleteKey = 'dilki.financial.$_withdrawA';
    await store.clearIfNewInstall(prefs);
    expect(await store.readTokens(), isNull, reason: 'a failed metadata purge cannot retain cached credentials');
    expect(await prefs.getBool(SecureStore.installMarkerKey), isNull);
    expect(await _secure.read(key: 'dilki.financial.$_withdrawA'), _metadata);
    storage.failDeleteKey = null;
    await store.clearIfNewInstall(prefs);
    expect(await _secure.read(key: 'dilki.financial.$_withdrawA'), isNull);
    expect(await prefs.getBool(SecureStore.installMarkerKey), isTrue);
  });

  test('explicit account-data reset removes all financial metadata with a current revision only', () async {
    final store = SecureStore();
    await store.writeTokens(_pairA);
    await _save(store, _withdrawA);
    await _save(store, _methodA);
    await _save(store, _withdrawB);
    await store.writeReportAttempt('case', 'report', expectedRevision: store.tokenRevision);
    await expectLater(
      store.clearFinancialAttempts(expectedRevision: store.tokenRevision - 1),
      throwsA(isA<StorageFailure>()),
    );
    expect(await _read(store, _withdrawA), _metadata);
    final revision = store.tokenRevision;
    final resetting = store.clearFinancialAttempts(expectedRevision: revision);
    final queued = expectLater(
      store.writeFinancialAttempt(_withdrawA, 'stale-reset-write', expectedRevision: revision),
      throwsA(isA<StorageFailure>()),
    );
    await Future.wait([resetting, queued]);
    expect(store.tokenRevision, greaterThan(revision));
    final persisted = await _secure.readAll();
    expect(persisted.keys.any((key) => key.startsWith('dilki.financial.')), isFalse);
    expect(persisted['dilki.report.case'], 'report');
    expect(await store.readTokens(), isNotNull);
  });
}
