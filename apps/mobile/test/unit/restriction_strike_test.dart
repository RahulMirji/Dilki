import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/account/restricted/account_restricted_controller.dart';
import 'package:dilki_mobile/features/account/restricted/account_restricted_screen.dart';
import 'package:dilki_mobile/features/account/restricted/account_restricted_view.dart';
import 'package:dilki_mobile/features/account/restricted/data/restriction.dart';
import 'package:dilki_mobile/features/account/strike/data/strike_api.dart';
import 'package:dilki_mobile/features/account/strike/data/strike_models.dart';
import 'package:dilki_mobile/features/account/strike/strike_notice_controller.dart';
import 'package:dilki_mobile/features/account/strike/strike_notice_screen.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _FakeAuthApi extends Mock implements AuthRepository {}

class _FakeStrikeApi extends Mock implements StrikeApi {}

// Fixtures: sample data for the tests only.
Map<String, Object?> _sessionJson({
  String status = 'ACTIVE',
  String role = 'USER',
  bool strikePending = false,
  Map<String, Object?>? restriction,
}) => {
  'status': status,
  'role': role,
  'onboarding_step': 'DONE',
  'legal_acceptance_required': false,
  'strike_pending': strikePending,
  'restriction': ?restriction,
};

Map<String, Object?> _restrictionJson({bool suspended = true}) => {
  'reason': 'INAPPROPRIATE_CONTENT',
  'reference_id': 'MOD-55120',
  'restricted_at': '2026-10-10T04:00:00Z',
  'suspended_until': suspended ? '2026-10-17T04:00:00Z' : null,
};

SessionInfo _session(Map<String, Object?> json) => SessionInfo.fromJson(Json(json));

final _suspended = _session(_sessionJson(status: 'SUSPENDED', restriction: _restrictionJson()));
final _active = _session(_sessionJson());

Map<String, Object?> _strikeJson({
  String level = 'STRIKE',
  int? number = 1,
  int? limit = 3,
  Map<String, Object?> consequence = const {'code': 'SEARCH_REDUCED', 'days': 3},
  Object? thumbnail,
  String? violation = 'INAPPROPRIATE_CONTENT',
}) => {
  'id': 'STR-1001',
  'level': level,
  'strike_number': ?number,
  'strike_limit': ?limit,
  'violation': ?violation,
  'call_at': '2026-10-09T16:11:00Z',
  'expires_at': '2027-01-07T16:11:00Z',
  'thumbnail_url': thumbnail,
  'consequence': consequence,
};

final _strike = PendingStrike.fromJson(Json(_strikeJson()));

ProviderContainer _container({_FakeAuthApi? auth, _FakeStrikeApi? strikes, SessionInfo? session}) {
  final c = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth ?? _FakeAuthApi()),
      strikeApiProvider.overrideWithValue(strikes ?? _FakeStrikeApi()),
      secureStoreProvider.overrideWithValue(SecureStore()),
    ],
    retry: (count, error) => null,
  );
  addTearDown(c.dispose);
  if (session != null) c.read(sessionProvider.notifier).set(session);
  return c;
}

/// Answers every request with [body] (JSON) and records the request paths.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter(this.body);

  final Object? body;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add('${options.method} ${options.path}');
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({'dilki.access_token': 'a', 'dilki.refresh_token': 'r'}));

  group('56 restriction contract', () {
    test('a suspension: reason, reference, dates; the host variant by role', () {
      final r = Restriction.fromSession(_suspended);
      expect(r.kind, RestrictionKind.suspended);
      expect(r.reason, RestrictionReason.inappropriateContent);
      expect(r.referenceId, 'MOD-55120');
      expect(r.restrictedAt, DateTime.utc(2026, 10, 10, 4));
      expect(r.suspendedUntil, DateTime.utc(2026, 10, 17, 4));
      final host = Restriction.fromSession(
        _session(_sessionJson(status: 'SUSPENDED', role: 'HOST', restriction: _restrictionJson())),
      );
      expect(host.kind, RestrictionKind.suspendedHost);
    });
    test('a ban has no end date', () {
      final r = Restriction.fromSession(
        _session(_sessionJson(status: 'BANNED', restriction: _restrictionJson(suspended: false))),
      );
      expect(r.kind, RestrictionKind.banned);
      expect(r.suspendedUntil, isNull);
    });
    test('a missing or unknown required field is a ContractFailure, never a default', () {
      Restriction read(Map<String, Object?>? restriction, {String status = 'SUSPENDED'}) =>
          Restriction.fromSession(_session(_sessionJson(status: status, restriction: restriction)));
      expect(() => read(null), throwsA(isA<ContractFailure>()));
      expect(() => read({..._restrictionJson(), 'suspended_until': null}), throwsA(isA<ContractFailure>()));
      expect(() => read({..._restrictionJson(), 'reason': 'SPAM'}), throwsA(isA<ContractFailure>()));
      expect(() => read({..._restrictionJson(), 'reference_id': ''}), throwsA(isA<ContractFailure>()));
      expect(() => read({..._restrictionJson()}..remove('restricted_at')), throwsA(isA<ContractFailure>()));
      expect(() => read({..._restrictionJson(), 'restricted_at': 'yesterday'}), throwsA(isA<ContractFailure>()));
      expect(() => read(_restrictionJson(), status: 'ACTIVE'), throwsA(isA<ContractFailure>()));
    });
  });

  group('56 countdown', () {
    final l = lookupAppLocalizations(const Locale('en'));
    String? left(Duration d) => restrictionTimeLeft(l, d);
    test('days and hours, then hours, then minutes rounded up', () {
      expect(left(const Duration(days: 6, hours: 14, minutes: 19)), '6 days 14 hours left');
      expect(left(const Duration(days: 1, hours: 1)), '1 day 1 hour left');
      expect(left(const Duration(days: 3, minutes: 30)), '3 days left');
      expect(left(const Duration(hours: 5, minutes: 59)), '5 hours left');
      expect(left(const Duration(hours: 1)), '1 hour left');
      expect(left(const Duration(minutes: 59)), '59 minutes left');
      expect(left(const Duration(seconds: 30)), '1 minute left');
    });
    test('none once the suspension has run out', () {
      expect(left(Duration.zero), isNull);
      expect(left(const Duration(minutes: -5)), isNull);
    });
  });

  group('56 controller', () {
    test('the three frames come from the session; no usable details is the error state', () {
      expect(_container(session: _suspended).read(accountRestrictedControllerProvider), isA<RestrictedReady>());
      expect(
        _container(session: _session(_sessionJson(status: 'BANNED'))).read(accountRestrictedControllerProvider),
        isA<RestrictedError>(),
      );
      expect(_container().read(accountRestrictedControllerProvider), isA<RestrictedError>());
    });
    test('refresh: a lifted restriction hands over the new session', () async {
      final auth = _FakeAuthApi();
      when(auth.getSession).thenAnswer((_) async => _active);
      final c = _container(auth: auth, session: _suspended);
      c.listen(accountRestrictedControllerProvider, (_, _) {});
      final exit = await c.read(accountRestrictedControllerProvider.notifier).refresh();
      expect(exit, isA<RestrictionLifted>().having((e) => e.session, 'session', _active));
    });
    test('refresh: still restricted shows the new details and keeps the session', () async {
      final auth = _FakeAuthApi();
      final banned = _session(_sessionJson(status: 'BANNED', restriction: _restrictionJson(suspended: false)));
      when(auth.getSession).thenAnswer((_) async => banned);
      final c = _container(auth: auth, session: _suspended);
      c.listen(accountRestrictedControllerProvider, (_, _) {});
      expect(await c.read(accountRestrictedControllerProvider.notifier).refresh(), isNull);
      final s = c.read(accountRestrictedControllerProvider);
      expect(s, isA<RestrictedReady>().having((r) => r.restriction.kind, 'kind', RestrictionKind.banned));
      expect(s.busy, isFalse);
      expect(c.read(sessionProvider), banned);
    });
    test('refresh: a network error changes nothing; an expired sign-in signs out', () async {
      final auth = _FakeAuthApi();
      when(auth.getSession).thenThrow(const NetworkFailure());
      final c = _container(auth: auth);
      c.listen(accountRestrictedControllerProvider, (_, _) {});
      final ctrl = c.read(accountRestrictedControllerProvider.notifier);
      expect(await ctrl.refresh(), isNull);
      expect(c.read(accountRestrictedControllerProvider), isA<RestrictedError>().having((s) => s.busy, 'busy', false));

      when(auth.getSession).thenThrow(const ApiFailure(status: 401, code: 'AUTH_TOKEN_EXPIRED'));
      expect(await ctrl.refresh(), isA<RestrictedSignedOut>());
      expect(await SecureStore().readTokens(), isNull);
    });
    test('Log Out forgets the tokens and the session', () async {
      final c = _container(session: _suspended);
      c.listen(accountRestrictedControllerProvider, (_, _) {});
      await c.read(accountRestrictedControllerProvider.notifier).signOut();
      expect(await SecureStore().readTokens(), isNull);
      expect(c.read(sessionProvider), isNull);
    });
  });

  group('57 strike contract', () {
    test('levels, consequences and the optional thumbnail', () {
      expect(_strike.level, isA<NumberedStrike>().having((l) => (l.number, l.limit), 'n of', (1, 3)));
      expect(_strike.violation, StrikeViolation.inappropriateContent);
      expect(_strike.callAt, DateTime.utc(2026, 10, 9, 16, 11));
      expect(_strike.expiresAt, DateTime.utc(2027, 1, 7, 16, 11));
      expect(_strike.consequence, isA<LessInSearch>().having((c) => c.days, 'days', 3));
      expect(_strike.thumbnailUrl, isNull);

      PendingStrike read(Map<String, Object?> j) => PendingStrike.fromJson(Json(j));
      expect(
        read(_strikeJson(level: 'WARNING', number: null, limit: null, consequence: {'code': 'NONE'})).level,
        isA<StrikeWarning>(),
      );
      final last = read(
        _strikeJson(level: 'FINAL_WARNING', number: null, limit: null, consequence: {'code': 'SUSPENSION_NEXT'}),
      );
      expect(last.level, isA<FinalStrikeWarning>());
      expect(last.consequence, isA<SuspensionNext>());
      final second = read(
        _strikeJson(number: 2, consequence: {'code': 'VISIBILITY_REDUCED', 'days': 7}, thumbnail: 'https://cdn/x.png'),
      );
      expect(second.consequence, isA<LessVisible>().having((c) => c.days, 'days', 7));
      expect(second.thumbnailUrl, 'https://cdn/x.png');
      expect(read(_strikeJson(thumbnail: '')).thumbnailUrl, isNull);
    });
    test('a missing or unknown required field is a ContractFailure, never a default', () {
      void bad(Map<String, Object?> j) =>
          expect(() => PendingStrike.fromJson(Json(j)), throwsA(isA<ContractFailure>()));
      bad(_strikeJson(violation: null));
      bad(_strikeJson(violation: 'SPAM'));
      bad(_strikeJson(number: null));
      bad(_strikeJson(limit: 0));
      bad(_strikeJson(level: 'STRIKE_4'));
      bad(_strikeJson(consequence: {'code': 'SEARCH_REDUCED'}));
      bad(_strikeJson(consequence: {'code': 'BANNED'}));
      bad({..._strikeJson(), 'id': ''});
      bad({..._strikeJson()}..remove('expires_at'));
      bad({..._strikeJson(), 'call_at': 'last night'});
    });
    test('the API reads GET /strikes/pending and POST /strikes/{id}/ack', () async {
      Dio dio(_CannedAdapter a) => Dio(BaseOptions(baseUrl: 'http://mock/v1'))..httpClientAdapter = a;
      final pending = _CannedAdapter({'strike': _strikeJson()});
      expect((await StrikeApi(dio(pending)).pending())?.id, 'STR-1001');
      expect(pending.paths, ['GET /strikes/pending']);
      expect(await StrikeApi(dio(_CannedAdapter({'strike': null}))).pending(), isNull);
      final ack = _CannedAdapter({'session': _sessionJson()});
      expect((await StrikeApi(dio(ack)).acknowledge('STR 1/2')).strikePending, isFalse);
      expect(ack.paths, ['POST /strikes/STR%201%2F2/ack']);
      expect(
        StrikeApi(dio(_CannedAdapter({'strike': _strikeJson(violation: null)}))).pending(),
        throwsA(isA<ContractFailure>()),
      );
    });
  });

  group('57 controller', () {
    Future<StrikeNoticeState> settled(ProviderContainer c) async {
      for (var i = 0; i < 20 && c.read(strikeNoticeControllerProvider) is StrikeLoading; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return c.read(strikeNoticeControllerProvider);
    }

    ProviderContainer started(_FakeStrikeApi strikes, {_FakeAuthApi? auth}) {
      final c = _container(strikes: strikes, auth: auth, session: _session(_sessionJson(strikePending: true)));
      c.listen(strikeNoticeControllerProvider, (_, _) {});
      return c;
    }

    test('loading, then the notice', () async {
      final strikes = _FakeStrikeApi();
      when(strikes.pending).thenAnswer((_) async => _strike);
      final c = started(strikes);
      expect(c.read(strikeNoticeControllerProvider), isA<StrikeLoading>());
      expect(await settled(c), isA<StrikeShown>().having((s) => s.strike, 'strike', _strike));
    });
    test('a failed load is the error state; Try again loads again', () async {
      final strikes = _FakeStrikeApi();
      when(strikes.pending).thenThrow(const NetworkFailure());
      final c = started(strikes);
      expect(await settled(c), isA<StrikeLoadFailed>());
      when(strikes.pending).thenAnswer((_) async => _strike);
      await c.read(strikeNoticeControllerProvider.notifier).retry();
      expect(c.read(strikeNoticeControllerProvider), isA<StrikeShown>());
    });
    test('nothing pending: moves on with the fresh session, unless it still asks for a strike', () async {
      final strikes = _FakeStrikeApi();
      final auth = _FakeAuthApi();
      when(strikes.pending).thenAnswer((_) async => null);
      when(auth.getSession).thenAnswer((_) async => _active);
      expect(
        await settled(started(strikes, auth: auth)),
        isA<StrikeCleared>().having((s) => s.session, 'session', _active),
      );
      when(auth.getSession).thenAnswer((_) async => _session(_sessionJson(strikePending: true)));
      expect(await settled(started(strikes, auth: auth)), isA<StrikeLoadFailed>());
    });
    test('I Understand: Acknowledging, then the next session', () async {
      final strikes = _FakeStrikeApi();
      when(strikes.pending).thenAnswer((_) async => _strike);
      when(() => strikes.acknowledge('STR-1001')).thenAnswer((_) async => _active);
      final c = started(strikes);
      await settled(c);
      final ctrl = c.read(strikeNoticeControllerProvider.notifier);
      final next = ctrl.acknowledge();
      expect(
        c.read(strikeNoticeControllerProvider),
        isA<StrikeShown>().having((s) => s.acknowledging, 'acknowledging', true),
      );
      expect(await ctrl.acknowledge(), isNull, reason: 'a second tap while acknowledging does nothing');
      expect(await next, _active);
      verify(() => strikes.acknowledge('STR-1001')).called(1);
    });
    test('I Understand with another notice waiting shows that one', () async {
      final strikes = _FakeStrikeApi();
      final second = PendingStrike.fromJson(Json({..._strikeJson(number: 2), 'id': 'STR-1002'}));
      final stillPending = _session(_sessionJson(strikePending: true));
      when(strikes.pending).thenAnswer((_) async => _strike);
      when(() => strikes.acknowledge('STR-1001')).thenAnswer((_) async => stillPending);
      final c = started(strikes);
      await settled(c);
      when(strikes.pending).thenAnswer((_) async => second);
      expect(await c.read(strikeNoticeControllerProvider.notifier).acknowledge(), isNull);
      expect(c.read(strikeNoticeControllerProvider), isA<StrikeShown>().having((s) => s.strike.id, 'id', 'STR-1002'));
      expect(c.read(sessionProvider), stillPending);
    });
    test('a failed acknowledgement keeps the notice with the error line', () async {
      final strikes = _FakeStrikeApi();
      when(strikes.pending).thenAnswer((_) async => _strike);
      when(() => strikes.acknowledge(any())).thenThrow(const ApiFailure(status: 500, code: 'SERVER_ERROR'));
      final c = started(strikes);
      await settled(c);
      expect(await c.read(strikeNoticeControllerProvider.notifier).acknowledge(), isNull);
      expect(
        c.read(strikeNoticeControllerProvider),
        isA<StrikeShown>().having((s) => (s.acknowledging, s.ackFailed), 'flags', (false, true)),
      );
    });
  });

  group('screens', () {
    const noLinks = RemoteConfig(
      minSupportedVersion: '1.0.0',
      maintenance: Maintenance(active: false),
      features: {},
      otpLength: 6,
    );

    Future<GoRouter> pumpScreen(WidgetTester t, String location, List<dynamic> overrides) async {
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox()),
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '56' => AccountRestrictedScreen(params: state.uri.queryParameters),
              '57' => StrikeNoticeScreen(params: state.uri.queryParameters),
              _ => const SizedBox(),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [secureStoreProvider.overrideWithValue(SecureStore()), ...overrides].cast(),
          retry: (count, error) => null,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pump();
      return router;
    }

    String at(GoRouter r) => r.state.uri.toString();

    testWidgets('56: no back; Community Guidelines opens 68 on top; Log Out signs out to 01', (t) async {
      final router = await pumpScreen(t, '/screen/56', [
        sessionProvider.overrideWith(() => _SeededSession(_suspended)),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 10, 13, 41)),
        remoteConfigProvider.overrideWith((ref) async => noLinks),
        authRepositoryProvider.overrideWithValue(_FakeAuthApi()),
      ]);
      expect(find.textContaining('Account suspended until'), findsOneWidget);
      expect(find.text('6 days 14 hours left'), findsOneWidget);
      expect(find.text('Contact Support'), findsNothing, reason: 'the config has no support link');

      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(at(router), '/screen/56');

      await t.tap(find.text('Community Guidelines'));
      await t.pumpAndSettle();
      expect(at(router), '/screen/68?type=community_guidelines');
      router.pop();
      await t.pumpAndSettle();
      expect(at(router), '/screen/56');

      await t.tap(find.text('Log Out'));
      await t.pumpAndSettle();
      expect(at(router), '/');
      expect(await SecureStore().readTokens(), isNull);
    });

    testWidgets('57: no back; I Understand acknowledges and opens the next screen', (t) async {
      final strikes = _FakeStrikeApi();
      when(strikes.pending).thenAnswer((_) async => _strike);
      when(() => strikes.acknowledge('STR-1001')).thenAnswer((_) async => _active);
      final router = await pumpScreen(t, '/screen/57', [
        strikeApiProvider.overrideWithValue(strikes),
        authRepositoryProvider.overrideWithValue(_FakeAuthApi()),
        remoteConfigProvider.overrideWith(
          (ref) async => const RemoteConfig(
            minSupportedVersion: '1.0.0',
            maintenance: Maintenance(active: false),
            features: {},
            otpLength: 6,
            links: {'support': 'https://support.example'},
          ),
        ),
      ]);
      await t.pump();
      expect(find.text('Strike 1 of 3'), findsOneWidget);
      expect(find.text('Disagree? Appeal'), findsOneWidget);

      await t.binding.handlePopRoute();
      await t.pump();
      expect(at(router), '/screen/57');

      await t.tap(find.text('I Understand'));
      await t.pumpAndSettle();
      expect(at(router), '/screen/13');
      verify(() => strikes.acknowledge('STR-1001')).called(1);
    });
  });
}

/// The session store as the launch checks leave it before 56 opens.
class _SeededSession extends SessionController {
  _SeededSession(this.initial);

  final SessionInfo initial;

  @override
  SessionInfo? build() => initial;
}
