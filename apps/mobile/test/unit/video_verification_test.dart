import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_controller.dart';
import 'package:dilki_mobile/features/verification/video/video_preparer.dart';
import 'package:dilki_mobile/shared/camera/camera_permission.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart' show FacePresence;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/camera_fakes.dart';

const _hi = ScriptLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी');
const _en = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');

class _Repo implements VerificationRepository {
  ScriptLanguages scripts = const ScriptLanguages(options: [_hi, _en], defaultCode: 'hi');
  final asked = <String>[];
  int scriptRequests = 0;
  int attemptsLeft = 3;
  AppFailure? challengeError;
  AppFailure? submitError;
  String? submittedChallenge;
  Uint8List? submittedBytes;

  @override
  Future<ScriptLanguages> scriptLanguages() async {
    scriptRequests++;
    return scripts;
  }

  @override
  Future<VideoChallenge> challenge(String language) async {
    asked.add(language);
    if (challengeError != null) throw challengeError!;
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
    submittedBytes = bytes;
  }

  @override
  Future<ApplicationStatus> applicationStatus() async => ApplicationStatus.none;
  @override
  Future<HostLanguages> languages() => throw UnimplementedError();
  @override
  Future<void> saveLanguages(List<String> codes) => throw UnimplementedError();
}

class _Preparer implements VerificationVideoPreparer {
  int calls = 0;
  Completer<Uint8List>? pending;
  AppFailure? error;
  final inputs = <Uint8List>[];
  @override
  Future<Uint8List> prepare(Uint8List recording) async {
    calls++;
    inputs.add(recording);
    if (error != null) throw error!;
    return pending == null ? Uint8List.fromList([4, 5, 6]) : await pending!.future;
  }

  @override
  Future<void> cancel() async {}
}

class _Camera implements VideoCamera {
  int opens = 0;
  bool recordingStarted = false;
  bool discarded = false;
  Completer<void>? opening;
  Completer<void>? closing;
  Exception? openError;
  Exception? stopError;
  Completer<List<int>>? preparation;
  int stops = 0;
  int closes = 0;

  @override
  Future<void> open() async {
    opens++;
    final pending = opening;
    final failure = openError;
    await pending?.future;
    if (failure != null) throw failure;
  }

  @override
  Widget buildPreview() => const SizedBox.shrink();
  @override
  Future<void> startRecording() async => recordingStarted = true;
  @override
  Future<List<int>> stopRecording() async {
    stops++;
    if (stopError != null) throw stopError!;
    return preparation == null ? [1, 2, 3] : await preparation!.future;
  }

  @override
  Future<void> discardRecording() async => discarded = true;
  @override
  Future<void> close() async {
    closes++;
    await closing?.future;
  }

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
  late _Preparer preparer;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo();
    camera = _Camera();
    cameraPermission = FakeCameraPermission(CameraAccess.granted);
    mic = _Mic(PermissionAnswer.granted);
    preparer = _Preparer();
  });

  Future<ProviderContainer> start({Locale locale = const Locale('en')}) async {
    final c = ProviderContainer(
      overrides: [
        verificationRepositoryProvider.overrideWithValue(repo),
        videoCameraProvider.overrideWithValue(camera),
        verificationVideoPreparerProvider.overrideWithValue(preparer),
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

  test('the API script is available while camera opening remains pending, with recording blocked', () async {
    camera.opening = Completer<void>();
    final c = await start();
    final preparing = ctrl(c).confirmLanguage();
    await pumpEventQueue();
    final opening = state(c) as VideoPreparingCamera;
    expect(opening.challenge.challengeId, 'CH-1');
    expect(opening.challenge.sentences, isNotEmpty);
    expect(opening.languages, same(repo.scripts));
    expect(repo.asked, ['en']);
    expect(camera.opens, 1);
    await ctrl(c).record();
    await ctrl(c).tick();
    await ctrl(c).retryCamera();
    expect(state(c), same(opening));
    expect(camera.recordingStarted, isFalse);
    expect(camera.opens, 1);
    camera.opening!.complete();
    await preparing;
    expect((state(c) as VideoReady).challenge, same(opening.challenge));
  });

  test('native camera failure retains the script and retry opens only the camera', () async {
    camera.openError = PlatformException(code: 'camera_unavailable');
    final c = await start();
    await ctrl(c).confirmLanguage();
    final failed = state(c) as VideoCameraFailed;
    expect(failed.challenge.challengeId, 'CH-1');
    expect(failed.challenge.sentences, isNotEmpty);
    expect(failed.languages, same(repo.scripts));
    await ctrl(c).record();
    await ctrl(c).tick();
    expect(state(c), same(failed));
    expect(camera.recordingStarted, isFalse);

    camera.openError = null;
    camera.opening = Completer<void>();
    final retry = ctrl(c).retryCamera();
    final opening = state(c) as VideoPreparingCamera;
    expect(opening.challenge, same(failed.challenge));
    expect(opening.languages, same(failed.languages));
    expect(repo.asked, ['en']);
    expect(repo.scriptRequests, 1);
    camera.opening!.complete();
    await retry;
    expect((state(c) as VideoReady).challenge, same(failed.challenge));
    expect(camera.opens, 2);
    await ctrl(c).retryCamera();
    expect(camera.opens, 2);
  });

  test('a repeated native camera failure keeps the same challenge for another retry', () async {
    camera.openError = PlatformException(code: 'camera_unavailable');
    final c = await start();
    await ctrl(c).confirmLanguage();
    final first = state(c) as VideoCameraFailed;
    await ctrl(c).retryCamera();
    final retried = state(c) as VideoCameraFailed;
    expect(retried.challenge, same(first.challenge));
    expect(retried.languages, same(first.languages));
    expect(camera.opens, 2);
    expect(repo.asked, ['en']);
    expect(repo.scriptRequests, 1);
    expect(camera.recordingStarted, isFalse);
  });

  test('a stalled native open times out, releases the camera and permits retry with the same script', () async {
    final stalledOpen = Completer<void>();
    camera.opening = stalledOpen;
    camera.closing = Completer<void>();
    final c = await start();
    final preparing = ctrl(c).confirmLanguage();
    await pumpEventQueue();
    final first = state(c) as VideoPreparingCamera;
    await preparing.timeout(const Duration(seconds: 17));
    final failed = state(c) as VideoCameraFailed;
    expect(failed.challenge, same(first.challenge));
    expect(failed.languages, same(first.languages));
    expect(camera.closes, 1);
    expect(camera.closing!.isCompleted, isFalse);

    camera.opening = Completer<void>();
    final retry = ctrl(c).retryCamera();
    final retryOpening = state(c) as VideoPreparingCamera;
    expect(retryOpening.challenge, same(first.challenge));
    stalledOpen.complete();
    await pumpEventQueue();
    expect(state(c), same(retryOpening));
    expect(camera.closes, 1);
    camera.opening!.complete();
    await retry;
    expect((state(c) as VideoReady).challenge, same(first.challenge));
    expect(camera.opens, 2);
    expect(repo.asked, ['en']);
    expect(repo.scriptRequests, 1);
    camera.closing!.completeError(PlatformException(code: 'late_native_close_failure'));
    await pumpEventQueue();
  });

  for (final failOpening in [false, true]) {
    test('stale camera ${failOpening ? 'failure' : 'success'} cannot replace a newer setup state', () async {
      camera.opening = Completer<void>();
      if (failOpening) camera.openError = PlatformException(code: 'camera_unavailable');
      final c = await start();
      final preparing = ctrl(c).confirmLanguage();
      await pumpEventQueue();
      expect(state(c), isA<VideoPreparingCamera>());
      await ctrl(c).start();
      final newer = state(c);
      expect(newer, isA<VideoChoosingLanguage>());
      camera.opening!.complete();
      await preparing;
      expect(state(c), same(newer));
    });

    test('camera ${failOpening ? 'failure' : 'success'} after disposal completes without a state write', () async {
      camera.opening = Completer<void>();
      if (failOpening) camera.openError = PlatformException(code: 'camera_unavailable');
      final c = await start();
      final preparing = ctrl(c).confirmLanguage();
      await pumpEventQueue();
      expect(state(c), isA<VideoPreparingCamera>());
      c.dispose();
      camera.opening!.complete();
      await expectLater(preparing, completes);
      expect(camera.recordingStarted, isFalse);
    });
  }

  test('script API failure remains a load failure without opening the camera', () async {
    repo.challengeError = const NetworkFailure();
    final c = await start();
    await ctrl(c).confirmLanguage();
    expect(state(c), isA<VideoLoadFailed>());
    expect(camera.opens, 0);
    await ctrl(c).retryCamera();
    expect(camera.opens, 0);
  });

  test('script API daily-limit failure remains the daily-limit state', () async {
    repo.challengeError = const ApiFailure(status: 429, code: VideoController.dailyLimitCode);
    final c = await start();
    await ctrl(c).confirmLanguage();
    expect(state(c), isA<VideoDailyLimit>());
    expect(camera.opens, 0);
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

  test('preparation blocks submission, cancels safely and ignores late encoded bytes', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    final challenge = (state(c) as VideoReady).challenge;
    await ctrl(c).record();
    for (var i = 0; i < 3 + 14; i++) {
      await ctrl(c).tick();
    }
    camera.preparation = Completer<List<int>>();
    final pending = ctrl(c).tick();
    expect(state(c), isA<VideoPreparingClip>());
    await ctrl(c).tick();
    await ctrl(c).submit();
    expect(camera.stops, 1);
    expect(repo.submittedChallenge, isNull);
    await ctrl(c).cancel();
    expect(camera.discarded, isTrue);
    expect((state(c) as VideoReady).challenge, same(challenge));
    expect(camera.opens, 2, reason: 'Finishing the take releases the camera, so Cancel must reopen it.');
    camera.preparation!.complete([7, 8, 9]);
    await pending;
    expect(state(c), isA<VideoReady>());
  });

  test('preparation failures keep the challenge and require a fresh take', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    final challenge = (state(c) as VideoReady).challenge;
    camera.stopError = PlatformException(code: 'VIDEO_PREPARATION_FAILED');
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    expect((state(c) as VideoPreparationFailed).challenge, same(challenge));
    await ctrl(c).submit();
    expect(repo.submittedChallenge, isNull);
    await ctrl(c).retake();
    expect((state(c) as VideoReady).challenge, same(challenge));
    expect(repo.asked, ['en']);
  });

  test('Retake keeps the script; Submit sends its challenge and finishes', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    final id = (state(c) as VideoReady).challenge.challengeId;
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    await ctrl(c).retake();
    expect((state(c) as VideoReady).challenge.challengeId, id);
    expect(camera.opens, 2, reason: 'Retake opens a fresh camera after the previous take releases it.');
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    expect(state(c), isA<VideoReview>());
    expect(preparer.calls, 0, reason: 'Review must not wait for compression.');
    expect(repo.submittedChallenge, isNull);
    await ctrl(c).submit();
    expect(state(c), isA<VideoSubmitted>());
    expect(repo.submittedChallenge, id);
    expect(repo.submittedBytes, [4, 5, 6], reason: 'Only prepared bytes reach the upload repository.');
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
    expect(preparer.calls, 1, reason: 'Upload retries reuse the prepared clip.');
  });

  test('Submit waits for preparation, blocks duplicate submits and uploads only prepared bytes', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    final raw = (state(c) as VideoReview).clip;
    preparer.pending = Completer<Uint8List>();
    final submitting = ctrl(c).submit();
    expect((state(c) as VideoUploading).preparing, isTrue);
    expect(repo.submittedChallenge, isNull);
    await ctrl(c).submit();
    expect(preparer.calls, 1);
    expect(preparer.inputs.single, same(raw));
    preparer.pending!.complete(Uint8List.fromList([7, 8, 9]));
    await submitting;
    expect(repo.submittedBytes, [7, 8, 9]);
    expect(state(c), isA<VideoSubmitted>());
  });

  test('preparation failure leaves the original review clip available for retry without uploading it', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    final raw = (state(c) as VideoReview).clip;
    preparer.error = const UnexpectedFailure('encoder failed');
    await ctrl(c).submit();
    expect((state(c) as VideoUploadFailed).clip, same(raw));
    expect(repo.submittedBytes, isNull);
    preparer.error = null;
    await ctrl(c).submit();
    expect(state(c), isA<VideoSubmitted>());
    expect(repo.submittedBytes, [4, 5, 6]);
  });

  test('an unpreparable take can be replaced without leaving verification', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    preparer.error = const ContractFailure('Prepared video size is invalid');
    await ctrl(c).submit();
    expect(repo.submittedBytes, isNull);
    await ctrl(c).retake();
    expect(state(c), isA<VideoReady>());
  });

  test('raw Uint8List is reused for review and a retake discards its prepared cache', () async {
    final raw = Uint8List.fromList([1, 2, 3]);
    camera.preparation = Completer<List<int>>()..complete(raw);
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    expect((state(c) as VideoReview).clip, same(raw));
    repo.submitError = const NetworkFailure();
    await ctrl(c).submit();
    await ctrl(c).retake();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    repo.submitError = null;
    await ctrl(c).submit();
    expect(preparer.calls, 2);
  });

  test('leaving during preparation cannot start an upload when encoding completes later', () async {
    final c = await start();
    await ctrl(c).confirmLanguage();
    await ctrl(c).record();
    for (var i = 0; i < 3 + 15; i++) {
      await ctrl(c).tick();
    }
    preparer.pending = Completer<Uint8List>();
    final submitting = ctrl(c).submit();
    c.dispose();
    preparer.pending!.complete(Uint8List.fromList([7, 8, 9]));
    await submitting;
    expect(repo.submittedBytes, isNull);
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
