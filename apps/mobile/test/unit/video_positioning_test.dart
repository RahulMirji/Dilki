import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/script_widgets.dart';
import 'package:dilki_mobile/features/verification/video/verification_playback.dart';
import 'package:dilki_mobile/features/verification/video/video_camera.dart';
import 'package:dilki_mobile/features/verification/video/video_controller.dart';
import 'package:dilki_mobile/features/verification/video/video_screen.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/features/verification/video/video_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/camera/live_camera.dart' show FacePresence;
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const _en = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');
const _hi = ScriptLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी');
const _languages = ScriptLanguages(options: [_en, _hi], defaultCode: 'en');
const _challenge = VideoChallenge(
  challengeId: 'guide-test',
  language: 'en',
  duration: Duration(seconds: 15),
  attemptsLeft: 3,
  sentences: [
    'Hello, I am recording this video to verify my Dilki host account.',
    'I will treat everyone with respect and follow the community guidelines.',
    'My verification code is 7931. I am making this recording myself today.',
  ],
);
const _liveKey = ValueKey('real-camera-preview');

class _Video extends VideoController {
  _Video(this.initial);
  final VideoState initial;
  int starts = 0;
  int cameraRetries = 0;
  int setupRetries = 0;
  int retakes = 0;
  final clip = Uint8List(0);
  void change(VideoState next) => state = next;

  void recording() =>
      state = const VideoRecording(challenge: _challenge, languages: _languages, elapsed: Duration(seconds: 1));
  void review() => state = VideoReview(challenge: _challenge, languages: _languages, clip: clip);
  void submitting() => state = VideoUploading(challenge: _challenge, languages: _languages, clip: clip, fraction: 0.5);

  void cameraFailed() => state = const VideoCameraFailed(challenge: _challenge, languages: _languages);

  @override
  Future<void> retryCamera() async {
    cameraRetries++;
    state = const VideoReady(challenge: _challenge, languages: _languages);
  }

  @override
  Future<void> start() async {
    setupRetries++;
    state = const VideoChoosingLanguage(languages: _languages, selected: 'en');
  }

  @override
  VideoState build() => initial;

  @override
  Future<void> confirmLanguage() async => state = const VideoReady(challenge: _challenge, languages: _languages);

  @override
  void changeLanguage() =>
      state = const VideoChoosingLanguage(languages: _languages, selected: 'en', previous: _challenge);

  @override
  Future<void> record() async {
    starts++;
    state = const VideoCountdown(challenge: _challenge, languages: _languages, left: 3);
  }

  @override
  Future<void> retake() async {
    retakes++;
    state = const VideoReady(challenge: _challenge, languages: _languages);
  }
}

class _Camera implements VideoCamera {
  @override
  Widget buildPreview() => const ColoredBox(key: _liveKey, color: AppColors.slate);
  @override
  Future<void> open() async {}
  @override
  Future<void> close() async {}
  @override
  Future<void> startRecording() async {}
  @override
  Future<void> discardRecording() async {}
  @override
  Future<List<int>> stopRecording() async => [];
  @override
  Stream<FacePresence> get faces => const Stream.empty();
}

VideoView _view(WidgetTester tester) => tester.widget<VideoView>(find.byType(VideoView));
DilkiButton _startButton(WidgetTester tester) => tester.widget<DilkiButton>(
  find.byWidgetPredicate(
    (widget) => widget is DilkiButton && widget.label == lookupAppLocalizations(const Locale('en')).verifyVideoStart,
  ),
);

Future<void> _pump(WidgetTester tester, _Video video, {Size size = const Size(448, 997), bool routed = false}) async {
  final navigation = ValueNotifier(0);
  addTearDown(navigation.dispose);
  await pumpFrame(
    tester,
    routed
        ? PageBackFrame(onBack: () => () {}, navigateBack: (_) {}, navigation: navigation, child: const VideoScreen())
        : const VideoScreen(),
    size: size,
    overrides: [
      videoControllerProvider.overrideWith(() => video),
      videoCameraProvider.overrideWithValue(_Camera()),
      onlineProvider.overrideWith((ref) => Stream.value(true)),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

void main() {
  testWidgets('system Back cannot leave countdown, recording, finishing or an active upload', (tester) async {
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video);
    for (final state in [
      const VideoCountdown(challenge: _challenge, languages: _languages, left: 3),
      const VideoRecording(challenge: _challenge, languages: _languages, elapsed: Duration.zero),
      const VideoPreparingClip(challenge: _challenge, languages: _languages),
      VideoUploading(challenge: _challenge, languages: _languages, clip: video.clip, fraction: 0, preparing: true),
      VideoUploading(challenge: _challenge, languages: _languages, clip: video.clip, fraction: 1),
    ]) {
      video.change(state);
      await tester.pump();
      final context = tester.element(find.byType(VideoScreen));
      expect(ModalRoute.of(context)!.popDisposition, RoutePopDisposition.doNotPop);
      expect(await Navigator.of(context).maybePop(), isTrue);
      expect(find.byType(VideoScreen), findsOneWidget);
    }
    video.review();
    await tester.pump();
    expect(ModalRoute.of(tester.element(find.byType(VideoScreen)))!.popDisposition, RoutePopDisposition.bubble);
    expect(tester.takeException(), isNull);
  });

  testWidgets('post-submit preparation failure shows recording guidance and an actionable Retake', (tester) async {
    final video = _Video(
      VideoUploadFailed(challenge: _challenge, languages: _languages, clip: Uint8List(0), preparationFailed: true),
    );
    await _pump(tester, video);
    final l = AppLocalizations.of(frameContext());
    expect(find.text(l.verifyVideoPreparationFailed), findsOneWidget);
    expect(find.text(l.verifyVideoSubmitFailed), findsNothing);
    await tester.ensureVisible(find.text(l.verifyVideoRetake));
    await tester.tap(find.text(l.verifyVideoRetake));
    await tester.pump();
    expect(video.retakes, 1);
    expect(_view(tester).actions, isA<VideoActionsStart>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera setup failure retains the API script, runs the guide and retries the camera', (tester) async {
    final video = _Video(const VideoPreparingCamera(challenge: _challenge, languages: _languages));
    await _pump(tester, video);
    final l = AppLocalizations.of(frameContext());
    expect(_view(tester).script!.sentences, _challenge.sentences);
    expect(find.byType(PendingScriptCard), findsNothing);
    expect(_startButton(tester).onPressed, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    video.cameraFailed();
    await tester.pump();
    expect(find.text(l.verifyCameraUnavailable), findsOneWidget);
    expect(find.text(l.genericError), findsNothing);
    expect(_view(tester).script!.sentences, _challenge.sentences);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.correct);
    final retry = find.text(l.verifyCameraRetry);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pump();
    expect(video.cameraRetries, 1);
    expect(video.setupRetries, 0);
    expect(_view(tester).script!.sentences, _challenge.sentences);
    await tester.pump(const Duration(seconds: 4));
    expect(_view(tester).positioningExample, isNull);
    expect(_startButton(tester).onPressed, isNotNull);
    expect(video.starts, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an API setup error offers retry instead of a permanently disabled Start', (tester) async {
    final video = _Video(const VideoLoadFailed());
    await _pump(tester, video);
    final l = AppLocalizations.of(frameContext());
    expect(find.text(l.failureUnexpectedBody), findsOneWidget);
    final retry = find.text(l.verifyVideoTryAgain);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pump();
    expect(video.setupRetries, 1);
    expect(video.cameraRetries, 0);
    expect(find.byType(ScriptLanguageSheet), findsOneWidget);
    expect(video.starts, 0);
  });
  testWidgets('visible Retake returns to the previous recording setup and keeps the script', (tester) async {
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video, routed: true);
    final l = AppLocalizations.of(frameContext());
    await tester.tap(find.text(l.verifyPositionSkip));
    await tester.pumpAndSettle();
    video.review();
    await tester.pumpAndSettle();
    final retake = find.text(l.verifyVideoRetake);
    await tester.ensureVisible(retake);
    await tester.pumpAndSettle();
    expect(tester.getRect(retake).bottom, lessThan(997 - 34));
    await tester.tap(retake);
    await tester.pumpAndSettle();
    expect(_view(tester).actions, isA<VideoActionsStart>());
    expect(_view(tester).script!.sentences, _challenge.sentences);
    expect(find.byType(ScriptCard), findsOneWidget);
    expect(find.byKey(_liveKey), findsOneWidget);
    expect(find.byType(VerificationPlayback), findsNothing);
    expect(video.starts, 0);
    expect(video.retakes, 1);
  });
  testWidgets('routed recording stays stable; portrait review and upload keep the original challenge', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
      await _pump(tester, video, routed: true);
      final l = AppLocalizations.of(frameContext());
      await tester.tap(find.text(l.verifyPositionSkip));
      await tester.pumpAndSettle();
      final frame = tester.getRect(find.byType(VideoCapturePreview));
      final script = tester.getRect(find.byType(ScriptCard));
      await video.record();
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(VideoCapturePreview)), frame);
      for (final transition in [video.recording, video.review, video.submitting]) {
        transition();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final preview = tester.getRect(find.byType(VideoCapturePreview));
        if (_view(tester).actions is VideoActionsCancel) {
          expect(preview, frame);
          expect(tester.getRect(find.byType(ScriptCard)), script);
        } else {
          expect(preview.top, frame.top);
          expect(find.byType(UploadProgress), findsNothing);
          expect(preview.width / preview.height, closeTo(9 / 16, 0.001));
          expect(find.byType(ScriptCard), findsNothing);
        }
        expect(_view(tester).script!.sentences, _challenge.sentences);
        expect(_view(tester).language!.code, _challenge.language);
        if (_view(tester).actions is VideoActionsReview) {
          expect(find.bySemanticsLabel(l.verifyVideoPlaybackError), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
      expect(tester.widget<VerificationPlayback>(find.byType(VerificationPlayback)).enabled, isFalse);
    } finally {
      semantics.dispose();
    }
  });
  testWidgets('inline Start reveals the camera and countdown on a small screen', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video, size: const Size(320, 568));
    final l = AppLocalizations.of(frameContext());
    final skip = find.text(l.verifyPositionSkip);
    await tester.ensureVisible(skip);
    await tester.pumpAndSettle();
    await tester.tap(skip);
    await tester.pump();
    final start = find.text(l.verifyVideoStart);
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(VideoCapturePreview)).bottom, lessThan(0));
    await tester.tap(start);
    await tester.pump();
    await tester.pump();
    final countdown = tester.getRect(find.byType(CountdownBadge));
    expect(countdown.center.dy, inInclusiveRange(47.0, 462.0));
    expect(find.byKey(_liveKey), findsOneWidget);
    expect(video.starts, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('entry shows the redesigned setup beneath language choice, without running the demo', (tester) async {
    final video = _Video(const VideoChoosingLanguage(languages: _languages, selected: 'en'));
    await _pump(tester, video);
    expect(find.byType(VideoCapturePreview), findsOneWidget);
    expect(find.byType(VideoViewfinder), findsNothing);
    expect(find.byType(PendingScriptCard), findsOneWidget);
    expect(find.byType(ScriptLanguageSheet), findsOneWidget);
    expect(_view(tester).positioningExample, PositioningExample.correct);
    await tester.pump(const Duration(seconds: 10));
    expect(_view(tester).positioningExample, PositioningExample.correct);
    expect(video.starts, 0);
    expect(_startButton(tester).onPressed, isNull);
    await tester.tap(find.text(AppLocalizations.of(frameContext()).verifyScriptLanguageContinue));
    await tester.pump();
    await settleAssets(tester);
    expect(find.byType(ScriptLanguageSheet), findsNothing);
    expect(find.byType(ScriptCard), findsOneWidget);
    expect(_view(tester).positioningExample, PositioningExample.correct);
  });

  testWidgets('correct, incorrect, correct, incorrect each last two seconds; completion never records', (tester) async {
    final semantics = tester.ensureSemantics();
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video);
    final l = AppLocalizations.of(frameContext());
    expect(find.bySemanticsLabel(l.verifyPositionCorrect), findsOneWidget);
    expect(find.text(l.verifyPositionCorrect), findsNothing);
    expect(_view(tester).positioningExample, PositioningExample.correct);
    expect(_startButton(tester).onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(_view(tester).positioningExample, PositioningExample.correct);
    await tester.pump(const Duration(milliseconds: 1));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    expect(find.bySemanticsLabel(l.verifyPositionIncorrect), findsOneWidget);
    expect(find.text(l.verifyPositionIncorrect), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.correct);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, isNull);
    expect(find.byKey(_liveKey), findsOneWidget);
    expect(_startButton(tester).onPressed, isNotNull);
    expect(video.starts, 0);
    semantics.dispose();
  });

  testWidgets('Skip reveals live camera; Replay repeats the guide; Start remains a deliberate press', (tester) async {
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video);
    final l = AppLocalizations.of(frameContext());
    await tester.tap(find.text(l.verifyPositionSkip));
    await tester.pump();
    expect(_view(tester).positioningExample, isNull);
    expect(video.starts, 0);
    await tester.tap(find.text(l.verifyPositionReplay));
    await tester.pump();
    await settleAssets(tester);
    expect(_view(tester).positioningExample, PositioningExample.correct);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    await tester.tap(find.text(l.verifyPositionSkip));
    await tester.pump();
    final start = find.text(l.verifyVideoStart);
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pump();
    expect(video.starts, 1);
    expect(find.byType(CountdownBadge), findsOneWidget);
    expect(find.byType(PositioningGuideImage), findsNothing);
  });

  testWidgets('hidden app and reopened language sheet pause the guide; disposal cancels timers', (tester) async {
    final video = _Video(const VideoReady(challenge: _challenge, languages: _languages));
    await _pump(tester, video);
    await tester.pump(const Duration(seconds: 2));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    expect(_view(tester).positioningExample, PositioningExample.incorrect);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await settleAssets(tester);
    expect(_view(tester).positioningExample, PositioningExample.correct);
    video.changeLanguage();
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(ScriptLanguageSheet), findsOneWidget);
    expect(_view(tester).positioningExample, PositioningExample.correct);
    await video.confirmLanguage();
    await tester.pump();
    await settleAssets(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    expect(video.starts, 0);
    expect(tester.takeException(), isNull);
  });
}
