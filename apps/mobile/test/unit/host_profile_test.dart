import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/host_ops/profile/data/host_profile_repository.dart';
import 'package:frndu_mobile/features/host_ops/profile/host_profile_controller.dart';

Map<String, Object?> _json({String coverStatus = 'APPROVED', String? greeting = 'Hi there'}) => {
  'cover': {'url': 'https://x/cover.jpg', 'status': coverStatus},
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
}
