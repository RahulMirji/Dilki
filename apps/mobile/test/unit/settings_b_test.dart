import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/settings/about/about_controller.dart';
import 'package:dilki_mobile/features/settings/about/about_screen.dart';
import 'package:dilki_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:dilki_mobile/features/settings/help/data/help_repository.dart';
import 'package:dilki_mobile/features/settings/help/help_controller.dart';
import 'package:dilki_mobile/features/settings/help/help_screen.dart';
import 'package:dilki_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:dilki_mobile/features/settings/notifications/notification_prefs_screen.dart';
import 'package:dilki_mobile/features/settings/notifications/quiet_hours_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  Future<NotificationPrefs> Function()? loadReply;
  Future<NotificationPrefs> Function(NotifChange)? saveReply;

  @override
  Future<NotificationPrefs> load() async {
    loads++;
    if (loadFailure != null) throw loadFailure!;
    return loadReply == null ? current : await loadReply!();
  }

  @override
  Future<NotificationPrefs> save(NotifChange change) async {
    saves.add(change);
    if (saveReply != null) return saveReply!(change);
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

// ------------------------------------------------------------------ 63 fixtures

Map<String, Object?> _infoJson({String? latest = '1.0.0'}) => {
  'latest_version': latest,
  'company': {'name': 'Dilki Technologies Pvt Ltd'},
  'grievance_officer': {'email': 'grievance@dilki.in'},
  'support': {'email': 'support@dilki.in'},
  'legal': [
    {'type': 'terms', 'title': 'Terms of Service'},
    {'type': 'refund', 'title': 'Refund Policy'},
  ],
  'licences_url': 'https://dilki.in/legal/open-source',
};

class _FakeInfo implements AppInfoRepository {
  _FakeInfo({this.failure});

  AppFailure? failure;
  String? latest = '1.0.0';
  var loads = 0;

  @override
  Future<AppInfo> load() async {
    loads++;
    if (failure != null) throw failure!;
    return AppInfo.fromJson(Json.of(_infoJson(latest: latest)));
  }
}

ProviderContainer _aboutContainer(_FakeInfo repo, {String version = '1.0.0'}) {
  final c = ProviderContainer(
    overrides: [appInfoRepositoryProvider.overrideWithValue(repo), appVersionProvider.overrideWithValue(version)],
  );
  addTearDown(c.dispose);
  c.listen(aboutControllerProvider, (_, _) {});
  return c;
}

RemoteConfig _config({bool store = true}) => RemoteConfig.fromJson({
  'min_supported_version': '1.0.0',
  'maintenance': {'active': false},
  'features': <String, Object?>{},
  'otp': {'length': 6},
  'links': {
    if (store) 'store_android': 'https://play.example/dilki',
    if (store) 'store_ios': 'https://apps.example/dilki',
  },
});

// ------------------------------------------------------------------ 65 fixtures

Map<String, Object?> _helpJson({List<Map<String, Object?>>? articles}) => {
  'categories': [
    {'id': 'calls', 'title': 'Calls & Billing', 'icon': 'phone'},
    {'id': 'chat', 'title': 'Chat', 'icon': 'something-new'},
  ],
  'articles':
      articles ??
      [
        {'id': 'HA-101', 'category': 'calls', 'question': 'How am I charged for a call?', 'answer': 'Per minute.'},
        {'id': 'HA-104', 'category': 'calls', 'question': 'Can I get a refund?', 'answer': 'See the Refund Policy.'},
      ],
};

class _FakeHelp implements HelpRepository {
  final queries = <HelpQuery>[];
  final feedbacks = <(String, bool)>[];
  AppFailure? failure;
  AppFailure? feedbackFailure;

  /// Answers per query; the default answers the fixture.
  HelpPage Function(HelpQuery q) answer = (_) => HelpPage.fromJson(Json.of(_helpJson()));
  Completer<void>? gate;

  @override
  Future<HelpPage> articles(HelpQuery query) async {
    queries.add(query);
    final g = gate;
    if (g != null) await g.future;
    if (failure != null) throw failure!;
    return answer(query);
  }

  @override
  Future<void> feedback(String articleId, {required bool helpful}) async {
    feedbacks.add((articleId, helpful));
    if (feedbackFailure != null) throw feedbackFailure!;
  }
}

class _MemoryCache extends HelpCache {
  _MemoryCache() : super(SharedPreferences.getInstance, () => 'en');

  final saved = <String, HelpPage>{};

  @override
  Future<HelpPage?> read(String key) async => saved[key];
}

ProviderContainer _helpContainer(_FakeHelp repo, [HelpCache? cache]) {
  final c = ProviderContainer(
    overrides: [
      helpRepositoryProvider.overrideWithValue(repo),
      helpCacheProvider.overrideWithValue(cache ?? _MemoryCache()),
    ],
  );
  addTearDown(c.dispose);
  c.listen(helpControllerProvider, (_, _) {});
  return c;
}

void main() {
  // ================================================================ 60
  group('NotificationPrefsRemote', () {
    test('the backend shapes parse: user and online host, quiet hours with a timezone, no presence', () {
      // As returned by apps/backend notification-preferences.service.ts (#32).
      final user = NotificationPrefs.fromJson(
        Json.of({
          'groups': [
            {
              'kind': 'OTHER',
              'categories': [
                {'key': 'chat_messages', 'enabled': true, 'lock': null},
                {'key': 'offers', 'enabled': false, 'lock': null},
                {'key': 'payments', 'enabled': true, 'lock': null},
                {'key': 'account_safety', 'enabled': true, 'lock': 'SECURITY'},
              ],
            },
          ],
          'presence_frequency': null,
          'quiet_hours': {'from': '22:30', 'to': '07:00', 'timezone': 'Asia/Kolkata'},
        }),
      );
      expect(user.groups.single.categories.map((c) => c.key), [
        NotifCategoryKey.chatMessages,
        NotifCategoryKey.offers,
        NotifCategoryKey.payments,
        NotifCategoryKey.accountSafety,
      ]);
      expect(user.presenceFrequency, isNull, reason: 'the frequency tabs stay hidden');
      expect(user.quietHours, const QuietHours(from: '22:30', to: '07:00'));
      final host = NotificationPrefs.fromJson(
        Json.of({
          'groups': [
            {
              'kind': 'HOST_ALERTS',
              'categories': [
                {'key': 'incoming_calls', 'enabled': true, 'lock': 'ONLINE'},
                {'key': 'chat_requests', 'enabled': true, 'lock': null},
                {'key': 'payouts_kyc', 'enabled': true, 'lock': 'SECURITY'},
              ],
            },
            {
              'kind': 'OTHER',
              'categories': [
                {'key': 'chat_messages', 'enabled': true, 'lock': null},
                {'key': 'account_safety', 'enabled': true, 'lock': 'SECURITY'},
              ],
            },
          ],
          'presence_frequency': null,
          'quiet_hours': null,
        }),
      );
      expect(host.groups.map((g) => g.kind), [NotifGroupKind.hostAlerts, NotifGroupKind.other]);
      expect(host.category(NotifCategoryKey.incomingCalls)!.lock, NotifLock.online);
      expect(host.quietHours, isNull);
    });

    test('maps groups, locks, frequency and quiet hours; PATCH sends one change', () async {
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
      // A merge: categories this build does not know are not in the body, and stay as they are.
      expect(server.last!.method, 'PATCH');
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

    test('saves go one at a time, so an older answer never lands after a newer one', () async {
      final slow = Completer<void>();
      final repo = _FakePrefs()..gate = slow;
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final offers = ctrl.setCategory(NotifCategoryKey.offers, true);
      final chat = ctrl.setCategory(NotifCategoryKey.chatMessages, false);
      await pumpEventQueue();
      expect(repo.saves, hasLength(1), reason: 'the second waits for the first answer');
      var s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue, reason: 'both switches move at once');
      expect(s.prefs.category(NotifCategoryKey.chatMessages)!.enabled, isFalse);
      repo.gate = null;
      slow.complete();
      expect([await offers, await chat], [true, true]);
      expect(repo.saves.map((x) => (x as CategoryChange).key), [
        NotifCategoryKey.offers,
        NotifCategoryKey.chatMessages,
      ]);
      s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue);
      expect(s.prefs.category(NotifCategoryKey.chatMessages)!.enabled, isFalse);
    });

    test('a failed save does not hold up the next one', () async {
      final repo = _FakePrefs()..saveFailure = const NetworkFailure();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final offers = ctrl.setCategory(NotifCategoryKey.offers, true);
      await pumpEventQueue();
      repo.saveFailure = null;
      final frequency = ctrl.setFrequency(PresenceFrequency.maxOnePerDay);
      expect([await offers, await frequency], [false, true]);
      final s = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(s.prefs.category(NotifCategoryKey.offers)!.enabled, isFalse, reason: 'that one value goes back');
      expect(s.prefs.presenceFrequency, PresenceFrequency.maxOnePerDay);
    });

    test('leaving during a save ignores late answers and cancels unsent edits without throwing', () async {
      final repo = _FakePrefs()..gate = Completer<void>();
      final c = ProviderContainer(overrides: [notificationPrefsRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final subscription = c.listen(notifPrefsControllerProvider, (_, _) {});
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final first = ctrl.setCategory(NotifCategoryKey.offers, true);
      final queued = ctrl.setCategory(NotifCategoryKey.chatMessages, false);
      await pumpEventQueue();
      subscription.close();
      await pumpEventQueue();
      repo.gate!.complete();
      expect(await first, isNull);
      expect(await queued, isNull);
      expect(repo.saves, hasLength(1));
    });

    test('same-role session replacement fences old saves and their queued edits', () async {
      final repo = _FakePrefs()..gate = Completer<void>();
      final c = _prefsContainer(repo);
      SessionInfo signedIn() => SessionInfo(
        status: AccountStatus.active,
        role: UserRole.user,
        onboardingStep: OnboardingStep.done,
        legalAcceptanceRequired: false,
        strikePending: false,
      );
      c.read(sessionProvider.notifier).set(signedIn());
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final first = ctrl.setCategory(NotifCategoryKey.offers, true);
      final queued = ctrl.setCategory(NotifCategoryKey.chatMessages, false);
      await pumpEventQueue();
      c.read(sessionProvider.notifier).set(signedIn());
      await pumpEventQueue();
      repo.gate!.complete();
      expect(await first, isNull);
      expect(await queued, isNull);
      final state = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(state.prefs.category(NotifCategoryKey.offers)!.enabled, isFalse);
      expect(state.prefs.category(NotifCategoryKey.chatMessages)!.enabled, isTrue);
      expect(state.busy, isFalse);
      expect(repo.saves, hasLength(1));
    });

    test('a rejected save reloads effective locks after host availability changes', () async {
      final repo = _FakePrefs()
        ..current = NotificationPrefs.fromJson(
          Json.of({
            'groups': [
              {
                'kind': 'HOST_ALERTS',
                'categories': [
                  {'key': 'incoming_calls', 'enabled': false, 'lock': null},
                ],
              },
            ],
            'presence_frequency': null,
            'quiet_hours': null,
          }),
        );
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      repo.current = NotificationPrefs.fromJson(
        Json.of({
          'groups': [
            {
              'kind': 'HOST_ALERTS',
              'categories': [
                {'key': 'incoming_calls', 'enabled': true, 'lock': 'ONLINE'},
                {'key': 'chat_messages', 'enabled': true, 'lock': null},
              ],
            },
          ],
          'presence_frequency': null,
          'quiet_hours': null,
        }),
      );
      repo.saveFailure = const ApiFailure(status: 409, code: 'NOTIFICATION_PREFERENCE_LOCKED');
      expect(await ctrl.setCategory(NotifCategoryKey.incomingCalls, true), isFalse);
      final state = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(state.prefs.category(NotifCategoryKey.incomingCalls)!.lock, NotifLock.online);
      expect(state.prefs.category(NotifCategoryKey.incomingCalls)!.enabled, isTrue);
      expect(repo.loads, 2);
    });

    test('new canonical locks win over pending edits even when later reconciliation is offline', () async {
      NotificationPrefs hostPrefs({required bool online, required bool chat}) => NotificationPrefs.fromJson(
        Json.of({
          'groups': [
            {
              'kind': 'HOST_ALERTS',
              'categories': [
                {'key': 'incoming_calls', 'enabled': true, 'lock': online ? 'ONLINE' : null},
              ],
            },
            {
              'kind': 'OTHER',
              'categories': [
                {'key': 'chat_messages', 'enabled': chat, 'lock': null},
              ],
            },
          ],
          'presence_frequency': null,
          'quiet_hours': null,
        }),
      );
      final repo = _FakePrefs()..current = hostPrefs(online: false, chat: true);
      final first = Completer<NotificationPrefs>();
      final second = Completer<NotificationPrefs>();
      repo.saveReply = (change) =>
          (change as CategoryChange).key == NotifCategoryKey.chatMessages ? first.future : second.future;
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final chat = ctrl.setCategory(NotifCategoryKey.chatMessages, false);
      final incoming = ctrl.setCategory(NotifCategoryKey.incomingCalls, false);
      first.complete(hostPrefs(online: true, chat: false));
      expect(await chat, isTrue);
      await pumpEventQueue();
      var category = (c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.category(
        NotifCategoryKey.incomingCalls,
      )!;
      expect(category.lock, NotifLock.online);
      expect(category.enabled, isTrue);
      repo.loadFailure = const NetworkFailure();
      second.completeError(const ApiFailure(status: 409, code: 'NOTIFICATION_PREFERENCE_LOCKED'));
      expect(await incoming, isFalse);
      category = (c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.category(
        NotifCategoryKey.incomingCalls,
      )!;
      expect(category.lock, NotifLock.online);
      expect(category.enabled, isTrue);
    });

    test('a reload cannot hide an in-flight quiet-hours save', () async {
      final repo = _FakePrefs()..gate = Completer<void>();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final pending = ctrl.setQuietHours(null);
      expect((c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).busy, isTrue);
      await ctrl.load();
      await ctrl.refresh();
      expect(repo.loads, 1);
      repo.gate!.complete();
      expect(await pending, isTrue);
      final state = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(state.prefs.quietHours, isNull);
      expect(state.busy, isFalse);
    });

    test('a late background refresh never replaces a newer refresh', () async {
      final repo = _FakePrefs();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final older = Completer<NotificationPrefs>();
      final newer = Completer<NotificationPrefs>();
      repo.loadReply = () => older.future;
      final first = ctrl.refresh();
      repo.loadReply = () => newer.future;
      final second = ctrl.refresh();
      newer.complete(_prefs().withCategory(NotifCategoryKey.offers, true));
      await second;
      older.complete(_prefs());
      await first;
      expect(
        (c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.category(NotifCategoryKey.offers)!.enabled,
        isTrue,
      );
    });

    test('a refresh started before a completed save cannot restore the old value', () async {
      final repo = _FakePrefs();
      final c = _prefsContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(notifPrefsControllerProvider.notifier);
      final response = Completer<NotificationPrefs>();
      repo.loadReply = () => response.future;
      final refreshing = ctrl.refresh();
      expect(c.read(notifPrefsControllerProvider), isA<NotifPrefsLoaded>());
      expect(await ctrl.setCategory(NotifCategoryKey.offers, true), isTrue);
      response.complete(_prefs());
      await refreshing;
      final state = c.read(notifPrefsControllerProvider) as NotifPrefsLoaded;
      expect(state.prefs.category(NotifCategoryKey.offers)!.enabled, isTrue);
      expect(state.busy, isFalse);
    });

    test('session replacement ignores an earlier account background refresh', () async {
      final repo = _FakePrefs();
      final c = _prefsContainer(repo);
      SessionInfo signedIn() => SessionInfo(
        status: AccountStatus.active,
        role: UserRole.user,
        onboardingStep: OnboardingStep.done,
        legalAcceptanceRequired: false,
        strikePending: false,
      );
      c.read(sessionProvider.notifier).set(signedIn());
      await pumpEventQueue();
      final response = Completer<NotificationPrefs>();
      repo.loadReply = () => response.future;
      final refreshing = c.read(notifPrefsControllerProvider.notifier).refresh();
      repo.loadReply = null;
      c.read(sessionProvider.notifier).set(signedIn());
      await pumpEventQueue();
      response.complete(_prefs().withCategory(NotifCategoryKey.offers, true));
      await refreshing;
      expect(
        (c.read(notifPrefsControllerProvider) as NotifPrefsLoaded).prefs.category(NotifCategoryKey.offers)!.enabled,
        isFalse,
      );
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
      expect(find.text('Notifications are off for Dilki on this phone.'), findsNothing);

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
      expect(find.text('Notifications are off for Dilki on this phone.'), findsOneWidget);
      perms.answer = PermissionAnswer.granted;
      await t.tap(find.text('Open Settings'));
      await t.pumpAndSettle();
      expect(perms.opened, 1);
      expect(find.text('Notifications are off for Dilki on this phone.'), findsNothing);
    });

    testWidgets('resuming reloads current server choices as well as OS permission', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final permissions = _Permissions(PermissionAnswer.granted);
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, permissions));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      final offers = find.bySemanticsLabel('Offers & promotions');
      expect(t.getSemantics(offers).flagsCollection.isToggled, Tristate.isFalse);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      repo.current = repo.current.withCategory(NotifCategoryKey.offers, true);
      permissions.answer = PermissionAnswer.denied;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(repo.loads, 2);
      expect(t.getSemantics(offers).flagsCollection.isToggled, Tristate.isTrue);
      expect(find.text('Notifications are off for Dilki on this phone.'), findsOneWidget);
    });

    testWidgets('resume refresh keeps loaded preferences visible when the network fails', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      final response = Completer<NotificationPrefs>();
      repo.loadReply = () => response.future;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      final stayedLoaded = find.bySemanticsLabel('Offers & promotions').evaluate().isNotEmpty;
      response.completeError(const NetworkFailure());
      await t.pumpAndSettle();
      expect(stayedLoaded, isTrue, reason: 'a background refresh must not show loading skeletons');
      expect(find.bySemanticsLabel('Offers & promotions'), findsOneWidget);
      expect(find.text(lookupAppLocalizations(const Locale('en')).failureConnectionBody), findsNothing);
    });

    testWidgets('resume refresh permits turning quiet hours off from the already-open sheet', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('^Quiet hours, ')));
      await t.pumpAndSettle();
      final response = Completer<NotificationPrefs>();
      repo.loadReply = () => response.future;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      await t.tap(find.text('Turn off quiet hours'));
      await t.pumpAndSettle();
      final savedWhileRefreshing = repo.saves.isNotEmpty;
      response.complete(_prefs());
      await t.pumpAndSettle();
      expect(savedWhileRefreshing, isTrue, reason: 'resume must not reject an open sheet save');
      expect((repo.saves.single as QuietHoursChange).quietHours, isNull);
      expect(find.text('Off'), findsOneWidget, reason: 'a late refresh must not restore the old schedule');
      expect(find.text('Turn off quiet hours'), findsNothing);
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

    testWidgets('quiet hours: Turn off sends null and the row says Off', (t) async {
      await _phone(t);
      final repo = _FakePrefs();
      final router = _router('60', (_) => const NotificationPrefsScreen());
      await _pumpApp(t, router, overrides(repo, _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('^Quiet hours, ')));
      await t.pumpAndSettle();
      await t.tap(find.text('Turn off quiet hours'));
      await t.pumpAndSettle();
      expect((repo.saves.single as QuietHoursChange).quietHours, isNull);
      expect(repo.saves.single.toJson(), {'quiet_hours': null});
      expect(find.text('Off'), findsOneWidget);
    });

    testWidgets('quiet hours: the same start and end time cannot be saved', (t) async {
      await _phone(t);
      var saves = 0;
      final router = _router(
        '60',
        (_) => Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: QuietHoursSheet(
              initial: null,
              onSave: (_) async {
                saves++;
                return true;
              },
              onPick: (context, current, title) async => '09:00',
            ),
          ),
        ),
      );
      await _pumpApp(t, router, overrides(_FakePrefs(), _Permissions(PermissionAnswer.granted)));
      unawaited(router.push('/screen/60'));
      await t.pumpAndSettle();
      expect(find.text('Turn off quiet hours'), findsNothing, reason: 'quiet hours are off already');
      // Both pickers show the hint until a time is chosen; each tap picks 09:00.
      await t.tap(find.text('Choose').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Choose').first);
      await t.pumpAndSettle();
      expect(find.text('Choose a different end time.'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(saves, 0);
    });
  });

  // ================================================================ 63
  group('AppInfoRemote', () {
    test('maps company, contacts, legal links and the latest version', () async {
      final server = _Server(200, _infoJson(latest: '1.1.0'));
      final info = await AppInfoRemote(_dio(server)).load();
      expect(server.last!.path, '/app-info');
      expect(info.companyName, 'Dilki Technologies Pvt Ltd');
      expect(info.grievanceEmail, 'grievance@dilki.in');
      expect(info.supportEmail, 'support@dilki.in');
      expect(info.legal.map((d) => d.type), ['terms', 'refund']);
      expect(info.legal.last.title, 'Refund Policy');
      expect(info.latestVersion, '1.1.0');
      expect(info.licencesUrl, 'https://dilki.in/legal/open-source');
    });

    test('optional fields may be missing or empty; a relative licences URL is dropped', () async {
      final body = _infoJson()
        ..remove('latest_version')
        ..remove('grievance_officer')
        ..['support'] = {'email': ''}
        ..['licences_url'] = '/licences';
      final info = await AppInfoRemote(_dio(_Server(200, body))).load();
      expect(info.latestVersion, isNull);
      expect(info.grievanceEmail, isNull);
      expect(info.supportEmail, isNull);
      expect(info.licencesUrl, isNull);
    });

    test('a missing company, legal list or malformed legal entry is a ContractFailure', () async {
      for (final body in [
        _infoJson()..remove('company'),
        _infoJson()..['company'] = {'name': ' '},
        _infoJson()..remove('legal'),
        _infoJson()
          ..['legal'] = [
            {'type': 'terms'},
          ],
        _infoJson()
          ..['legal'] = [
            {'type': '', 'title': 'x'},
          ],
        _infoJson()..['latest_version'] = 5,
      ]) {
        await expectLater(
          AppInfoRemote(_dio(_Server(200, body))).load(),
          throwsA(isA<ContractFailure>()),
          reason: jsonEncode(body),
        );
      }
    });

    test('a server error becomes an ApiFailure', () async {
      final server = _Server(500, {
        'error': {'code': 'SERVER_ERROR', 'message': 'x'},
      });
      await expectLater(AppInfoRemote(_dio(server)).load(), throwsA(isA<ApiFailure>()));
    });
  });

  group('AboutController', () {
    test('loads; a failed load can be retried', () async {
      final repo = _FakeInfo(failure: const NetworkFailure());
      final c = _aboutContainer(repo);
      await pumpEventQueue();
      expect(c.read(aboutControllerProvider), isA<AboutFailed>());
      repo.failure = null;
      await c.read(aboutControllerProvider.notifier).load();
      expect(c.read(aboutControllerProvider), isA<AboutLoaded>());
    });

    test('update check: newer -> available, same or older or unknown -> latest', () async {
      final repo = _FakeInfo();
      final c = _aboutContainer(repo, version: '1.0.0');
      await pumpEventQueue();
      final ctrl = c.read(aboutControllerProvider.notifier);
      repo.latest = '1.1.0';
      final pending = ctrl.checkForUpdate();
      expect((c.read(aboutControllerProvider) as AboutLoaded).update, isA<UpdateChecking>());
      expect(await ctrl.checkForUpdate(), isTrue, reason: 'a second tap while checking is ignored');
      expect(await pending, isTrue);
      expect(
        (c.read(aboutControllerProvider) as AboutLoaded).update,
        isA<UpdateAvailable>().having((u) => u.version, 'version', '1.1.0'),
      );
      expect(repo.loads, 2);
      for (final latest in ['1.0.0', '0.9.9', null]) {
        repo.latest = latest;
        await ctrl.checkForUpdate();
        expect((c.read(aboutControllerProvider) as AboutLoaded).update, isA<UpdateLatest>(), reason: '$latest');
      }
    });

    test('a failed update check brings the button back and keeps the info', () async {
      final repo = _FakeInfo();
      final c = _aboutContainer(repo);
      await pumpEventQueue();
      repo.failure = const NetworkFailure();
      expect(await c.read(aboutControllerProvider.notifier).checkForUpdate(), isFalse);
      final s = c.read(aboutControllerProvider) as AboutLoaded;
      expect(s.update, isA<UpdateIdle>());
      expect(s.info.companyName, 'Dilki Technologies Pvt Ltd');
    });
  });

  group('63 AboutScreen', () {
    List<dynamic> overrides(_FakeInfo repo, List<String> opened, {bool store = true}) => [
      appInfoRepositoryProvider.overrideWithValue(repo),
      appVersionProvider.overrideWithValue('1.0.0'),
      appBuildProvider.overrideWith((ref) async => '112'),
      remoteConfigProvider.overrideWith((ref) async => _config(store: store)),
      diagnosticIdProvider.overrideWithValue(() async => 'device-123'),
      aboutOpenLinkProvider.overrideWithValue((link) async => opened.add(link)),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ];

    testWidgets('shows the API details; legal opens 68 with the type; store and licences links open', (t) async {
      await _phone(t);
      final opened = <String>[];
      final router = _router('63', (_) => const AboutScreen());
      await _pumpApp(t, router, overrides(_FakeInfo(), opened));
      unawaited(router.push('/screen/63'));
      await t.pumpAndSettle();
      expect(find.text('Version 1.0.0 (build 112)'), findsOneWidget);
      expect(find.text('Dilki Technologies Pvt Ltd'), findsOneWidget);
      expect(find.text('grievance@dilki.in'), findsOneWidget);

      await t.tap(find.bySemanticsLabel('Rate Dilki'));
      await t.tap(find.bySemanticsLabel('Open-source licences'));
      await t.pump();
      expect(opened, [
        defaultTargetPlatform == TargetPlatform.iOS ? 'https://apps.example/dilki' : 'https://play.example/dilki',
        'https://dilki.in/legal/open-source',
      ]);

      await t.tap(find.bySemanticsLabel('Refund Policy'));
      await t.pumpAndSettle();
      expect(find.text('screen 68 {type: refund}'), findsOneWidget);
    });

    testWidgets('check for update shows the result; Update opens the store', (t) async {
      await _phone(t);
      final opened = <String>[];
      final repo = _FakeInfo();
      final router = _router('63', (_) => const AboutScreen());
      await _pumpApp(t, router, overrides(repo, opened));
      unawaited(router.push('/screen/63'));
      await t.pumpAndSettle();
      repo.latest = '1.1.0';
      await t.tap(find.bySemanticsLabel('Check for update'));
      await t.pumpAndSettle();
      expect(find.text('Update available · 1.1.0'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Update available · 1.1.0'));
      await t.pump();
      expect(opened, hasLength(1));
    });

    testWidgets('copy diagnostic ID puts the install id on the clipboard and shows the toast', (t) async {
      await _phone(t);
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final router = _router('63', (_) => const AboutScreen());
      await _pumpApp(t, router, overrides(_FakeInfo(), []));
      unawaited(router.push('/screen/63'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.bySemanticsLabel('Copy diagnostic ID'), 200);
      await t.tap(find.bySemanticsLabel('Copy diagnostic ID'));
      await t.pump();
      await t.pump();
      expect(copied, 'device-123');
      expect(find.text('Diagnostic ID copied'), findsOneWidget);
      await t.pump(const Duration(seconds: 4));
    });

    testWidgets('no store link hides Rate Dilki; a load error has Try again', (t) async {
      await _phone(t);
      final repo = _FakeInfo(failure: const NetworkFailure());
      final router = _router('63', (_) => const AboutScreen());
      await _pumpApp(t, router, overrides(repo, [], store: false));
      unawaited(router.push('/screen/63'));
      await t.pumpAndSettle();
      expect(find.text(lookupAppLocalizations(const Locale('en')).failureConnectionBody), findsOneWidget);
      expect(find.text('Version 1.0.0 (build 112)'), findsOneWidget, reason: 'the version is local');
      repo.failure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Dilki Technologies Pvt Ltd'), findsOneWidget);
      expect(find.text('Rate Dilki'), findsNothing);
    });
  });

  // ================================================================ 65
  group('HelpRemote', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('maps categories (unknown icon -> help) and articles; sends q and category', () async {
      final server = _Server(200, _helpJson());
      final cache = HelpCache(SharedPreferences.getInstance, () => 'en');
      final repo = HelpRemote(_dio(server), cache);
      final page = await repo.articles(const HelpHome());
      expect(server.last!.path, '/help/articles');
      expect(server.last!.queryParameters, isEmpty);
      expect(page.categories.map((c) => c.icon), [HelpIcon.phone, HelpIcon.help]);
      expect(page.articles.first.answer, 'Per minute.');
      await repo.articles(const HelpSearch('refund'));
      expect(server.last!.queryParameters, {'q': 'refund'});
      await repo.articles(HelpInCategory(page.categories.first));
      expect(server.last!.queryParameters, {'category': 'calls'});
    });

    test('home and category pages are saved per language; searches are not', () async {
      var language = 'en';
      final cache = HelpCache(SharedPreferences.getInstance, () => language);
      final repo = HelpRemote(_dio(_Server(200, _helpJson())), cache);
      await repo.articles(const HelpHome());
      await repo.articles(const HelpSearch('refund'));
      expect((await cache.read('home'))!.articles, hasLength(2));
      expect(await cache.read(''), isNull);
      language = 'hi';
      expect(await cache.read('home'), isNull);
    });

    test('a broken saved copy reads as no copy', () async {
      SharedPreferences.setMockInitialValues({'dilki.help.en.home': '{"categories": 3}'});
      expect(await HelpCache(SharedPreferences.getInstance, () => 'en').read('home'), isNull);
    });

    test('missing or empty fields are a ContractFailure and nothing is saved', () async {
      final cache = HelpCache(SharedPreferences.getInstance, () => 'en');
      for (final body in [
        _helpJson()..remove('categories'),
        _helpJson()..remove('articles'),
        _helpJson(
          articles: [
            {'id': 'HA-1', 'category': 'calls', 'question': 'Q?'},
          ],
        ),
        _helpJson(
          articles: [
            {'id': 'HA-1', 'category': 'calls', 'question': ' ', 'answer': 'A'},
          ],
        ),
        _helpJson()
          ..['categories'] = [
            {'id': 'calls', 'title': 'Calls'},
          ],
      ]) {
        await expectLater(
          HelpRemote(_dio(_Server(200, body)), cache).articles(const HelpHome()),
          throwsA(isA<ContractFailure>()),
          reason: jsonEncode(body),
        );
      }
      expect(await cache.read('home'), isNull);
    });

    test('feedback posts helpful to the article', () async {
      final server = _Server(204, null);
      await HelpRemote(
        _dio(server),
        HelpCache(SharedPreferences.getInstance, () => 'en'),
      ).feedback('HA-101', helpful: false);
      expect(server.last!.method, 'POST');
      expect(server.last!.path, '/help/articles/HA-101/feedback');
      expect(server.last!.data, {'helpful': false});
    });
  });

  group('HelpController', () {
    test('loads home, opens a category, toggles an article', () async {
      final repo = _FakeHelp();
      final c = _helpContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(helpControllerProvider.notifier);
      expect(c.read(helpControllerProvider).body, isA<HelpLoaded>());
      final calls = c.read(helpControllerProvider).categories.first;
      await ctrl.openCategory(calls);
      expect(c.read(helpControllerProvider).query, HelpInCategory(calls));
      ctrl.toggle('HA-101');
      expect(c.read(helpControllerProvider).openArticle, 'HA-101');
      ctrl.toggle('HA-101');
      expect(c.read(helpControllerProvider).openArticle, isNull);
    });

    testWidgets('search waits for a pause, ignores repeats, and empty text goes home', (t) async {
      final repo = _FakeHelp();
      final c = _helpContainer(repo);
      await t.pump();
      final ctrl = c.read(helpControllerProvider.notifier);
      ctrl.search('ref');
      await t.pump(const Duration(milliseconds: 100));
      ctrl.search('refund');
      await t.pump(HelpController.searchDelay);
      await t.pump();
      expect(repo.queries, [const HelpHome(), const HelpSearch('refund')]);
      ctrl.search(' refund ');
      await t.pump(HelpController.searchDelay);
      expect(repo.queries, hasLength(2));
      ctrl.search('  ');
      await t.pump();
      expect(repo.queries.last, const HelpHome());
      expect(c.read(helpControllerProvider).query, const HelpHome());
    });

    test('an older answer arriving last is dropped', () async {
      final repo = _FakeHelp();
      final c = _helpContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(helpControllerProvider.notifier);
      final slow = Completer<void>();
      repo.gate = slow;
      final calls = c.read(helpControllerProvider).categories.first;
      final first = ctrl.openCategory(calls);
      repo.gate = null;
      repo.answer = (_) => HelpPage.fromJson(Json.of(_helpJson(articles: [])));
      await ctrl.home();
      slow.complete();
      await first;
      expect(c.read(helpControllerProvider).query, const HelpHome());
      expect((c.read(helpControllerProvider).body as HelpLoaded).page.articles, isEmpty);
    });

    test('offline: the saved copy is shown with the banner flag; without one, the error', () async {
      final cache = _MemoryCache()..saved['home'] = HelpPage.fromJson(Json.of(_helpJson()));
      final repo = _FakeHelp()..failure = const NetworkFailure();
      final c = _helpContainer(repo, cache);
      await pumpEventQueue();
      final body = c.read(helpControllerProvider).body;
      expect(body, isA<HelpLoaded>().having((b) => b.cached, 'cached', isTrue));
      c.read(helpControllerProvider.notifier).search('x');
      await Future<void>.delayed(HelpController.searchDelay * 2);
      expect(c.read(helpControllerProvider).body, isA<HelpFailed>(), reason: 'searches have no saved copy');
    });

    test('a server or contract error never shows the saved copy', () async {
      final cache = _MemoryCache()..saved['home'] = HelpPage.fromJson(Json.of(_helpJson()));
      final repo = _FakeHelp()..failure = const ContractFailure('x');
      final c = _helpContainer(repo, cache);
      await pumpEventQueue();
      expect(c.read(helpControllerProvider).body, isA<HelpFailed>());
      repo.failure = null;
      await c.read(helpControllerProvider.notifier).retry();
      expect(c.read(helpControllerProvider).body, isA<HelpLoaded>().having((b) => b.cached, 'cached', isFalse));
    });

    test('feedback is sent once; a failure lets the chip go back', () async {
      final repo = _FakeHelp()..feedbackFailure = const NetworkFailure();
      final c = _helpContainer(repo);
      await pumpEventQueue();
      final ctrl = c.read(helpControllerProvider.notifier);
      expect(await ctrl.feedback('HA-101', helpful: true), isFalse);
      expect(c.read(helpControllerProvider).feedback, isEmpty);
      repo.feedbackFailure = null;
      expect(await ctrl.feedback('HA-101', helpful: true), isTrue);
      expect(await ctrl.feedback('HA-101', helpful: false), isFalse);
      expect(c.read(helpControllerProvider).feedback, {'HA-101': true});
      expect(repo.feedbacks, [('HA-101', true), ('HA-101', true)]);
    });
  });

  group('65 HelpScreen', () {
    List<dynamic> overrides(_FakeHelp repo, List<String> opened, {bool support = true, HelpCache? cache}) => [
      helpRepositoryProvider.overrideWithValue(repo),
      helpCacheProvider.overrideWithValue(cache ?? _MemoryCache()),
      remoteConfigProvider.overrideWith(
        (ref) async => RemoteConfig.fromJson({
          'min_supported_version': '1.0.0',
          'maintenance': {'active': false},
          'features': <String, Object?>{},
          'otp': {'length': 6},
          'links': {if (support) 'support': 'https://dilki.in/support'},
        }),
      ),
      helpOpenLinkProvider.overrideWithValue((link) async => opened.add(link)),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ];

    testWidgets('category -> article -> helpful shows the toast; back returns home, then to 40', (t) async {
      await _phone(t);
      final repo = _FakeHelp();
      final router = _router('65', (_) => const HelpScreen());
      await _pumpApp(t, router, overrides(repo, []));
      unawaited(router.push('/screen/65'));
      await t.pumpAndSettle();
      expect(find.text('Browse by topic'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Calls & Billing'));
      await t.pumpAndSettle();
      expect(repo.queries.last, isA<HelpInCategory>());
      await t.tap(find.bySemanticsLabel('Can I get a refund?'));
      await t.pumpAndSettle();
      expect(find.text('See the Refund Policy.'), findsOneWidget);
      await t.tap(find.text('Yes'));
      await t.pump();
      await t.pump();
      expect(find.text('Thanks for your feedback'), findsOneWidget);
      expect(repo.feedbacks, [('HA-104', true)]);
      await t.pump(const Duration(seconds: 4));

      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.text('Browse by topic'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back'));
      await t.pumpAndSettle();
      expect(find.textContaining('screen 40'), findsOneWidget);
    });

    testWidgets('search shows results, then the empty state; Contact Support opens the support link', (t) async {
      await _phone(t);
      final opened = <String>[];
      final repo = _FakeHelp()
        ..answer = (q) =>
            HelpPage.fromJson(Json.of(q is HelpSearch && q.text == 'xyz' ? _helpJson(articles: []) : _helpJson()));
      final router = _router('65', (_) => const HelpScreen());
      await _pumpApp(t, router, overrides(repo, opened));
      unawaited(router.push('/screen/65'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(EditableText), 'refund');
      // The focused field's caret blinks, so the screen never settles: pump fixed steps.
      await t.pump(HelpController.searchDelay);
      await t.pump();
      await t.pump();
      expect(find.text('2 results for "refund"'), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'xyz');
      // The focused field's caret blinks, so the screen never settles: pump fixed steps.
      await t.pump(HelpController.searchDelay);
      await t.pump();
      await t.pump();
      expect(find.text('No articles found.'), findsOneWidget);
      await t.tap(find.text('Contact Support'));
      await t.pump();
      expect(opened, ['https://dilki.in/support']);
    });

    testWidgets('offline with a saved copy shows the banner; no support link hides the button', (t) async {
      await _phone(t);
      final cache = _MemoryCache()..saved['home'] = HelpPage.fromJson(Json.of(_helpJson()));
      final repo = _FakeHelp()..failure = const NetworkFailure();
      final router = _router('65', (_) => const HelpScreen());
      await _pumpApp(t, router, overrides(repo, [], support: false, cache: cache));
      unawaited(router.push('/screen/65'));
      await t.pumpAndSettle();
      expect(find.text("You're offline. Showing saved articles."), findsOneWidget);
      expect(find.text('Calls & Billing'), findsOneWidget);
      expect(find.text('Contact Support'), findsNothing);
    });

    testWidgets('a load error without a saved copy has Try again', (t) async {
      await _phone(t);
      final repo = _FakeHelp()..failure = const UnexpectedFailure('x');
      final router = _router('65', (_) => const HelpScreen());
      await _pumpApp(t, router, overrides(repo, []));
      unawaited(router.push('/screen/65'));
      await t.pumpAndSettle();
      expect(find.text("We couldn't load help articles."), findsOneWidget);
      repo.failure = null;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('Browse by topic'), findsOneWidget);
    });
  });
}
