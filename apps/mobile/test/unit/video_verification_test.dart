import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/camera_permission.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/camera/live_camera.dart' show FacePresence;
import 'package:frndu_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';
import 'package:frndu_mobile/features/verification/video/video_camera.dart';
import 'package:frndu_mobile/features/verification/video/video_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/camera_fakes.dart';

const _hi = ScriptLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी');
const _en = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');

class _Repo implements VerificationRepository {
  ScriptLanguages scripts = const ScriptLanguages(options: [_hi, _en], defaultCode: 'hi');
  final asked = <String>[];
  int attemptsLeft = 3;
  AppFailure? submitError;
  String? submittedChallenge;

  @override
  Future<ScriptLanguages> scriptLanguages() async => scripts;

  @override
  Future<VideoChallenge> challenge(String language) async {
    asked.add(language);
    return VideoChallenge(
      challengeId: 'CH-${asked.length}',
      language: language,
      sentences: const ['One two three four.', 'Five six seven eight.', 'Nine ten eleven twelve.'],
      duration: const Duration(seconds: 15),
      attemptsLeft: attemptsLeft,
    );
  }

  @override
  Future<void> submitVideo({
    required String challengeId,
    required Uint8List bytes,
    required String contentType,
    required void Function(double) onProgress,
  }) async {
    if (submitError != null) throw submitError!;
    onProgress(1);
    submittedChallenge = challengeId;
  }

  @override
  Future<ApplicationStatus> applicationStatus() async => ApplicationStatus.none;
  @override
  Future<HostLanguages> languages() => throw UnimplementedError();
  @override
  Future<void> saveLanguages(List<String> codes) => throw UnimplementedError();
}

class _Camera implements VideoCamera {
  int opens = 0;
  bool recordingStarted = false;
  bool discarded = false;

  @override
  Future<void> open() async => opens++;
  @override
  Widget buildPreview() => const SizedBox.shrink();
  @override
  Future<void> startRecording() async => recordingStarted = true;
  @override
  Future<List<int>> stopRecording() async => [1, 2, 3];
  @override
  Future<void> discardRecording() async => discarded = true;
  @override
  Future<void> close() async {}
  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

class _Mic implements DevicePermissions {
  _Mic(this.answer);
  PermissionAnswer answer;
  int requests = 0;

  @override
  Future<PermissionAnswer> status(AppPermission permission) async => answer;
  @override
  Future<PermissionAnswer> request(AppPermission permission) async {
    requests++;
    return answer;
  }

  @override
  Future<void> openSettings() async {}
}

void main() {
  late _Repo repo;
  late _Camera camera;
  late FakeCameraPermission cameraPermission;
  late _Mic mic;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo();
    camera = _Camera();
    cameraPermission = FakeCameraPermission(CameraAccess.granted);
    mic = _Mic(PermissionAnswer.granted);
  });

  Future<ProviderContainer> start({Locale locale = const Locale('en')}) async {
    final c = ProviderContainer(
      overrides: [
        verificationRepositoryProvider.overrideWithValue(repo),
        videoCameraProvider.overrideWithValue(camera),
        cameraPermissionProvider.overrideWithValue(cameraPermission),
        devicePermissionsProvider.overrideWithValue(mic),
        localeControllerProvider.overrideWith(() => _FixedLocale(locale)),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    c.listen(videoControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  VideoController ctrl(ProviderContainer c) => c.read(videoControllerProvider.notifier);
  VideoState state(ProviderContainer c) => c.read(videoControllerProvider);

  test('two script languages: the sheet opens with the app language preselected', () async {
    final c = await start();
    expect(state(c), isA<VideoChoosingLanguage>().having((s) => s.selected, 'selected', 'en'));
    expect(camera.opens, 0);
  });

  test('an app language without a script preselects the server default', () async {
    repo.scripts = const ScriptLanguages(options: [_hi, _en], defaultCode: 'hi');
    final c = await start(locale: const Locale('ta'));
    expect((state(c) as VideoChoosingLanguage).selected, 'hi');
  });

  test('one script language skips the sheet', () async {
    repo.scripts = const ScriptLanguages(options: [_en], defaultCode: 'en');
    final c = await start();
    expect(state(c), isA<VideoReady>());
    expect(repo.asked, ['en']);
  });

  test('pick Hindi, Continue: the Hindi script with the camera open', () async {
    final c = await start();
    ctrl(c).pickLanguage('hi');
    await ctrl(c).confirmLanguage();
    final ready = state(c) as VideoReady;
    expect(ready.challenge.language, 'hi');
    expect(repo.asked, ['hi']);
    expect(camera.opens, 1);
  });

  test('the chip reopens the sheet; keeping the language keeps the script, a new one fetches another', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    final first = (state(c) as VideoReady).challenge;
    ctrl(c).changeLanguage();
    expect(state(c), isA<VideoChoosingLanguage>().having((s) => s.previous, 'previous', first));
    await ctrl(c).confirmLanguage();
    expect((state(c) as VideoReady).challenge, same(first));
    ctrl(c).changeLanguage();
    expect(ctrl(c).dismissLanguage(), isTrue);
    expect((state(c) as VideoReady).challenge, same(first));
    ctrl(c).changeLanguage();
    ctrl(c).pickLanguage('hi');
    await ctrl(c).confirmLanguage();
    expect((state(c) as VideoReady).challenge.language, 'hi');
    expect(repo.asked, ['en', 'hi']);
  });

  test('on entry there is nothing to dismiss back to', () async {
    final c = await start();
    expect(ctrl(c).dismissLanguage(), isFalse);
    expect(state(c), isA<VideoChoosingLanguage>());
  });

  test('mic denied: Permission-Denied for the mic, no script fetched', () async {
    mic.answer = PermissionAnswer.blocked;
    final c = await start();
    await ctrl(c).confirmLanguage();
    expect(
      state(c),
      isA<VideoPermissionDenied>().having((s) => s.permission, 'permission', VideoPermission.microphone),
    );
    expect(repo.asked, isEmpty);
  });

  test('camera denied comes first', () async {
    cameraPermission.next = CameraAccess.blocked;
    final c = await start();
    await ctrl(c).confirmLanguage();
    expect(state(c), isA<VideoPermissionDenied>().having((s) => s.permission, 'permission', VideoPermission.camera));
  });

  test('no tries left: Daily-Limit', () async {
    repo.attemptsLeft = 0;
    final c = await start();
    await ctrl(c).confirmLanguage();
    expect(state(c), isA<VideoDailyLimit>());
  });

  test('the languages fail to load: the error state', () async {
    final failing = _FailingRepo();
    final c = ProviderContainer(
      overrides: [
        verificationRepositoryProvider.overrideWithValue(failing),
        videoCameraProvider.overrideWithValue(camera),
        localeControllerProvider.overrideWith(() => _FixedLocale(const Locale('en'))),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    c.listen(videoControllerProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(videoControllerProvider), isA<VideoLoadFailed>());
  });

  test('Start: 3-2-1, then the take; the highlighted line moves with the clock; Review at 15 s', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    expect(state(c), isA<VideoCountdown>().having((s) => s.left, 'left', 3));
    await ctrl(c).tick();
    await ctrl(c).tick();
    expect((state(c) as VideoCountdown).left, 1);
    expect(camera.recordingStarted, isFalse);
    await ctrl(c).tick();
    expect(camera.recordingStarted, isTrue);
    expect(state(c), isA<VideoRecording>().having((s) => s.sentenceIndex, 'line', 0));
    for (var i = 0; i < 7; i++) {
      await ctrl(c).tick();
    }
    expect((state(c) as VideoRecording).sentenceIndex, 1);
    for (var i = 0; i < 4; i++) {
      await ctrl(c).tick();
    }
    expect((state(c) as VideoRecording).sentenceIndex, 2);
    for (var i = 0; i < 4; i++) {
      await ctrl(c).tick();
    }
    expect(state(c), isA<VideoReview>());
  });

  test('Cancel during the countdown returns to Ready without recording', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    await ctrl(c).cancel();
    expect(state(c), isA<VideoReady>());
    expect(camera.recordingStarted, isFalse);
  });

  test('Retake keeps the script; Submit sends its challenge and finishes', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    final id = (state(c) as VideoReady).challenge.challengeId;
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    ctrl(c).retake();
    expect((state(c) as VideoReady).challenge.challengeId, id);
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    await ctrl(c).submit();
    expect(state(c), isA<VideoSubmitted>());
    expect(repo.submittedChallenge, id);
  });

  test('a failed upload keeps the clip for Try again', () async {
    repo.submitError = const NetworkFailure();
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    await ctrl(c).submit();
    expect(state(c), isA<VideoUploadFailed>());
    repo.submitError = null;
    await ctrl(c).submit();
    expect(state(c), isA<VideoSubmitted>());
  });

  group('sentenceAt', () {
    const total = Duration(seconds: 10);
    test('shares the clip by sentence length', () {
      const lines = ['aaaa', 'aaaaaaaaaaaa', 'aaaa']; // 2 s, 6 s, 2 s
      expect(sentenceAt(lines, Duration.zero, total), 0);
      expect(sentenceAt(lines, const Duration(milliseconds: 1999), total), 0);
      expect(sentenceAt(lines, const Duration(seconds: 2), total), 1);
      expect(sentenceAt(lines, const Duration(seconds: 7), total), 1);
      expect(sentenceAt(lines, const Duration(seconds: 8), total), 2);
      expect(sentenceAt(lines, total, total), 2);
    });
  });

  group('contract', () {
    test('a challenge without sentences is a contract failure', () {
      expect(
        () => VideoChallenge.fromJson({
          'challenge_id': 'CH-1',
          'language': 'en',
          'sentences': <String>[],
          'duration_seconds': 15,
          'attempts_left': 3,
        }),
        throwsA(isA<ContractFailure>()),
      );
    });
    test('script languages: an unknown default falls back to the first option; none is a contract failure', () {
      final l = ScriptLanguages.fromJson({
        'options': [
          {'code': 'en', 'name': 'English', 'native_name': 'English'},
        ],
        'default': 'xx',
      });
      expect(l.defaultCode, 'en');
      expect(() => ScriptLanguages.fromJson({'options': <Object>[], 'default': 'en'}), throwsA(isA<ContractFailure>()));
    });
  });
}

class _FixedLocale extends LocaleController {
  _FixedLocale(this._locale);
  final Locale _locale;

  @override
  Locale build() => _locale;
}

class _FailingRepo extends _Repo {
  @override
  Future<ScriptLanguages> scriptLanguages() async => throw const NetworkFailure();
}
