import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dilki_mobile/features/verification/video/positioning_guide.dart';
import 'package:dilki_mobile/features/verification/video/script_widgets.dart';
import 'package:dilki_mobile/features/verification/video/video_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The banner under the timer of 08 (in place of the prompt bar).
enum VideoBanner {
  lowLight,
  offCentre,
  faceLost,
  dailyLimit,
  offline,
  uploadPaused,
  uploadFailed,
  preparationFailed,
  error,
  cameraUnavailable,
}

/// A pre-check chip of 08.
enum VideoCheck { face, light, mic }

/// The bottom actions of 08.
sealed class VideoActions {
  const VideoActions();
}

final class VideoActionsStart extends VideoActions {
  const VideoActionsStart({required this.enabled});
  final bool enabled;
}

final class VideoActionsCancel extends VideoActions {
  const VideoActionsCancel();
}

final class VideoActionsPrepare extends VideoActions {
  const VideoActionsPrepare();
}

final class VideoActionsRetake extends VideoActions {
  const VideoActionsRetake();
}

final class VideoActionsReview extends VideoActions {
  const VideoActionsReview();
}

final class VideoActionsProgress extends VideoActions {
  const VideoActionsProgress(this.fraction, {this.preparing = false});
  final double fraction;
  final bool preparing;
}

final class VideoActionsTryAgain extends VideoActions {
  const VideoActionsTryAgain();
}

/// Setup recovery stays in the capture layout, separate from retrying a video upload.
final class VideoActionsRetrySetup extends VideoActions {
  const VideoActionsRetrySetup({this.camera = false, required this.enabled});
  final bool camera;
  final bool enabled;
}

/// The prompt bar: [text] and which of [count] dots is current ([step] is 0-based; a step
/// of [count] or more lights no dot).
class VideoPrompt {
  const VideoPrompt({required this.text, required this.step, required this.count});
  final String text;
  final int step;
  final int count;
}

/// The script of 08: its lines and the one to read now (null before recording).
class VideoScript {
  const VideoScript({required this.sentences, this.current});
  final List<String> sentences;
  final int? current;
}

/// The open language sheet of 08.
class VideoLanguageSheet {
  const VideoLanguageSheet({
    required this.languages,
    required this.selected,
    required this.onSelect,
    required this.onContinue,
    required this.onDismiss,
  });
  final List<ScriptLanguage> languages;
  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback? onContinue;

  /// Tap on the scrim; null keeps the sheet up (there is no script behind it yet).
  final VoidCallback? onDismiss;
}

/// One header, preview frame and script layout across setup, recording, review and upload.
/// State changes replace content and controls without switching page structures.
class VideoView extends StatelessWidget {
  const VideoView({
    super.key,
    required this.camera,
    required this.ring,
    required this.remaining,
    required this.recording,
    required this.playButton,
    required this.banner,
    required this.prompt,
    required this.checks,
    required this.actions,
    required this.showBack,
    required this.onBack,
    required this.onStart,
    required this.onCancel,
    required this.onSubmit,
    required this.onRetake,
    required this.onTryAgain,
    this.script,
    this.language,
    this.onChangeLanguage,
    this.countdown,
    this.sheet,
    this.captureSetup = false,
    this.positioningExample,
    this.onSkipGuide,
    this.onReplayGuide,
    this.capturePreviewKey,
  });

  final VideoScript? script;

  final ScriptLanguage? language;
  final VoidCallback? onChangeLanguage;
  final int? countdown;
  final VideoLanguageSheet? sheet;
  final bool captureSetup;
  final PositioningExample? positioningExample;
  final VoidCallback? onSkipGuide;
  final VoidCallback? onReplayGuide;
  final GlobalKey? capturePreviewKey;

  final Widget? camera;
  final double ring;

  /// Time left on the clip (the timer shows mm:ss).
  final Duration? remaining;
  final bool recording;
  final bool playButton;
  final VideoBanner? banner;
  final VideoPrompt? prompt;

  /// The pre-check chips, with the failing one, or null when hidden.
  final ({VideoCheck? failing})? checks;
  final VideoActions actions;
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onStart;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;
  final VoidCallback onRetake;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) => _withSheet(_capturePage(context, AppLocalizations.of(context), script));

  Widget _capturePage(BuildContext context, AppLocalizations l, VideoScript? script) {
    final lang = language;
    final playback =
        actions is VideoActionsReview || actions is VideoActionsProgress || actions is VideoActionsTryAgain;
    final titleTexts = [l.verifyVideoTitle, l.verifyVideoReviewTitle, l.verifyVideoSendingTitle];
    final preview = Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: positioningExample != null,
      label: positioningExample == PositioningExample.correct
          ? l.verifyPositionCorrect
          : positioningExample == PositioningExample.incorrect
          ? l.verifyPositionIncorrect
          : null,
      child: VideoCapturePreview(
        key: capturePreviewKey,
        camera: camera,
        remaining: remaining,
        recording: recording,
        countdown: countdown,
        positioningExample: positioningExample,
        onSkipGuide: onSkipGuide,
        onReplayGuide: onReplayGuide,
        showFaceGuide: !playback,
        preserveCameraSemantics: playback,
      ),
    );
    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          Expanded(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final bottomPadding = 24 + MediaQuery.paddingOf(context).bottom;
                final copyWidth = viewport.maxWidth - 48;
                // Fixed control slots keep the title still when the language chip's
                // chevron disappears during recording or review.
                final inlineHeading = viewport.maxWidth >= 384 && MediaQuery.textScalerOf(context).scale(18) <= 27;
                final headingWidth = inlineHeading ? viewport.maxWidth - 272 : copyWidth;
                final titleHeight = _StableCopy.maxHeight(context, titleTexts, AppText.h4, headingWidth);
                final controlHeight = (MediaQuery.textScalerOf(context).scale(AppText.label.lineHeight) + 14).clamp(
                  48.0,
                  double.infinity,
                );
                final headerHeight =
                    (inlineHeading
                        ? titleHeight.clamp(controlHeight, double.infinity)
                        : controlHeight + 8 + titleHeight) +
                    8;
                final leading = showBack
                    ? TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back)
                    : actions is VideoActionsCancel || actions is VideoActionsPrepare
                    ? TopBarButton(glyph: LucideGlyph.x, onTap: onCancel, semanticLabel: l.verifyVideoCancel)
                    : const SizedBox.square(dimension: 48);
                final trailing = SizedBox(
                  width: 112,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: lang == null
                        ? const SizedBox.square(dimension: 48)
                        : ScriptLanguageChip(language: lang, onTap: onChangeLanguage),
                  ),
                );
                final heading = Semantics(
                  header: true,
                  child: _StableCopy(
                    texts: titleTexts,
                    active: actions is VideoActionsProgress
                        ? l.verifyVideoSendingTitle
                        : actions is VideoActionsReview || actions is VideoActionsTryAgain
                        ? l.verifyVideoReviewTitle
                        : l.verifyVideoTitle,
                    style: AppText.h4,
                  ),
                );
                final reservedHeight =
                    headerHeight +
                    12 +
                    12 +
                    124 +
                    bottomPadding +
                    (playback && banner != null ? 68 : 0) +
                    (banner == null || playback ? 0 : _Banner(banner!).height(context, copyWidth) + 12);
                final portraitHeight = (viewport.maxHeight - reservedHeight).clamp(200 * 16 / 9, copyWidth * 16 / 9);
                final contentWidth = copyWidth;
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.only(bottom: bottomPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Keep owning the header while Back is replaced or hidden during capture/upload.
                      PageBackControl(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: inlineHeading
                              ? Row(
                                  children: [
                                    SizedBox(
                                      width: 136,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 12),
                                        child: Align(alignment: Alignment.centerLeft, child: leading),
                                      ),
                                    ),
                                    Expanded(child: heading),
                                    SizedBox(
                                      width: 136,
                                      child: Padding(padding: const EdgeInsets.only(right: 24), child: trailing),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(left: 12, right: 24),
                                      child: Row(children: [leading, const Spacer(), trailing]),
                                    ),
                                    const SizedBox(height: 8),
                                    Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: heading),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: SizedBox(
                          width: contentWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: SizedBox(
                                  width: playback ? portraitHeight * 9 / 16 : contentWidth,
                                  height: playback ? portraitHeight : (contentWidth * 0.94).clamp(200, 400),
                                  child: preview,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (banner != null && !playback) ...[_Banner(banner!), const SizedBox(height: 12)],
                              if (!playback) ...[
                                if (script == null)
                                  const PendingScriptCard()
                                else
                                  ScriptCard(sentences: script.sentences, current: script.current),
                                const SizedBox(height: 12),
                              ],
                              // Reserve action space across recording and the two review controls.
                              ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 124),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (final (i, action) in _actions(l).indexed) ...[
                                      if (i > 0) const SizedBox(height: 12),
                                      action,
                                    ],
                                    if (playback && banner != null) ...[
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        height: 56,
                                        child: SingleChildScrollView(child: _Banner(banner!, compact: true)),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _withSheet(Widget screen) {
    final open = sheet;
    if (open == null) return screen;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: screen),
        GestureDetector(
          onTap: open.onDismiss,
          child: ColoredBox(color: AppColors.scrim),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ScriptLanguageSheet(
            languages: open.languages,
            selected: open.selected,
            onSelect: open.onSelect,
            onContinue: open.onContinue,
          ),
        ),
      ],
    );
  }

  List<Widget> _actions(AppLocalizations l) => switch (actions) {
    VideoActionsStart(:final enabled) => [
      DilkiButton(label: l.verifyVideoStart, iconLeft: LucideGlyph.play, onPressed: enabled ? onStart : null),
    ],
    VideoActionsCancel() => [DilkiButton(label: l.verifyVideoCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel)],
    VideoActionsPrepare() => [DilkiButton(label: l.verifyVideoPreparing, loading: true, onPressed: null)],
    VideoActionsRetake() => [
      DilkiButton(label: l.verifyVideoRetake, iconLeft: LucideGlyph.rotateCcw, onPressed: onRetake),
    ],
    VideoActionsReview() => [
      DilkiButton(label: l.verifyVideoSubmit, onPressed: onSubmit),
      DilkiButton(
        label: l.verifyVideoRetake,
        iconLeft: LucideGlyph.rotateCcw,
        kind: DilkiButtonKind.ghost,
        onPressed: onRetake,
      ),
    ],
    VideoActionsProgress(preparing: true) => [
      DilkiButton(label: l.verifyVideoPreparing, loading: true, disabledLoading: true, onPressed: null),
    ],
    VideoActionsProgress(:final fraction) => [
      DilkiButton(
        label: fraction >= 1 ? l.verifyVideoFinalizing : l.verifyVideoUploading((fraction.clamp(0, 1) * 100).round()),
        loading: fraction >= 1,
        uploadProgress: fraction,
        onPressed: null,
      ),
    ],
    VideoActionsTryAgain() => [
      DilkiButton(label: l.verifyVideoTryAgain, onPressed: onTryAgain),
      DilkiButton(
        label: l.verifyVideoRetake,
        kind: DilkiButtonKind.ghost,
        iconLeft: LucideGlyph.rotateCcw,
        onPressed: onRetake,
      ),
    ],
    VideoActionsRetrySetup(:final camera, :final enabled) => [
      DilkiButton(
        label: camera ? l.verifyCameraRetry : l.verifyVideoTryAgain,
        iconLeft: LucideGlyph.rotateCcw,
        onPressed: enabled ? onTryAgain : null,
      ),
    ],
  };
}

/// Reserve the same space for every phase's copy, including longer translations.
class _StableCopy extends StatelessWidget {
  const _StableCopy({required this.texts, required this.active, required this.style});
  final List<String> texts;
  final String active;
  final FStyle style;

  static double maxHeight(BuildContext context, List<String> texts, FStyle style, double width) {
    var height = 0.0;
    for (final text in texts.toSet()) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.textStyle(text: text),
        ),
        strutStyle: style.strut,
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      )..layout(maxWidth: width);
      if (painter.height > height) height = painter.height;
      painter.dispose();
    }
    return height;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: active,
    excludeSemantics: true,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final text in texts.toSet())
          Opacity(
            opacity: text == active ? 1 : 0,
            child: FText(text, style: style, align: TextAlign.center),
          ),
      ],
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner(this.banner, {this.compact = false});
  final VideoBanner banner;
  final bool compact;

  (String, BannerVariant) content(AppLocalizations l) => switch (banner) {
    VideoBanner.lowLight => (l.verifyVideoLowLight, BannerVariant.warning),
    VideoBanner.offCentre => (l.verifyVideoOffCentre, BannerVariant.warning),
    VideoBanner.faceLost => (l.verifyVideoFaceLost, BannerVariant.warning),
    VideoBanner.dailyLimit => (l.verifyVideoDailyLimit, BannerVariant.clock),
    VideoBanner.offline => (l.offlineBanner, BannerVariant.offline),
    VideoBanner.uploadPaused => (l.verifyVideoUploadPaused, BannerVariant.error),
    VideoBanner.uploadFailed => (l.verifyVideoSubmitFailed, BannerVariant.error),
    VideoBanner.preparationFailed => (l.verifyVideoPreparationFailed, BannerVariant.error),
    VideoBanner.error => (l.genericError, BannerVariant.error),
    VideoBanner.cameraUnavailable => (l.verifyCameraUnavailable, BannerVariant.error),
  };

  double height(BuildContext context, double width) =>
      (_StableCopy.maxHeight(context, [content(AppLocalizations.of(context)).$1], AppText.notice, width - 64) + 24)
          .clamp(44.0, double.infinity);

  @override
  Widget build(BuildContext context) {
    final (message, variant) = content(AppLocalizations.of(context));
    return PersistentBanner(message: message, variant: variant, compact: compact);
  }
}
