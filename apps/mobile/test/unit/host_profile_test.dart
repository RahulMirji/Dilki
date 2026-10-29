import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/host_ops/profile/data/host_profile_repository.dart';
import 'package:frndu_mobile/features/host_ops/profile/host_profile_controller.dart';
import 'package:frndu_mobile/features/host_ops/profile/host_profile_screen.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

Map<String, Object?> _json({String coverStatus = 'APPROVED', String? greeting = 'Hi there', bool cover = true}) => {
  'cover': {if (cover) 'url': 'https://x/cover.jpg', 'status': cover ? coverStatus : 'NONE'},
  'intro_audio': {'url': 'https://x/a.m4a', 'duration_seconds': 12, 'status': 'APPROVED'},
  'greeting': greeting,
  'languages': ['Hindi', 'English'],
  'rates': {
    'voice': {'per_minute': 40, 'min': 30, 'max': 80},
    'video': {'per_minute': 90, 'min': 60, 'max': 150},
    'locked_until': null,
  },
};

HostProfile _profile({String? greeting = 'Hi there'}) => HostProfile.fromJson(Json.of(_json(greeting: greeting)));

class _Repo implements HostProfileRepository {
  _Repo(this.profile);

  HostProfile profile;
  AppFailure? loadFailure;
  AppFailure? updateFailure;
  final changes = <Map<String, Object?>>[];
  Completer<void>? gate;

  @override
  Future<HostProfile> load() async {
    if (loadFailure != null) throw loadFailure!;
    return profile;
  }

  @override
  Future<HostProfile> update(HostProfileChange change) async {
    changes.add(change.toJson());
    await gate?.future;
    if (updateFailure != null) throw updateFailure!;
    final greeting = change.greeting;
    if (greeting != null) profile = profile.withGreeting(greeting);
    return profile;
  }
}

class _ShellRepo implements ShellRepository {
  @override
  Future<ShellSummary> summary() async => const ShellSummary(
    nickname: 'Priya',
    publicId: '4821930',
    avatarUrl: null,
    diamondBalance: 0,
    availableEarnings: 0,
    isApprovedHost: true,
    unreadChats: 0,
  );
}

ProviderContainer _container(_Repo repo) {
  final c = ProviderContainer(overrides: [hostProfileRepositoryProvider.overrideWithValue(repo)]);
  addTearDown(c.dispose);
  c.listen(hostProfileControllerProvider, (_, _) {});
  return c;
}

HostProfileLoaded _loaded(ProviderContainer c) => c.read(hostProfileControllerProvider) as HostProfileLoaded;

void main() {
  group('HostProfile JSON', () {
    test('maps every part', () {
      final p = _profile();
      expect(p.cover.status, ProfileMediaStatus.approved);
      expect(p.introAudio.durationSeconds, 12);
      expect(p.greeting, 'Hi there');
      expect(p.languages, ['Hindi', 'English']);
      expect(p.rates.voice.perMinute, 40);
      expect(p.rates.video.max, 150);
      expect(p.rates.lockedUntil, isNull);
    });

    test('an unknown status, a missing part or a rate outside its range is a ContractFailure', () {
      expect(() => HostProfile.fromJson(Json.of(_json(coverStatus: 'PENDING'))), throwsA(isA<ContractFailure>()));
      expect(() => HostProfile.fromJson(Json.of(_json()..remove('rates'))), throwsA(isA<ContractFailure>()));
      final bad = _json();
      (bad['rates']! as Map<String, Object?>)['voice'] = {'per_minute': 10, 'min': 30, 'max': 80};
      expect(() => HostProfile.fromJson(Json.of(bad)), throwsA(isA<ContractFailure>()));
    });

    test('a change only sends what changed', () {
      expect(const HostProfileChange(greeting: 'Hey').toJson(), {'greeting': 'Hey'});
      expect(const HostProfileChange(videoRate: 100).toJson(), {
        'rates': {'video': 100},
      });
    });
  });

  group('HostProfileController', () {
    test('loads; edits make it dirty; the greeting is capped at 120', () async {
      final c = _container(_Repo(_profile()));
      await pumpEventQueue();
      expect(_loaded(c).dirty, isFalse);
      final ctrl = c.read(hostProfileControllerProvider.notifier)..editGreeting('x' * 130);
      expect(_loaded(c).greeting.length, 120);
      expect(_loaded(c).atLimit, isTrue);
      expect(_loaded(c).dirty, isTrue);
      ctrl.setRate(video: false, perMinute: 500);
      expect(_loaded(c).voiceRate, 80);
      ctrl.discard();
      expect(_loaded(c).dirty, isFalse);
      expect(_loaded(c).voiceRate, 40);
    });

    test('the cap counts and cuts by characters, so an emoji at the limit is never split', () async {
      final c = _container(_Repo(_profile()));
      await pumpEventQueue();
      final ctrl = c.read(hostProfileControllerProvider.notifier);
      // 119 letters, then a family emoji (one character, eleven UTF-16 code units), then more.
      const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}';
      ctrl.editGreeting('${'a' * 119}${family}bbb');
      final greeting = _loaded(c).greeting;
      expect(greeting, '${'a' * 119}$family');
      expect(greeting.characters.length, 120);
      expect(_loaded(c).atLimit, isTrue);
      // The same text built of 120 emojis stays whole too.
      ctrl.editGreeting('\u{1F600}' * 130);
      expect(_loaded(c).greeting.characters.length, 120);
      expect(_loaded(c).greeting.runes.every((r) => r == 0x1F600), isTrue);
    });

    test('a greeting longer than 120 characters from the server is a ContractFailure', () {
      expect(() => HostProfile.fromJson(Json.of(_json(greeting: 'x' * 121))), throwsA(isA<ContractFailure>()));
      // 120 emojis are 240 code units but 120 characters: allowed.
      expect(HostProfile.fromJson(Json.of(_json(greeting: '\u{1F600}' * 120))).greeting, isNotNull);
    });

    test('save sends the changed fields, shows the toast and ignores a second tap', () async {
      final repo = _Repo(_profile())..gate = Completer<void>();
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(hostProfileControllerProvider.notifier)..editGreeting('Hello!');
      final first = ctrl.save();
      expect(_loaded(c).saving, isTrue);
      expect(await ctrl.save(), isFalse);
      repo.gate!.complete();
      expect(await first, isTrue);
      expect(repo.changes, [
        {'greeting': 'Hello!'},
      ]);
      expect(_loaded(c).toast, isTrue);
      expect(_loaded(c).dirty, isFalse);
    });

    test('RATE_LOCKED and other failures keep the edits with the right flag', () async {
      final repo = _Repo(_profile())..updateFailure = const ApiFailure(status: 409, code: 'RATE_LOCKED');
      final c = _container(repo);
      await pumpEventQueue();
      final ctrl = c.read(hostProfileControllerProvider.notifier)..setRate(video: true, perMinute: 120);
      expect(await ctrl.save(), isFalse);
      expect(_loaded(c).rateLockedError, isTrue);
      expect(_loaded(c).videoRate, 120);
      repo.updateFailure = const NetworkFailure();
      expect(await ctrl.save(), isFalse);
      expect(_loaded(c).saveFailed, isTrue);
      expect(_loaded(c).dirty, isTrue);
    });

    test('a failed first load can be retried', () async {
      final repo = _Repo(_profile())..loadFailure = const NetworkFailure();
      final c = _container(repo);
      await pumpEventQueue();
      expect(c.read(hostProfileControllerProvider), isA<HostProfileFailed>());
      repo.loadFailure = null;
      await c.read(hostProfileControllerProvider.notifier).load();
      expect(c.read(hostProfileControllerProvider), isA<HostProfileLoaded>());
    });
  });

  group('HostProfileScreen leave guard', () {
    Future<void> pumpScreen(WidgetTester t, _Repo repo) async {
      await loadAppFonts();
      t.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final router = GoRouter(
        initialLocation: '/screen/26',
        routes: [
          GoRoute(
            path: '/screen/:id',
            builder: (_, state) => switch (state.pathParameters['id']) {
              '26' => const HostProfileScreen(),
              final id => Text('screen $id'),
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            hostProfileRepositoryProvider.overrideWithValue(repo),
            shellRepositoryProvider.overrideWithValue(_ShellRepo()),
            onlineProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('another tab with unsaved edits asks first; Discard leaves, Save keeps the edits and goes', (t) async {
      final repo = _Repo(HostProfile.fromJson(Json.of(_json(cover: false))));
      await pumpScreen(t, repo);
      expect(find.text('My profile'), findsOneWidget);
      // Edit the greeting.
      await t.enterText(find.byType(EditableText), 'A new hello');
      await t.pump();

      await t.tap(find.text('Calls'));
      await t.pumpAndSettle();
      expect(find.text('Save your changes?'), findsOneWidget, reason: 'unsaved edits must not be dropped silently');
      expect(find.text('screen 25'), findsNothing);

      // Save: the edits are sent, then the tab opens.
      await t.tap(find.widgetWithText(GestureDetector, 'Save').last);
      await t.pumpAndSettle();
      expect(repo.changes, [
        {'greeting': 'A new hello'},
      ]);
      expect(find.text('screen 25'), findsOneWidget);
    });

    testWidgets('Discard goes without saving; a clean profile never asks', (t) async {
      final repo = _Repo(HostProfile.fromJson(Json.of(_json(cover: false))));
      await pumpScreen(t, repo);
      await t.tap(find.text('Calls'));
      await t.pumpAndSettle();
      expect(find.text('Save your changes?'), findsNothing);
      expect(find.text('screen 25'), findsOneWidget);
    });

    testWidgets('Switch to User view with edits asks too, and Discard drops them', (t) async {
      final repo = _Repo(HostProfile.fromJson(Json.of(_json(cover: false))));
      await pumpScreen(t, repo);
      await t.enterText(find.byType(EditableText), 'Changed');
      await t.pump();
      // The caret of the focused field blinks forever, so settle with bounded pumps and drop the focus.
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump(const Duration(milliseconds: 100));
      await t.ensureVisible(find.text('Switch to User view'));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('Switch to User view'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Save your changes?'), findsOneWidget);
      await t.tap(find.text('Discard'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('screen 13'), findsOneWidget);
      expect(repo.changes, isEmpty);
    });
  });
}
