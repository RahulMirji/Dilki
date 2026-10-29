import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Tristate;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_screen.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

// ------------------------------------------------------------------ shared fakes

class _Server implements HttpClientAdapter {
  _Server(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Server s) => Dio(BaseOptions(baseUrl: 'http://mock.test'))..httpClientAdapter = s;

Future<void> _phone(WidgetTester t) async {
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await loadAppFonts();
}

/// A router that opens [initial] pushed on top of a stub 40 and shows other screens as text.
GoRouter _router(String id, Widget Function(Map<String, String> params) screen) {
  final router = GoRouter(
    initialLocation: '/screen/40',
    routes: [
      GoRoute(
        path: '/screen/:id',
        builder: (_, state) => state.pathParameters['id'] == id
            ? screen(state.uri.queryParameters)
            : Text('screen ${state.pathParameters['id']} ${state.uri.queryParameters}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  return router;
}

Future<void> _pumpApp(WidgetTester t, GoRouter router, List<dynamic> overrides) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [...overrides.cast()],
      retry: (_, _) => null,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
      ),
    ),
  );
}

// ------------------------------------------------------------------ 60 fixtures

Map<String, Object?> _prefsJson({bool presence = true}) => {
  'groups': [
    {
      'kind': 'FAVOURITE_HOSTS',
      'categories': [
        {'key': 'presence', 'enabled': presence, 'lock': null},
      ],
    },
    {
      'kind': 'OTHER',
      'categories': [
        {'key': 'chat_messages', 'enabled': true, 'lock': null},
        {'key': 'offers', 'enabled': false, 'lock': null},
        {'key': 'account_safety', 'enabled': true, 'lock': 'SECURITY'},
      ],
    },
  ],
  'presence_frequency': 'ALL',
  'quiet_hours': {'from': '22:00', 'to': '08:00'},
};

NotificationPrefs _prefs({bool presence = true}) => NotificationPrefs.fromJson(Json.of(_prefsJson(presence: presence)));

class _FakePrefs implements NotificationPrefsRepository {
  _FakePrefs({this.loadFailure});

  AppFailure? loadFailure;
  NotificationPrefs current = _prefs();
  final saves = <NotifChange>[];

  /// When set, the next save waits for it (and fails if it completes with an error).
  Completer<void>? gate;
  AppFailure? saveFailure;
  var loads = 0;

  @override
  Future<NotificationPrefs> load() async {
    loads++;
    if (loadFailure != null) throw loadFailure!;
    return current;
  }

  @override
  Future<NotificationPrefs> save(NotifChange change) async {
    saves.add(change);
    final g = gate;
    if (g != null) await g.future;
    if (saveFailure != null) throw saveFailure!;
    current = switch (change) {
      CategoryChange(:final key, :final enabled) => current.withCategory(key, enabled),
      FrequencyChange(:final frequency) => current.withFrequency(frequency),
      QuietHoursChange(:final quietHours) => current.withQuietHours(quietHours),
    };
    return current;
  }
}

class _Permissions implements DevicePermissions {
  _Permissions(this.answer);

  PermissionAnswer answer;
  var opened = 0;

  @override
  Future<PermissionAnswer> status(AppPermission permission) async => answer;

  @override
  Future<PermissionAnswer> request(AppPermission permission) async => answer;

  @override
  Future<void> openSettings() async => opened++;
}

ProviderContainer _prefsContainer(_FakePrefs repo) {
  final c = ProviderContainer(overrides: [notificationPrefsRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(notifPrefsControllerProvider, (_, _) {});
  return c;
}

void main() {
  // ================================================================ 60
  group('NotificationPrefsRemote', () {
    test('maps groups, locks, frequency and quiet hours; PUT sends one change', () async {
      final server = _Server(200, _prefsJson());
      final repo = NotificationPrefsRemote(_dio(server));
      final p = await repo.load();
      expect(server.last!.path, '/notification-preferences');
      expect(p.groups.map((g) => g.kind), [NotifGroupKind.favouriteHosts, NotifGroupKind.other]);
      expect(p.category(NotifCategoryKey.accountSafety)!.lock, NotifLock.security);
      expect(p.category(NotifCategoryKey.offers)!.enabled, isFalse);
      expect(p.presenceFrequency, PresenceFrequency.all);
      expect(p.quietHours, const QuietHours(from: '22:00', to: '08:00'));

      await repo.save(const CategoryChange(NotifCategoryKey.offers, true));
      expect(server.last!.method, 'PUT');
      expect(server.last!.data, {
        'categories': {'offers': true},
      });
      await repo.save(const FrequencyChange(PresenceFrequency.maxOnePerDay));
      expect(server.last!.data, {'presence_frequency': 'MAX_ONE_PER_DAY'});
      await repo.save(const QuietHoursChange(QuietHours(from: '23:00', to: '07:00')));
      expect(server.last!.data, {
        'quiet_hours': {'from': '23:00', 'to': '07:00'},
      });
    });

    test('unknown groups and categories are skipped; optional fields may be null', () async {
      final body = _prefsJson()
        ..['presence_frequency'] = null
        ..['quiet_hours'] = null;
      (body['groups']! as List).add({
        'kind': 'FUTURE',
        'categories': [
          {'key': 'x', 'enabled': true, 'lock': null},
        ],
      });
      ((body['groups']! as List)[1] as Map)['categories'] = [
        {'key': 'new_thing', 'enabled': true, 'lock': null},
        {'key': 'offers', 'enabled': true, 'lock': null},
      ];
      final p = await NotificationPrefsRemote(_dio(_Server(200, body))).load();
      expect(p.groups, hasLength(2));
      expect(p.groups[1].categories.map((c) => c.key), [NotifCategoryKey.offers]);
      expect(p.presenceFrequency, isNull);
      expect(p.quietHours, isNull);
    });

    test('missing or malformed required fields are a ContractFailure', () async {
      Map<String, Object?> without(String key) => _prefsJson()..remove(key);
      Map<String, Object?> category(Map<String, Object?> c) => _prefsJson()
        ..['groups'] = [
          {
            'kind': 'OTHER',
            'categories': [c],
          },
        ];
      for (final body in [
        without('groups'),
        category({'key': 'offers', 'lock': null}),
        category({'enabled': true, 'lock': null}),
        category({'key': 'offers', 'enabled': true, 'lock': 'MAYBE'}),
        _prefsJson()..['presence_frequency'] = 'HOURLY',
        _prefsJson()..['quiet_hours'] = {'from': '25:00', 'to': '08:00'},
        _prefsJson()..['quiet_hours'] = {'from': '22:00'},
        {
          'groups': [
            {'kind': 'OTHER'},
          ],
        },
      ]) {
        await expectLater(
          NotificationPrefsRemote(_dio(_Server(200, body))).load(),
          throwsA(isA<ContractFailure>()),
          reason: jsonEncode(body),
        );
      }
    });

    test('an error envelope becomes an ApiFailure', () async {
      final server = _Server(409, {
        'error': {'code': 'NOTIFICATION_LOCKED', 'message': 'x'},
      });
      await expectLater(
        NotificationPrefsRemote(_dio(server)).save(const CategoryChange(NotifCategoryKey.offers, true)),
        throwsA(isA<ApiFailure>().having((f) => f.code, 'code', 'NOTIFICATION_LOCKED')),
      );
    });
  });

  group('NotifPrefsController', () {
    test('loads; a failed load can be retried', () async {
      final repo = _FakePrefs(loadFailure: const NetworkFailure());
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      expect(c.read(notifPrefsControllerProvider), isA<NotifPrefsFailed>());
      repo.loadFailure = null;
      await c.read(notifPrefsControllerProvider.notifier).load();
      expect(c.read(notifPrefsControllerProvider), isA<NotifPrefsLoaded>());
      expect(repo.loads, 2);
    });

    test('a toggle moves at once, shows saving, and keeps the value on success', () async {
      final repo = _FakePrefs()..gate = Completer<void>();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final pending = ctrl.setCategory(NotifCategoryKey.offers, true);
      var s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue);
      expect(s.saving, {NotifCategoryKey.offers});
      // A second tap on the same switch while it saves is ignored.
      expect(await ctrl.setCategory(NotifCategoryKey.offers, false), isNull);
      repo.gate!.complete();
      expect(await pending, isTrue);
      s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue);
      expect(s.saving, isEmpty);
      expect(repo.saves, hasLength(1));
    });

    test('a failed save rolls back only its own switch', () async {
      final repo = _FakePrefs()
        ..gate = Completer<void>()
        ..saveFailure = const NetworkFailure();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final offers = ctrl.setCategory(NotifCategoryKey.offers, true);
      final chat = ctrl.setCategory(NotifCategoryKey.chatMessages, false);
      final s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.saving, {NotifCategoryKey.offers, NotifCategoryKey.chatMessages});
      repo.gate!.complete();
      expect(await offers, isFalse);
      expect(await chat, isFalse);
      final after = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(after.prefs.category(NotifCategoryKey.offers)!.enabled, isFalse);
      expect(after.prefs.category(NotifCategoryKey.chatMessages)!.enabled, isTrue);
      expect(after.busy, isFalse);
    });

    test('a slower save keeps its optimistic value when another save answers first', () async {
      final slow = Completer<void>();
      final repo = _FakePrefs()..gate = slow;
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final offers = ctrl.setCategory(NotifCategoryKey.offers, true);
      // The second save does not wait; its answer still lacks the first change.
      repo.gate = null;
      final serverBefore = repo.current;
      await ctrl.setFrequency(PresenceFrequency.maxOnePerDay);
      var s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(serverBefore.category(NotifCategoryKey.offers)!.enabled, isFalse);
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue, reason: 'pending change re-applied');
      expect(s.prefs.presenceFrequency, PresenceFrequency.maxOnePerDay);
      slow.complete();
      await offers;
      s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue);
    });

    test('locked, unknown and unchanged toggles send nothing', () async {
      final repo = _FakePrefs();
      final c = _prefsContainer(repo);
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      expect(await ctrl.setCategory(NotifCategoryKey.offers, true), isNull, reason: 'not loaded yet');
      await pumpEventQueue();
      expect(await ctrl.setCategory(NotifCategoryKey.accountSafety, false), isNull);
      expect(await ctrl.setCategory(NotifCategoryKey.payoutsKyc, false), isNull);
      expect(await ctrl.setCategory(NotifCategoryKey.chatMessages, true), isNull);
      expect(await ctrl.setFrequency(PresenceFrequency.all), isNull);
      expect(repo.saves, isEmpty);
    });

    test('a failed frequency save rolls back; quiet hours save answers the result', () async {
      final repo = _FakePrefs()..saveFailure = const NetworkFailure();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      expect(await ctrl.setFrequency(PresenceFrequency.maxOnePerDay), isFalse);
      expect((c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.presenceFrequency, PresenceFrequency.all);
      expect(await ctrl.setQuietHours(const QuietHours(from: '23:00', to: '06:00')), isFalse);
      repo.saveFailure = null;
      expect(await ctrl.setQuietHours(const QuietHours(from: '23:00', to: '06:00')), isTrue);
      expect(
        (c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.quietHours,
        const QuietHours(from: '23:00', to: '06:00'),
      );
    });
  });

  group('60 NotificationPrefsScreen', () {
    List<dynamic> overrides(_FakePrefs repo, _Permissions perms, {bool online = true}) => [
      notificationPrefsRepositoryProvider.overrideWithValue(repo),
      devicePermissionsProvider.overrideWithValue(perms),
      onlineProvider.overrideWith((ref) => Stream.value(online)),
    ];

    testWidgets('a failed toggle shows the toast and the switch goes back; back pops to 40', (t) async {
      await _phone(t);
      final repo = _FakePrefs()..saveFailure = const NetworkFailure();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      expect(find.text('Offers & promotions'), findsOneWidget);
      expect(find.text('22:00 – 08:00 · presence and promotions'), findsOneWidget);
      expect(find.text('Notifications are off for Frndu on this phone.'), findsNothing);

      final offers = find.bySemanticsLabel('Offers & promotions');
      bool toggled() => t.getSemantics(offers).flagsCollection.isToggled == Tristate.isTrue;
      expect(toggled(), isFalse);
      await t.tap(offers);
      await t.pump();
      await t.pump();
      expect(find.text("Couldn't save. Try again."), findsOneWidget);
      expect(toggled(), isFalse);
      await t.pump(const Duration(seconds: 4));
      expect(find.text("Couldn't save. Try again."), findsNothing);

      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 40'), findsOneWidget);
    });

    testWidgets('OS permission off shows the banner and Open Settings opens the system page', (t) async {
      await _phone(t);
      final perms = _Permissions(PermissionAnswer.denied);
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(_FakePrefs(), perms));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      expect(find.text('Notifications are off for Frndu on this phone.'), findsOneWidget);
      perms.answer = PermissionAnswer.granted;
      await t.tap(find.text('Open Settings'));
      await t.pumpAndSettle();
      expect(perms.opened, 1);
      expect(find.text('Notifications are off for Frndu on this phone.'), findsNothing);
    });

    testWidgets('offline: switches are disabled and the banner says why; load error has Try again', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted), online: false));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      expect(find.text("You're offline. Changes can't be saved right now."), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Offers & promotions'));
      await t.pump();
      expect(repo.saves, isEmpty);
    });

    testWidgets('a load error shows Try again, which loads again', (t) async {
      await _phone(t);
      final repo = _FakePrefs(loadFailure: const UnexpectedFailure('x'));
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      expect(find.text("We couldn't load your settings."), findsOneWidget);
      repo.loadFailure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Presence alerts'), findsOneWidget);
      expect(repo.loads, 2);
    });

    testWidgets('quiet hours: the sheet saves the picked times', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('^Quiet hours, ')));
      await t.pumpAndSettle();
      expect(find.text('No presence or promotion alerts during these hours.'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(repo.saves.single, isA<QuietHoursChange>());
      expect(find.text('No presence or promotion alerts during these hours.'), findsNothing);
    });
  });
}
