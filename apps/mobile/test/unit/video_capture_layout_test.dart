import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/script_widgets.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/features/verification/video/video_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const _english = ScriptLanguage(code: 'en', name: 'English', nativeName: 'English');
const _sentences = [
  'Hello, I am recording this video to verify my Dilki host account.',
  'I will treat everyone with respect and follow the community guidelines.',
  'My verification code is 8783. I am making this recording myself today.',
];
const _feedKey = ValueKey('live-verification-camera');

Widget _page({
  VoidCallback? onStart,
  VoidCallback? onLanguage,
  VoidCallback? onCancel,
  bool recording = false,
  int? countdown,
  VideoBanner? banner,
  PositioningExample? example,
  VoidCallback? onSkip,
  VoidCallback? onReplay,
}) => Scaffold(
  body: VideoView(
    camera: const ColoredBox(key: _feedKey, color: AppColors.slate),
    ring: recording ? 0.2 : 0,
    remaining: Duration(seconds: recording ? 12 : 15),
    recording: recording,
    playButton: false,
    banner: banner,
    prompt: null,
    checks: null,
    actions: recording || countdown != null ? const VideoActionsCancel() : VideoActionsStart(enabled: banner == null),
    showBack: !recording && countdown == null,
    onBack: () {},
    onStart: onStart ?? () {},
    onCancel: onCancel ?? () {},
    onSubmit: () {},
    onRetake: () {},
    onTryAgain: () {},
    script: VideoScript(sentences: _sentences, current: recording ? 1 : null),
    language: _english,
    onChangeLanguage: recording || countdown != null ? null : onLanguage,
    countdown: countdown,
    positioningExample: example,
    onSkipGuide: onSkip,
    onReplayGuide: onReplay,
  ),
);

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('Replay and timer capsules match in ${locale.languageCode} at enlarged text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var replayed = 0;
      await pumpFrame(
        tester,
        _page(onReplay: () => replayed++),
        locale: locale,
        size: const Size(320, 568),
      );
      final pills = find.byType(VideoPreviewPill);
      expect(pills, findsNWidgets(2));
      expect(tester.getSize(pills.at(0)), tester.getSize(pills.at(1)));
      expect(tester.getRect(pills.at(0)).top, tester.getRect(pills.at(1)).top);
      final replay = find.text(lookupAppLocalizations(locale).verifyPositionReplay);
      await tester.ensureVisible(replay);
      await tester.pumpAndSettle();
      await tester.tap(replay);
      expect(replayed, 1);
      expect(tester.takeException(), isNull);
    });
    testWidgets('positioning labels and Skip fit ${locale.languageCode} at maximum text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var skipped = 0;
      await pumpFrame(
        tester,
        _page(example: PositioningExample.incorrect, onSkip: () => skipped++),
        locale: locale,
        size: const Size(320, 568),
      );
      final skip = find.text(lookupAppLocalizations(locale).verifyPositionSkip);
      await tester.ensureVisible(skip);
      await tester.pumpAndSettle();
      await tester.tap(skip);
      expect(skipped, 1);
      expect(tester.takeException(), isNull);
    });
    for (final (size, scale) in [
      (const Size(448, 997), 1.0),
      (const Size(320, 568), 1.6),
      (const Size(320, 568), 3.2),
    ]) {
      testWidgets('capture remains usable in ${locale.languageCode} at $size, text scale $scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var started = 0;
        var languageOpened = 0;
        await pumpFrame(
          tester,
          _page(onStart: () => started++, onLanguage: () => languageOpened++),
          locale: locale,
          size: size,
        );
        final l = lookupAppLocalizations(locale);
        expect(tester.takeException(), isNull);
        expect(find.descendant(of: find.byType(VideoCapturePreview), matching: find.byKey(_feedKey)), findsOneWidget);
        final language = find.byType(ScriptLanguageChip);
        expect(tester.getRect(language).right, closeTo(size.width - 24, 0.1));
        // The lower edge must stay interactive at maximum accessibility scale.
        await tester.tapAt(tester.getRect(language).bottomCenter - const Offset(0, 2));
        expect(languageOpened, 1);
        for (final sentence in _sentences) {
          expect(find.text(sentence), findsOneWidget);
        }
        expect(find.text(l.verifyScriptStepLight), findsNothing);
        expect(find.text(l.verifyScriptStepRead), findsNothing);
        expect(find.text(l.verifyScriptStepTime(15)), findsNothing);
        final startButton = find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.verifyVideoStart);
        final cameraRect = tester.getRect(find.byType(VideoCapturePreview));
        final scriptRect = tester.getRect(find.byType(ScriptCard));
        final buttonRect = tester.getRect(startButton);
        expect(scriptRect.top - cameraRect.bottom, closeTo(12, 0.1));
        expect(buttonRect.top - scriptRect.bottom, closeTo(12, 0.1));
        expect(tester.widget<DilkiButton>(startButton).iconLeft, LucideGlyph.play);
        await tester.ensureVisible(find.text(_sentences.last));
        await tester.pumpAndSettle();
        await tester.ensureVisible(startButton);
        await tester.pumpAndSettle();
        await tester.tap(startButton);
        expect(started, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('countdown and recording retain the camera, script and cancel action', (tester) async {
    var cancelled = 0;
    await pumpFrame(tester, _page(countdown: 3, onCancel: () => cancelled++));
    expect(find.byType(CountdownBadge), findsOneWidget);
    expect(find.byKey(_feedKey), findsOneWidget);
    final l = AppLocalizations.of(frameContext());
    await tester.tap(find.text(l.verifyVideoCancel));
    expect(cancelled, 1);
    await pumpFrame(tester, _page(recording: true, onCancel: () => cancelled++));
    expect(find.byType(CountdownBadge), findsNothing);
    expect(find.text('00:12'), findsOneWidget);
    expect(find.text(l.verifyScriptNow), findsOneWidget);
    expect(tester.widget<ScriptLanguageChip>(find.byType(ScriptLanguageChip)).onTap, isNull);
    await tester.tap(find.text(l.verifyVideoCancel));
    expect(cancelled, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('precheck warning keeps the script available and recording disabled', (tester) async {
    var started = 0;
    await pumpFrame(tester, _page(banner: VideoBanner.lowLight, onStart: () => started++));
    final l = AppLocalizations.of(frameContext());
    expect(find.text(l.verifyVideoLowLight), findsOneWidget);
    expect(find.text(_sentences.last), findsOneWidget);
    await tester.ensureVisible(find.text(l.verifyVideoStart));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.verifyVideoStart));
    expect(started, 0);
    expect(tester.takeException(), isNull);
  });
}
