import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/script_widgets.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/features/verification/video/video_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

enum _Phase { guide, ready, countdown, recording, review, submitting, failed }

const _script = VideoScript(
  sentences: [
    'Hello, I am recording this video to verify my Dilki host account.',
    'I will treat everyone with respect and follow the community guidelines.',
    'My verification code is 7931. I am making this recording myself today.',
  ],
);

Widget _page(_Phase phase, {double fraction = 0.5, bool preparing = false}) => Scaffold(
  body: VideoView(
    camera: const ColoredBox(color: AppColors.slate),
    ring: 0,
    remaining: const Duration(seconds: 15),
    recording: phase == _Phase.recording,
    playButton: phase == _Phase.review,
    banner: phase == _Phase.failed ? VideoBanner.uploadFailed : null,
    prompt: null,
    checks: null,
    actions: switch (phase) {
      _Phase.guide || _Phase.ready => const VideoActionsStart(enabled: true),
      _Phase.countdown || _Phase.recording => const VideoActionsCancel(),
      _Phase.review => const VideoActionsReview(),
      _Phase.submitting => VideoActionsProgress(fraction, preparing: preparing),
      _Phase.failed => const VideoActionsTryAgain(),
    },
    showBack: phase == _Phase.ready || phase == _Phase.guide || phase == _Phase.review,
    onBack: () {},
    onStart: () {},
    onCancel: () {},
    onSubmit: () {},
    onRetake: () {},
    onTryAgain: () {},
    script: _script,
    language: const ScriptLanguage(code: 'en', name: 'English', nativeName: 'English'),
    onChangeLanguage: phase == _Phase.ready ? () {} : null,
    countdown: phase == _Phase.countdown ? 3 : null,
    positioningExample: phase == _Phase.guide ? PositioningExample.correct : null,
  ),
);

Future<ValueNotifier<_Phase>> _pump(
  WidgetTester tester,
  _Phase initial, {
  Locale locale = const Locale('en'),
  Size size = frameSize,
}) async {
  final phase = ValueNotifier(initial);
  final navigation = ValueNotifier(0);
  addTearDown(phase.dispose);
  addTearDown(navigation.dispose);
  await pumpFrame(
    tester,
    ValueListenableBuilder(
      valueListenable: phase,
      builder: (context, value, _) =>
          PageBackFrame(onBack: () => () {}, navigateBack: (_) {}, navigation: navigation, child: _page(value)),
    ),
    locale: locale,
    size: size,
  );
  return phase;
}

Future<void> _change(WidgetTester tester, ValueNotifier<_Phase> phase, _Phase next) async {
  phase.value = next;
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
}

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in [frameSize, const Size(448, 997)]) {
      testWidgets('review gives portrait and actions equal widths in ${locale.languageCode} at $size', (tester) async {
        await _pump(tester, _Phase.review, locale: locale, size: size);
        final l = lookupAppLocalizations(locale);
        final video = tester.getRect(find.byType(VideoCapturePreview));
        final submit = tester.getRect(
          find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoSubmit),
        );
        final retake = tester.getRect(
          find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoRetake),
        );
        expect(video.width / video.height, closeTo(9 / 16, 0.001));
        expect(submit.left, 24);
        expect(submit.right, size.width - 24);
        expect(retake.left, submit.left);
        expect(retake.right, submit.right);
        expect(video.center.dx, closeTo(size.width / 2, 0.1));
        expect(video.left, submit.left);
        expect(video.right, submit.right);
        expect(submit.top, greaterThan(video.bottom));
        await tester.ensureVisible(find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoRetake));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoRetake)).bottom,
          lessThanOrEqualTo(size.height - 34),
        );
        expect(find.byType(ScriptCard), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('record and review headings share the navigation row in ${locale.languageCode}', (tester) async {
      final phase = await _pump(tester, _Phase.ready, locale: locale);
      final l = lookupAppLocalizations(locale);
      for (final next in [_Phase.ready, _Phase.recording, _Phase.review, _Phase.submitting]) {
        await _change(tester, phase, next);
        final title = next == _Phase.submitting
            ? l.verifyVideoSendingTitle
            : next == _Phase.review
            ? l.verifyVideoReviewTitle
            : l.verifyVideoTitle;
        final heading = find.ancestor(of: find.text(title), matching: find.byType(Row)).first;
        expect(heading, findsOneWidget);
        expect(find.descendant(of: heading, matching: find.byType(ScriptLanguageChip)), findsOneWidget);
        final titleCenter = tester.getCenter(find.text(title));
        expect(titleCenter.dx, closeTo(frameSize.width / 2, 0.1));
        expect(titleCenter.dy, closeTo(tester.getCenter(find.byType(ScriptLanguageChip)).dy, 0.1));
        if (next != _Phase.submitting) {
          expect(find.descendant(of: heading, matching: find.byType(TopBarButton)), findsOneWidget);
          expect(titleCenter.dy, closeTo(tester.getCenter(find.byType(TopBarButton)).dy, 0.1));
        }
        for (final text in [
          l.verifyVideoSubtitle,
          l.verifyVideoReviewHint,
          l.verifyPositionCorrect,
          l.verifyPositionIncorrect,
        ]) {
          expect(find.text(text), findsNothing);
        }
        expect(find.text(l.verifyVideoPromptSending), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets('recording owns its existing header inside the real page wrapper', (tester) async {
    final phase = await _pump(tester, _Phase.ready);
    final languageY = tester.getTopLeft(find.byType(ScriptLanguageChip)).dy;
    final cameraY = tester.getTopLeft(find.byType(VideoCapturePreview)).dy;
    await _change(tester, phase, _Phase.countdown);
    expect(tester.getTopLeft(find.byType(ScriptLanguageChip)).dy, closeTo(languageY, 0.1));
    expect(tester.getTopLeft(find.byType(VideoCapturePreview)).dy, closeTo(cameraY, 0.1));
    await _change(tester, phase, _Phase.recording);
    expect(tester.getTopLeft(find.byType(ScriptLanguageChip)).dy, closeTo(languageY, 0.1));
  });

  testWidgets('capture stays stable; review and submission use portrait video without the script', (tester) async {
    final phase = await _pump(tester, _Phase.guide);
    final preview = tester.getRect(find.byType(VideoCapturePreview));
    final script = tester.getRect(find.byType(ScriptCard));
    for (final next in _Phase.values.skip(1)) {
      await _change(tester, phase, next);
      final frame = tester.getRect(find.byType(VideoCapturePreview));
      if (next == _Phase.review || next == _Phase.submitting || next == _Phase.failed) {
        expect(frame.top, preview.top);
        expect(find.byType(UploadProgress), findsNothing);
        expect(frame.width / frame.height, closeTo(9 / 16, 0.001));
        expect(find.byType(ScriptCard), findsNothing);
        expect(find.byType(PendingScriptCard), findsNothing);
      } else {
        expect(frame, preview, reason: next.name);
        expect(tester.getRect(find.byType(ScriptCard)), script, reason: next.name);
      }
      expect(find.byType(VideoViewfinder), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('review, upload and failure keep identical video and button bounds', (tester) async {
    final phase = await _pump(tester, _Phase.review, size: const Size(448, 997));
    final video = tester.getRect(find.byType(VideoCapturePreview));
    final submit = tester.getRect(find.byType(DilkiButton).first);
    for (final next in [_Phase.submitting, _Phase.failed, _Phase.submitting, _Phase.review]) {
      await _change(tester, phase, next);
      expect(tester.getRect(find.byType(VideoCapturePreview)), video, reason: next.name);
      expect(tester.getRect(find.byType(DilkiButton).first), submit, reason: next.name);
      expect(video.left, submit.left);
      expect(video.right, submit.right);
      if (next == _Phase.failed) {
        final l = lookupAppLocalizations(const Locale('en'));
        final retake = find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoRetake);
        expect(tester.getRect(retake).top, greaterThan(submit.bottom));
        expect(tester.getRect(find.byType(VideoCapturePreview)).top, video.top);
      }
      expect(find.byType(UploadProgress), findsNothing);
      expect(submit.left, 24);
      expect(submit.right, 448 - 24);
      expect(tester.takeException(), isNull);
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('button fill and label follow the real upload percentage in ${locale.languageCode}', (tester) async {
      for (final fraction in [0.0, 0.5, 1.0]) {
        await pumpFrame(tester, _page(_Phase.submitting, fraction: fraction), locale: locale);
        final action = find.byType(DilkiButton);
        await tester.ensureVisible(action);
        await tester.pump(const Duration(milliseconds: 300));
        final button = tester.getRect(action);
        final portrait = tester.getRect(find.byType(VideoCapturePreview));
        final l = lookupAppLocalizations(locale);
        final label = fraction == 1 ? l.verifyVideoFinalizing : l.verifyVideoUploading((fraction * 100).round());
        expect(find.descendant(of: action, matching: find.text(label)), findsNWidgets(2));
        expect(tester.widget<DilkiButton>(action).onPressed, isNull);
        expect(
          find.descendant(of: action, matching: find.byType(DilkiSpinner)),
          fraction == 1 ? findsNWidgets(2) : findsNothing,
        );
        expect(button.left, 24);
        expect(button.right, frameSize.width - 24);
        expect(button.top, greaterThan(portrait.bottom));
        expect(find.byType(UploadProgress), findsNothing);
        expect(tester.takeException(), isNull);
        if (locale.languageCode == 'en') {
          final frame = await captureFrame(tester);
          bool isGray(double x) {
            final pixel = frame.getPixel((x * frameScale).round(), ((button.top + 42) * frameScale).round());
            return Color.fromARGB(255, pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()) == AppColors.disabledButton;
          }

          expect(isGray(button.left + 24), fraction == 0);
          expect(isGray(button.right - 24), fraction != 1);
          if (Platform.environment['VIDEO_PROGRESS_PREVIEWS'] == '1') {
            await tester.runAsync(() async {
              final file = File('build/video-preview/upload-${(fraction * 100).round()}.png');
              await file.parent.create(recursive: true);
              await file.writeAsBytes(image.encodePng(frame));
            });
          }
        }
      }
      await pumpFrame(tester, _page(_Phase.submitting, preparing: true), locale: locale);
      final preparing = lookupAppLocalizations(locale).verifyVideoPreparing;
      final button = find.byType(DilkiButton);
      expect(find.descendant(of: button, matching: find.text(preparing)), findsOneWidget);
      expect(find.descendant(of: button, matching: find.byType(DilkiSpinner)), findsOneWidget);
      expect(tester.widget<DilkiButton>(button).onPressed, isNull);
      expect(tester.widget<DilkiButton>(button).disabledLoading, isTrue);
      expect(tester.getRect(button).left, 24);
      expect(tester.getRect(button).right, frameSize.width - 24);
      expect(tester.getRect(button).top, greaterThan(tester.getRect(find.byType(VideoCapturePreview)).bottom));
      expect(find.byType(UploadProgress), findsNothing);
      expect(find.text('0%'), findsNothing);
      expect(tester.takeException(), isNull);
      if (locale.languageCode == 'en' && Platform.environment['VIDEO_PROGRESS_PREVIEWS'] == '1') {
        final frame = await captureFrame(tester);
        await tester.runAsync(() async {
          final file = File('build/video-preview/preparing-button.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(image.encodePng(frame));
        });
      }
    });
  }

  testWidgets('button states retain the submit baseline and announce percentage only once', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpFrame(tester, _page(_Phase.review));
      final l = lookupAppLocalizations(const Locale('en'));
      final submit = find.text(l.verifyVideoSubmit);
      final button = find.ancestor(of: submit, matching: find.byType(DilkiButton));
      final offset = tester.getTopLeft(submit).dy - tester.getTopLeft(button).dy;
      for (final preparing in [true, false]) {
        await pumpFrame(tester, _page(_Phase.submitting, preparing: preparing));
        final label = preparing ? l.verifyVideoPreparing : l.verifyVideoUploading(50);
        final text = find.text(label).first;
        final action = find.byType(DilkiButton);
        expect(tester.getTopLeft(text).dy - tester.getTopLeft(action).dy, closeTo(offset, 0.01));
        final node = tester.getSemantics(action).getSemanticsData();
        expect(node.label, label);
        expect(node.value, isEmpty);
      }
    } finally {
      semantics.dispose();
    }
  });
}
