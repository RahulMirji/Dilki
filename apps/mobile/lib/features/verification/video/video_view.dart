import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/verification/data/verification_repository.dart';
import 'package:frndu_mobile/features/verification/video/script_widgets.dart';
import 'package:frndu_mobile/features/verification/video/video_viewfinder.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The banner under the timer of 08 (in place of the prompt bar).
enum VideoBanner { lowLight, offCentre, faceLost, dailyLimit, offline, uploadPaused, error }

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

final class VideoActionsReview extends VideoActions {
  const VideoActionsReview();
}

final class VideoActionsProgress extends VideoActions {
  const VideoActionsProgress(this.fraction);
  final double fraction;
}

final class VideoActionsTryAgain extends VideoActions {
  const VideoActionsTryAgain();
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

/// 08 Video Verification, drawn from its inputs (`s08_body()` in `_gen/screens_c.py`), with the
/// script-reading states (`s08_script()`): the language chip, the steps strip, the script card
/// (a teleprompter while recording), the 3-2-1 countdown and the language sheet. [script] picks
/// the script layout; without it (Review, Uploading, the error states) 08 keeps the classic one.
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
    this.stepsSeconds,
    this.language,
    this.onChangeLanguage,
    this.countdown,
    this.sheet,
  });

  final VideoScript? script;

  /// The clip length for the steps card; null hides the card.
  final int? stepsSeconds;
  final ScriptLanguage? language;
  final VoidCallback? onChangeLanguage;
  final int? countdown;
  final VideoLanguageSheet? sheet;

  /// The viewfinder while the script shows (`VF_SMALL`).
  static const double scriptViewfinder = 192;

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

  static String _clock(Duration d) {
    final s = d.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final timerStyle = AppText.label;
    final left = remaining;
    final lang = language;
    final script = this.script;
    // With the script on screen (Ready, the pre-checks, the countdown, recording) the frames drop
    // the subtitle and draw the viewfinder at 192 px so the whole script fits above the button.
    final withScript = script != null;
    final finderSize = withScript ? scriptViewfinder : VideoViewfinder.size;
    final finder = SizedBox.square(
      dimension: finderSize,
      child: FittedBox(
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoViewfinder(camera: camera, ring: ring, playButton: playButton, playLabel: l.verifyVideoPlay),
            if (countdown != null)
              Transform.scale(
                scale: VideoViewfinder.size / finderSize,
                child: CountdownBadge(left: countdown!),
              ),
          ],
        ),
      ),
    );
    final actionArea = ActionArea(children: _actions(l));
    final page = FrnduBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: top),
              FrnduTopBar(
                leading: showBack
                    ? TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back)
                    : null,
              ),
              // The content runs to the bottom of the screen behind the actions and ends 24 px
              // above them.
              Expanded(
                child: ClipRect(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: _actionsHeight + ActionArea.bottomGap + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        FText(l.verifyVideoTitle, style: AppText.h3, align: TextAlign.center),
                        if (withScript)
                          const SizedBox(height: 12)
                        else ...[
                          const SizedBox(height: 8),
                          FText(l.verifyVideoSubtitle, style: AppText.body, align: TextAlign.center),
                          const SizedBox(height: 16),
                        ],
                        Center(child: finder),
                        // Timer: 14/600 on the baseline 25 px under the viewfinder box.
                        SizedBox(
                          height: 20 + 11,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (recording)
                                const Positioned(
                                  left: 0,
                                  right: 30 * 2,
                                  top: 15,
                                  child: Center(
                                    child: SizedBox.square(
                                      dimension: 10,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                                      ),
                                    ),
                                  ),
                                ),
                              if (left != null)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 25 - timerStyle.baselineInLine,
                                  child: FText(_clock(left), style: timerStyle, align: TextAlign.center),
                                ),
                            ],
                          ),
                        ),
                        if (withScript) ...[
                          const SizedBox(height: 12),
                          if (banner != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 24, right: 24, bottom: 12),
                              child: _Banner(banner!),
                            )
                          else if (stepsSeconds != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 24, right: 24, bottom: 12),
                              child: ScriptSteps(seconds: stepsSeconds!),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: ScriptCard(sentences: script.sentences, current: script.current),
                          ),
                        ] else ...[
                          const SizedBox(height: 23),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 66),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: banner != null
                                    ? _Banner(banner!)
                                    : prompt != null
                                    ? _PromptBar(prompt!)
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ),
                          if (checks != null) ...[const SizedBox(height: 16), _Checks(failing: checks!.failing)],
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: actionArea),
        ],
      ),
    );
    final chip = lang == null
        ? null
        : Positioned(
            left: 0,
            right: 0,
            top: top + 57.5 - 47,
            child: Center(
              child: ScriptLanguageChip(language: lang, onTap: onChangeLanguage),
            ),
          );
    final screen = chip == null ? page : Stack(fit: StackFit.expand, children: [page, chip]);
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

  /// Height of the action area's children (`_actions`): buttons 56, progress 36, gaps 12.
  double get _actionsHeight => switch (actions) {
    VideoActionsReview() => 56 + ActionArea.gap + 56,
    VideoActionsProgress() => 20 + 8 + 8,
    VideoActionsStart() || VideoActionsCancel() || VideoActionsTryAgain() => 56,
  };

  List<Widget> _actions(AppLocalizations l) => switch (actions) {
    VideoActionsStart(:final enabled) => [FrnduButton(label: l.verifyVideoStart, onPressed: enabled ? onStart : null)],
    VideoActionsCancel() => [FrnduButton(label: l.verifyVideoCancel, kind: FrnduButtonKind.ghost, onPressed: onCancel)],
    VideoActionsReview() => [
      FrnduButton(label: l.verifyVideoSubmit, onPressed: onSubmit),
      FrnduButton(label: l.verifyVideoRetake, kind: FrnduButtonKind.ghost, onPressed: onRetake),
    ],
    VideoActionsProgress(:final fraction) => [
      UploadProgress(label: l.verifyVideoUploading((fraction.clamp(0, 1) * 100).round()), fraction: fraction),
    ],
    VideoActionsTryAgain() => [FrnduButton(label: l.verifyVideoTryAgain, onPressed: onTryAgain)],
  };
}

class _Banner extends StatelessWidget {
  const _Banner(this.banner);
  final VideoBanner banner;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (message, variant) = switch (banner) {
      VideoBanner.lowLight => (l.verifyVideoLowLight, BannerVariant.warning),
      VideoBanner.offCentre => (l.verifyVideoOffCentre, BannerVariant.warning),
      VideoBanner.faceLost => (l.verifyVideoFaceLost, BannerVariant.warning),
      VideoBanner.dailyLimit => (l.verifyVideoDailyLimit, BannerVariant.clock),
      VideoBanner.offline => (l.offlineBanner, BannerVariant.offline),
      VideoBanner.uploadPaused => (l.verifyVideoUploadPaused, BannerVariant.error),
      VideoBanner.error => (l.genericError, BannerVariant.error),
    };
    return PersistentBanner(message: message, variant: variant);
  }
}

class _PromptBar extends StatelessWidget {
  const _PromptBar(this.prompt);
  final VideoPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final style = AppText.h4;
    return Semantics(
      liveRegion: true,
      label: prompt.text,
      excludeSemantics: true,
      child: Glass(
        radius: 20,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: Padding(
            padding: EdgeInsets.only(top: 31 - style.baselineInLine, left: 16, right: 16, bottom: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FText(prompt.text, style: style, align: TextAlign.center),
                SizedBox(height: 46 - (31 - style.baselineInLine) - style.lineHeight),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < prompt.count; i++)
                      Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                        child: SizedBox.square(
                          dimension: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: i == prompt.step ? AppColors.blue : AppColors.border,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Checks extends StatelessWidget {
  const _Checks({required this.failing});
  final VideoCheck? failing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = [
      (VideoCheck.face, l.verifyVideoCheckFace),
      (VideoCheck.light, l.verifyVideoCheckLight),
      (VideoCheck.mic, l.verifyVideoCheckMic),
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [for (final (k, label) in items) _CheckChip(label: label, bad: k == failing)],
    );
  }
}

class _CheckChip extends StatelessWidget {
  const _CheckChip({required this.label, required this.bad});
  final String label;
  final bool bad;

  static final _style = AppText.caption.copyWith(color: AppColors.navy);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.only(left: 10, right: 14),
      decoration: BoxDecoration(
        color: bad ? AppColors.coralTint : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      // `precheck_chips()`: icon 6 px from the top, label on the baseline 21.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: LucideIcon(
              bad ? LucideGlyph.alertTriangle : LucideGlyph.checkCircle,
              color: bad ? AppColors.warning : AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 6),
          BaselineBox(
            baseline: 21,
            style: _style,
            child: FText(label, style: _style),
          ),
        ],
      ),
    );
  }
}
