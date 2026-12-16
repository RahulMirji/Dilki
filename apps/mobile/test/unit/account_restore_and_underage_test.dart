import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/account/restore/account_actions.dart';
import 'package:dilki_mobile/features/account/restore/account_restore_controller.dart';
import 'package:dilki_mobile/features/account/restore/data/account_api.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dilki_mobile/features/account/underage/underage_blocked_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../support/frame_harness.dart';

class _FakeAccountApi extends Mock implements AccountApi {}

/// Answers every request with [respond] and records it.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];
  final bodies = <List<int>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        body.addAll(chunk);
      }
    }
    bodies.add(body);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

// Fixtures: sample data for the tests only.
const _nextSession = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.permissions,
  legalAcceptanceRequired: false,
  strikePending: false,
);
const _sessionJson = {
  'status': 'ACTIVE',
  'role': 'USER',
  'onboarding_step': 'PERMISSIONS',
  'legal_acceptance_required': false,
  'strike_pending': false,
};
const _deletionJson = {
  'delete_at': '2026-10-21T12:00:00Z',
  'days_left': 12,
  'diamond_balance': 1250,
  'approved_host': false,
  'pending_withdrawals': null,
  'can_restore': true,
};
final _deletion = AccountDeletion.fromJson(_deletionJson);

RemoteConfig _config({Map<String, String> links = const {}}) => RemoteConfig(
  minSupportedVersion: '1.0.0',
  maintenance: const Maintenance(active: false),
  features: const {},
  otpLength: 6,
  links: links,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('03A deletion details (GET /account/deletion)', () {
    test('admin-only deletion is distinct from the self-restore limit and rejects contradictory contracts', () {
      final deletion = AccountDeletion.fromJson({
        ..._deletionJson,
        'can_restore': false,
        'restore_block_reason': 'ADMIN_ONLY',
      });
      expect(deletion.adminOnly, isTrue);
      expect(deletion.canRestore, isFalse);
      expect(
        () => AccountDeletion.fromJson({..._deletionJson, 'restore_block_reason': 'ADMIN_ONLY'}),
        throwsA(isA<ContractFailure>()),
      );
      expect(
        () => AccountDeletion.fromJson({..._deletionJson, 'can_restore': false, 'restore_block_reason': 'UNKNOWN'}),
        throwsA(isA<ContractFailure>()),
      );
    });
    test('reads every field; the pending amount is the server display string', () {
      final d = AccountDeletion.fromJson({
        ..._deletionJson,
        'approved_host': true,
        'pending_withdrawals': {'amount': 1400, 'currency': 'INR', 'display': '₹ 1,400'},
      });
      expect(d.deleteAt, DateTime.utc(2026, 10, 21, 12));
      expect(
        [d.daysLeft, d.diamondBalance, d.approvedHost, d.pendingWithdrawals, d.canRestore],
        [12, 1250, true, '₹ 1,400', true],
      );
      expect(_deletion.pendingWithdrawals, isNull, reason: 'null means nothing pending');
    });

    test('missing or invalid fields are a ContractFailure, never a default', () {
      Map<String, Object?> without(String key) => Map.of(_deletionJson)..remove(key);
      for (final key in _deletionJson.keys) {
        expect(() => AccountDeletion.fromJson(without(key)), throwsA(isA<ContractFailure>()), reason: key);
      }
      expect(() => AccountDeletion.fromJson({..._deletionJson, 'days_left': 0}), throwsA(isA<ContractFailure>()));
      expect(
        () => AccountDeletion.fromJson({
          ..._deletionJson,
          'pending_withdrawals': {'amount': 1400},
        }),
        throwsA(isA<ContractFailure>()),
      );
    });

    test('AccountApi: GET /account/deletion and POST /account/restore with the next session', () async {
      final adapter = _Adapter(
        (o) => o.path.endsWith('/account/deletion') ? _json(_deletionJson) : _json({'session': _sessionJson}),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test/v1'))..httpClientAdapter = adapter;
      final api = AccountApi(dio);
      expect((await api.getDeletion()).daysLeft, 12);
      expect((await api.restore()).onboardingStep, OnboardingStep.permissions);
      expect(adapter.requests.map((r) => '${r.method} ${r.uri.path}'), [
        'GET /v1/account/deletion',
        'POST /v1/account/restore',
      ]);
    });
  });

  group('03A controller', () {
    ProviderContainer container(_FakeAccountApi api) {
      final c = ProviderContainer(overrides: [accountApiProvider.overrideWithValue(api)], retry: (_, _) => null);
      addTearDown(c.dispose);
      c.listen(accountRestoreControllerProvider, (_, _) {});
      return c;
    }

    AccountRestoreController ctrl(ProviderContainer c) => c.read(accountRestoreControllerProvider.notifier);
    AccountRestoreState state(ProviderContainer c) => c.read(accountRestoreControllerProvider);

    test('loads the details; no restores left shows the limit and disables Restore', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer((_) async => _deletion);
      final c = container(api);
      expect(state(c).loading, isTrue);
      expect(ctrl(c).canRestore(online: true), isFalse, reason: 'nothing to restore before the details');
      await ctrl(c).load();
      expect(state(c).deletion, same(_deletion));
      expect(ctrl(c).canRestore(online: true), isTrue);
      expect(ctrl(c).canRestore(online: false), isFalse, reason: 'Offline disables Restore');

      when(api.getDeletion).thenAnswer((_) async => AccountDeletion.fromJson({..._deletionJson, 'can_restore': false}));
      await ctrl(c).load();
      expect(state(c).limitReached, isTrue);
      expect(ctrl(c).canRestore(online: true), isFalse);
    });

    test('a failed load is the Error state; Restore still works', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenThrow(const ContractFailure('"days_left" must be an integer'));
      final c = container(api);
      await ctrl(c).load();
      expect([state(c).failed, state(c).loading, state(c).deletion], [true, false, null]);
      expect(ctrl(c).canRestore(online: true), isTrue);
    });

    test('admin-only deletion never offers self-restore or claims the restore quota was exhausted', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer(
        (_) async =>
            AccountDeletion.fromJson({..._deletionJson, 'can_restore': false, 'restore_block_reason': 'ADMIN_ONLY'}),
      );
      final c = container(api);
      await ctrl(c).load();
      expect(state(c).adminOnly, isTrue);
      expect(state(c).limitReached, isFalse);
      expect(ctrl(c).canRestore(online: true), isFalse);
      expect(await ctrl(c).restore(online: true), isNull);
      verifyNever(api.restore);
    });

    test('admin-only refusal after a stale read disables further self-restore without a quota warning', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer((_) async => _deletion);
      when(api.restore).thenThrow(const ApiFailure(status: 403, code: AccountApi.adminRestoreCode));
      final c = container(api);
      await ctrl(c).load();
      expect(await ctrl(c).restore(online: true), isNull);
      expect(state(c).adminOnly, isTrue);
      expect([state(c).limitReached, state(c).failed], [false, false]);
      expect(ctrl(c).canRestore(online: true), isFalse);
      expect(await ctrl(c).restore(online: true), isNull);
      verify(api.restore).called(1);
    });

    test('restore returns the next session; the limit and other failures map to their states', () async {
      final api = _FakeAccountApi();
      when(api.getDeletion).thenAnswer((_) async => _deletion);
      final c = container(api);
      await ctrl(c).load();

      when(api.restore).thenAnswer((_) async => _nextSession);
      expect(await ctrl(c).restore(online: true), same(_nextSession));
      expect(state(c).restoring, isFalse);

      when(api.restore).thenThrow(const NetworkFailure());
      expect(await ctrl(c).restore(online: true), isNull);
      expect(state(c).failed, isTrue);

      when(api.restore).thenThrow(const ApiFailure(status: 403, code: AccountApi.restoreLimitCode));
      expect(await ctrl(c).restore(online: true), isNull);
      expect([state(c).limitReached, state(c).failed], [true, false]);
      expect(await ctrl(c).restore(online: true), isNull, reason: 'no second try once the limit is reached');
      verify(api.restore).called(3);
    });
  });

  group('06.1 and sign-out', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'}));

    final en = lookupAppLocalizations(const Locale('en'));

    testWidgets('06.1 cannot be popped and opens the age verification help from the config', (t) async {
      await pumpFrame(
        t,
        const UnderageBlockedScreen(),
        overrides: [
          remoteConfigProvider.overrideWith(
            (ref) async => _config(links: {'age_verification': 'https://help.test/age'}),
          ),
        ],
      );
      expect(find.byWidgetPredicate((w) => w is PopScope && !w.canPop), findsOneWidget, reason: 'no back');
      expect(find.text(en.underageReadPolicy), findsOneWidget);
      expect(find.text(en.underageContactSupport), findsOneWidget);
      expect(find.text(en.underageLogOut), findsOneWidget);
    });

    testWidgets('06.1 without an age verification link hides Contact Support', (t) async {
      await pumpFrame(
        t,
        const UnderageBlockedScreen(),
        overrides: [remoteConfigProvider.overrideWith((ref) async => _config())],
      );
      expect(find.text(en.underageReadPolicy), findsOneWidget);
      expect(find.text(en.underageContactSupport), findsNothing);
    });

    testWidgets('signOutToWelcome clears the tokens and the session and opens 01', (t) async {
      final router = GoRouter(
        initialLocation: '/gate',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
          GoRoute(
            path: '/gate',
            builder: (_, _) => Consumer(
              builder: (context, ref, _) => GestureDetector(
                key: const ValueKey('sign-out'),
                behavior: HitTestBehavior.opaque,
                onTap: () => signOutToWelcome(context, ref),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      final c = ProviderContainer(overrides: [secureStoreProvider.overrideWithValue(SecureStore())]);
      addTearDown(c.dispose);
      c.read(sessionProvider.notifier).set(_nextSession);

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sign-out')));
      await t.pumpAndSettle();

      expect(await c.read(secureStoreProvider).readTokens(), isNull);
      expect(c.read(sessionProvider), isNull);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
    });
  });
}
