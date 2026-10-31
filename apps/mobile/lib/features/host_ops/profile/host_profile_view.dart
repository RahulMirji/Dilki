import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/dialogs/frndu_dialog.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/caret.dart';
import 'package:frndu_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Cover photo states (`cover()` in `_gen/screens_d.py`).
enum HostCoverLook { empty, photo, uploading, review, rejected }

/// Intro audio states (`audio_card()`).
enum HostAudioLook { empty, recording, recorded, uploading, review }

/// The bottom Save button: hidden, filled, or filled with the spinner.
enum HostSaveLook { hidden, primary, loading }

/// The banner above the content, when there is one.
enum HostBannerLook { none, offline, error }

/// The rate range the server allows for one call type, in diamonds per minute.
typedef HostRateRange = ({int min, int max});

/// 26 Host Profile & Rates (`s26_body()` in the design generator), drawn from one state. The
/// content scrolls from the tab title (y 103) to the screen's bottom edge, behind the host bar
/// and the Save button above it. The screen puts it in the app shell, which draws the host bar.
class HostProfileView extends StatelessWidget {
  const HostProfileView({
    super.key,
    required this.cover,
    required this.coverImage,
    required this.coverProgress,
    required this.audio,
    required this.audioPlayed,
    required this.audioTime,
    required this.recordingTime,
    required this.greeting,
    required this.greetingController,
    required this.greetingFocusNode,
    required this.greetingFocused,
    required this.atLimit,
    required this.languages,
    required this.voiceRate,
    required this.voiceRange,
    required this.videoRate,
    required this.videoRange,
    required this.rateLockedMinutes,
    required this.save,
    required this.banner,
    required this.toast,
    required this.unsavedDialog,
    this.scrollController,
    required this.onCover,
    required this.onRecord,
    required this.onDeleteAudio,
    required this.onGreetingChanged,
    required this.onRate,
    required this.onEditLanguages,
    required this.onAccount,
    required this.onSwitchUser,
    required this.onSave,
    this.onDialogSave,
    this.onDialogDiscard,
  });

  final HostCoverLook cover;
  final ImageProvider? coverImage;

  /// Upload progress of the cover or the intro audio, 0 to 100.
  final int coverProgress;
  final HostAudioLook audio;

  /// How much of the recorded intro has played, 0 to 1 (the waveform's Blue part).
  final double audioPlayed;

  /// "00:04 / 00:12".
  final String audioTime;

  /// "00:07" while recording.
  final String recordingTime;
  final String greeting;
  final TextEditingController greetingController;
  final FocusNode greetingFocusNode;
  final bool greetingFocused;
  final bool atLimit;
  final List<String> languages;
  final int voiceRate;
  final HostRateRange voiceRange;
  final int videoRate;
  final HostRateRange videoRange;

  /// Minutes until the rates can change again; null when they can change now.
  final int? rateLockedMinutes;
  final HostSaveLook save;
  final HostBannerLook banner;
  final bool toast;

  /// Draws the unsaved-changes dialog over the screen (the screen shows the real one as a route).
  final bool unsavedDialog;
  final ScrollController? scrollController;
  final VoidCallback onCover;
  final VoidCallback onRecord;
  final VoidCallback onDeleteAudio;
  final ValueChanged<String> onGreetingChanged;
  final void Function({required bool video, required int perMinute}) onRate;
  final VoidCallback onEditLanguages;
  final VoidCallback onAccount;
  final VoidCallback onSwitchUser;
  final VoidCallback onSave;
  final VoidCallback? onDialogSave;
  final VoidCallback? onDialogDiscard;

  static const contentTop = 103.0;

  /// The offline and save-error banners are two lines (62 px) in the frames.
  static const _bannerHeight = 62.0;

  static const greetingMax = 120;

  /// The frames' `BAR_TOP` (746 of 844) above the screen's bottom edge: 4 px above the floating
  /// host bar. The Save button and the toast end 16 px above it.
  static double _barTop(BuildContext context) =>
      FrnduBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 4;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final saveShown = save != HostSaveLook.hidden;
    // The content runs on behind the bar and Save to the bottom edge; its end scrolls clear of
    // them, to 24 px above the bar (or above Save).
    final endRoom = _barTop(context) + 24 + (saveShown ? 16 + 56 : 0);
    final banner = switch (this.banner) {
      HostBannerLook.none => null,
      HostBannerLook.offline => PersistentBanner(message: l.storeOffline, variant: BannerVariant.offline),
      HostBannerLook.error => PersistentBanner(message: l.hostProfileSaveError, variant: BannerVariant.error),
    };
    return FrnduBackground(
      child: Stack(
        children: [
          // The content keeps its place (from y 119); a banner at y 107 covers its top, and the
          // content is clipped 4 px under the banner (`s26_body(top_banner=...)`).
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: 0,
            child: _ClipBelow(
              top: banner == null ? 0 : _bannerHeight + 8,
              child: SingleChildScrollView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                // The frames scroll the content 540 px (View-Scrolled), so the end has room to scroll
                // 140 px past the last card above the bar.
                padding: EdgeInsets.fromLTRB(24, 16, 24, 140 + endRoom),
                child: _content(l),
              ),
            ),
          ),
          if (banner != null) Positioned(left: 24, right: 24, top: contentTop + 4, child: banner),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: FrnduTopBar(largeTitle: l.hostProfileTitle),
          ),
          if (saveShown)
            Positioned(
              left: 24,
              right: 24,
              bottom: _barTop(context) + 16,
              child: FrnduButton(label: l.hostProfileSave, loading: save == HostSaveLook.loading, onPressed: onSave),
            ),
        ],
      ),
    );
  }

  /// The toast and the unsaved-changes dialog, which the frames draw over the host bar: the screen
  /// passes this to the shell's overlay.
  Widget? overlay(BuildContext context) {
    if (!toast && !unsavedDialog) return null;
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (toast)
          Positioned(
            left: 24,
            right: 24,
            // `toast(BAR_TOP - 16 - 48)`: its bottom 16 px above the frame's bar top.
            bottom: _barTop(context) + 16,
            child: Semantics(liveRegion: true, child: FrnduToast(message: l.hostProfileSaved)),
          ),
        if (unsavedDialog) ...[
          Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
          Center(
            child: FrnduDialog(
              title: l.hostProfileUnsavedTitle,
              body: l.hostProfileUnsavedBody,
              actions: [
                FrnduButton(label: l.hostProfileSave, onPressed: onDialogSave ?? onSave),
                FrnduButton(label: l.hostProfileDiscard, kind: FrnduButtonKind.ghost, onPressed: onDialogDiscard),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _content(AppLocalizations l) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Cover(look: cover, image: coverImage, progress: coverProgress, onTap: onCover),
      const SizedBox(height: 24),
      _AudioCard(
        look: audio,
        played: audioPlayed,
        time: audioTime,
        recordingTime: recordingTime,
        progress: coverProgress,
        onRecord: onRecord,
        onDelete: onDeleteAudio,
      ),
      const SizedBox(height: 24),
      _Label(l.hostProfileGreeting),
      const SizedBox(height: 8),
      _GreetingBox(
        controller: greetingController,
        focusNode: greetingFocusNode,
        focused: greetingFocused,
        hint: l.hostProfileGreetingHint,
        onChanged: onGreetingChanged,
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 19,
        child: Stack(
          children: [
            if (atLimit) _LimitLine(text: l.hostProfileLimit),
            Positioned(
              right: 0,
              top: 0,
              child: BaselineBox(
                baseline: 14,
                style: AppText.notice,
                child: FText(
                  '${greeting.characters.length}/$greetingMax',
                  style: AppText.notice,
                  color: atLimit ? AppColors.error : null,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      SizedBox(
        height: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Label(l.hostProfileLanguages)),
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEditLanguages,
                child: BaselineBox(
                  baseline: 15,
                  style: AppText.label,
                  child: FText(l.hostProfileEdit, style: AppText.label, color: AppColors.blue),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final lang in languages) _ReadonlyChip(lang)]),
      const SizedBox(height: 24),
      _RatesCard(
        voiceRate: voiceRate,
        voiceRange: voiceRange,
        videoRate: videoRate,
        videoRange: videoRange,
        lockedMinutes: rateLockedMinutes,
        onRate: onRate,
      ),
      const SizedBox(height: 24),
      SizedBox(
        height: 112,
        child: Glass(
          radius: 20,
          child: Column(
            children: [
              _MenuRow(label: l.hostProfileAccountSettings, glyph: LucideGlyph.settings, onTap: onAccount),
              _MenuRow(
                label: l.hostProfileSwitchUser,
                glyph: LucideGlyph.arrowLeftRight,
                onTap: onSwitchUser,
                last: true,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Clips [child] to the area below [top] (the content under a banner).
class _ClipBelow extends StatelessWidget {
  const _ClipBelow({required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(clipper: _BelowClipper(top), child: child);
}

class _BelowClipper extends CustomClipper<Rect> {
  const _BelowClipper(this.top);

  final double top;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, top, size.width, size.height);

  @override
  bool shouldReclip(_BelowClipper old) => old.top != top;
}

/// The red "That's the limit" line under the greeting (13/500 Error on the baseline 14).
class _LimitLine extends StatelessWidget {
  const _LimitLine({required this.text});

  final String text;

  static const _style = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.error);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: BaselineBox(
      baseline: 14,
      style: _style,
      child: FText(text, style: _style),
    ),
  );
}

/// A 14/600 Navy section label on the baseline 15 of a 20 px line.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    child: Semantics(
      header: true,
      child: BaselineBox(
        baseline: 15,
        style: AppText.label,
        child: FText(text, style: AppText.label),
      ),
    ),
  );
}

/// `cover()`: 342 x 192 at radius 16. Empty: Blue Tint with the camera and "Add cover photo".
/// Otherwise the photo, with the uploading bar, the Under review pill or the rejected notice, and
/// the White "Change" chip.
class _Cover extends StatelessWidget {
  const _Cover({required this.look, required this.image, required this.progress, required this.onTap});

  final HostCoverLook look;
  final ImageProvider? image;
  final int progress;
  final VoidCallback onTap;

  static const _add = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20, color: AppColors.blue);
  static const _white14 = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20, color: AppColors.white);
  static const _white13 = FStyle(size: 13, weight: FontWeight.w400, lineHeight: 19, color: AppColors.white);
  static const _chip = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final image = this.image;
    Widget centred(String text, FStyle style, double baseline) => Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: BaselineBox(
        baseline: baseline,
        style: style,
        child: FText(text, style: style, align: TextAlign.center),
      ),
    );
    final Widget body;
    if (look == HostCoverLook.empty || image == null) {
      body = ColoredBox(
        color: AppColors.blueTint,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 70,
              child: Center(child: LucideIcon(LucideGlyph.camera, color: AppColors.blue)),
            ),
            centred(l.hostProfileAddCover, _add, 120),
          ],
        ),
      );
    } else {
      body = Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.coralTint),
          Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
          if (look == HostCoverLook.uploading) ...[
            ColoredBox(color: AppColors.navy.withValues(alpha: 0.4)),
            Positioned(
              left: 40,
              right: 40,
              top: 92,
              height: 8,
              child: _ProgressBar(
                fraction: progress / 100,
                track: AppColors.white.withValues(alpha: 0.4),
                fill: AppColors.white,
              ),
            ),
            centred(l.hostProfileUploading(progress), _white14, 124),
          ],
          if (look == HostCoverLook.rejected) ...[
            ColoredBox(color: AppColors.navy.withValues(alpha: 0.55)),
            const Positioned(
              left: 0,
              right: 0,
              top: 60,
              child: Center(child: LucideIcon(LucideGlyph.alertCircle, color: AppColors.white)),
            ),
            centred(l.hostProfileCoverRejected, _white14, 112),
            centred(l.hostProfileCoverRejectedHint, _white13, 132),
          ],
          if (look == HostCoverLook.review) Positioned(left: 12, top: 12, child: _ReviewPill(l.hostProfileUnderReview)),
          if (look != HostCoverLook.uploading)
            Positioned(
              right: 12,
              top: 148,
              child: Container(
                height: 32,
                padding: const EdgeInsets.only(left: 12, right: 10),
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LucideIcon(LucideGlyph.camera, size: 16, color: AppColors.navy),
                    ),
                    const SizedBox(width: 6),
                    BaselineBox(
                      baseline: 21,
                      style: _chip,
                      child: FText(l.hostProfileChange, style: _chip),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return Semantics(
      button: true,
      label: look == HostCoverLook.empty ? l.hostProfileAddCover : l.hostProfileChange,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: look == HostCoverLook.uploading ? null : onTap,
        child: SizedBox(
          height: 192,
          child: ClipRRect(borderRadius: BorderRadius.circular(16), child: body),
        ),
      ),
    );
  }
}

/// `status_pill()` of 26: White, a 1.5 px Warning outline, the clock and the label (28 high).
class _ReviewPill extends StatelessWidget {
  const _ReviewPill(this.label);

  final String label;

  static const _style = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    padding: const EdgeInsets.only(left: 10, right: 12),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.warning, width: 1.5, strokeAlign: BorderSide.strokeAlignCenter),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: LucideIcon(LucideGlyph.clock, size: 16, color: AppColors.warning),
        ),
        const SizedBox(width: 6),
        BaselineBox(
          baseline: 18,
          style: _style,
          child: FText(label, style: _style),
        ),
      ],
    ),
  );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction, required this.track, required this.fill});

  final double fraction;
  final Color track;
  final Color fill;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final f = fraction.clamp(0.0, 1.0);
      return Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(c.maxHeight / 2)),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: c.maxWidth * f,
            child: DecoratedBox(
              decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(c.maxHeight / 2)),
            ),
          ),
        ],
      );
    },
  );
}

/// `audio_card()`: a 120 px frosted card with "Intro audio", the record or play disc and its line.
class _AudioCard extends StatelessWidget {
  const _AudioCard({
    required this.look,
    required this.played,
    required this.time,
    required this.recordingTime,
    required this.progress,
    required this.onRecord,
    required this.onDelete,
  });

  final HostAudioLook look;
  final double played;
  final String time;
  final String recordingTime;
  final int progress;
  final VoidCallback onRecord;
  final VoidCallback onDelete;

  static const _hello = FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22);
  static const _meta = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 16, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasRecording =
        look == HostAudioLook.recorded || look == HostAudioLook.review || look == HostAudioLook.uploading;
    Widget line(String text, FStyle style, double baseline, {Color? color}) => BaselineBox(
      baseline: baseline,
      style: style,
      child: FText(text, style: style, color: color, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return SizedBox(
      height: 120,
      child: Glass(
        radius: 20,
        child: Stack(
          children: [
            Positioned(left: 16, right: 140, top: 0, child: line(l.hostProfileIntroAudio, AppText.label, 31)),
            if (look == HostAudioLook.review)
              Positioned(right: 16, top: 12, child: _ReviewPill(l.hostProfileUnderReview)),
            Positioned(
              left: 16,
              top: 48,
              child: Semantics(
                button: true,
                label: hasRecording ? l.hostProfileIntroAudio : l.hostProfileRecordHello,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: hasRecording ? null : onRecord,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: hasRecording ? AppColors.blueTint : AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: switch (look) {
                        HostAudioLook.recording => Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(4)),
                        ),
                        HostAudioLook.empty => const LucideIcon(LucideGlyph.mic, color: AppColors.white),
                        // The frame draws the play triangle 2 px right of the disc centre.
                        _ => const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: LucideIcon(LucideGlyph.play, color: AppColors.blue),
                        ),
                      },
                    ),
                  ),
                ),
              ),
            ),
            ...switch (look) {
              HostAudioLook.empty => [
                Positioned(left: 88, right: 16, top: 48, child: line(l.hostProfileRecordHello, _hello, 24)),
                Positioned(left: 88, right: 16, top: 48, child: line(l.hostProfileRecordTap, _meta, 44)),
              ],
              HostAudioLook.recording => [
                const Positioned(
                  left: 88,
                  top: 48 + 22 - 12,
                  child: _IntroWave(live: true, color: AppColors.coral),
                ),
                Positioned(
                  left: 88,
                  right: 16,
                  top: 48,
                  child: line(l.hostProfileRecording(recordingTime), _meta, 50, color: AppColors.coral),
                ),
              ],
              HostAudioLook.uploading => [
                Positioned(
                  left: 88,
                  right: 16,
                  top: 48 + 20,
                  height: 6,
                  child: _ProgressBar(fraction: progress / 100, track: AppColors.border, fill: AppColors.blue),
                ),
                Positioned(left: 88, right: 16, top: 48, child: line(l.hostProfileUploading(progress), _meta, 46)),
              ],
              HostAudioLook.recorded || HostAudioLook.review => [
                Positioned(
                  left: 88,
                  top: 48 + 22 - 12,
                  child: _IntroWave(played: played, color: AppColors.blue),
                ),
                Positioned(left: 88, right: 100, top: 48, child: line(time, _meta, 50)),
                // Re-record and Delete keep their distance from the card's right edge (icons at
                // x 266 and 302 of the 342 px card).
                Positioned(
                  right: 342 - 266 - 20 - 12,
                  top: 48 + 38 - 12,
                  child: _IconTap(glyph: LucideGlyph.rotateCcw, label: l.hostProfileRecordHello, onTap: onRecord),
                ),
                Positioned(
                  right: 342 - 302 - 20 - 12,
                  top: 48 + 38 - 12,
                  child: _IconTap(glyph: LucideGlyph.trash, label: l.hostProfileDiscard, onTap: onDelete),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }
}

/// A 20 px Slate icon with a 44 px tap area centred on it.
class _IconTap extends StatelessWidget {
  const _IconTap({required this.glyph, required this.label, required this.onTap});

  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 44,
        child: Center(child: LucideIcon(glyph, size: 20, color: AppColors.slate)),
      ),
    ),
  );
}

/// `waveform()` of 26: bars 3 px wide every 6 px over 170 px; the [played] share in [color], the
/// rest in Disabled Button grey. While recording ([live]) the bars past 60% are 4 px and grey.
class _IntroWave extends StatelessWidget {
  const _IntroWave({this.played = 0, this.live = false, required this.color});

  final double played;
  final bool live;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(170, 24),
      painter: _IntroWavePainter(played: played, live: live, color: color),
    ),
  );
}

class _IntroWavePainter extends CustomPainter {
  const _IntroWavePainter({required this.played, required this.live, required this.color});

  final double played;
  final bool live;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 170 ~/ 6;
    final cy = size.height / 2;
    for (var i = 0; i < n; i++) {
      var h = 6 + 18 * (math.sin(i * 0.9) * math.cos(i * 0.37)).abs();
      var c = (i / n) <= played || live ? color : AppColors.disabledButton;
      if (live && i > n * 0.6) {
        c = AppColors.disabledButton;
        h = 4;
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * 6.0, cy - h / 2, 3, h), const Radius.circular(1.5)),
        Paint()..color = c,
      );
    }
  }

  @override
  bool shouldRepaint(_IntroWavePainter old) => old.played != played || old.live != live || old.color != color;
}

/// The multiline greeting input (`input_box(..., multiline=True)`): frosted, radius 20, at least 96
/// high, text 16/500 on 24 px lines from 14 px in; a 2 px Blue rim while focused.
class _GreetingBox extends StatelessWidget {
  const _GreetingBox({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final String hint;
  final ValueChanged<String> onChanged;

  static const _text = FStyle(size: 16, weight: FontWeight.w500, lineHeight: 24);
  static const _hint = FStyle(size: 16, weight: FontWeight.w400, lineHeight: 24, color: AppColors.placeholder);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final empty = controller.text.isEmpty;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 96),
        child: CustomPaint(
          painter: GlassPainter(radius: 20, shadow: empty && !focused),
          foregroundPainter: focused ? const _FocusRimPainter() : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Stack(
              children: [
                if (empty) ExcludeSemantics(child: FText(hint, style: _hint)),
                // `input_box(multiline=True, state='focused')`: a 2 x 22 Blue caret at the text start,
                // 2 px below the first line's top (the field's own cursor is hidden).
                if (focused) const Positioned(left: 0, top: 2, child: IgnorePointer(child: BlinkingCaret())),
                Semantics(
                  textField: true,
                  label: hint,
                  child: EditableText(
                    controller: controller,
                    focusNode: focusNode,
                    style: _text.textStyle(color: AppColors.navy),
                    // Line boxes of 24 px with the text where FText puts it (frame baseline 23.5).
                    strutStyle: _text.strut,
                    cursorColor: AppColors.blue,
                    backgroundCursorColor: AppColors.border,
                    showCursor: false,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _FocusRimPainter extends CustomPainter {
  const _FocusRimPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    svgRRect(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2), 20),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.blue,
  );

  @override
  bool shouldRepaint(_FocusRimPainter old) => false;
}

/// `chip(state='readonly')`: Blue Tint, 40 high, the label 14/600 Navy, 16 px each side.
class _ReadonlyChip extends StatelessWidget {
  const _ReadonlyChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
    child: BaselineBox(
      baseline: 25,
      style: AppText.label,
      child: FText(label, style: AppText.label),
    ),
  );
}

/// The rates card: Voice and Video, each with the rate pill, the slider and its min / max, then the
/// notice (or the lock line).
class _RatesCard extends StatelessWidget {
  const _RatesCard({
    required this.voiceRate,
    required this.voiceRange,
    required this.videoRate,
    required this.videoRange,
    required this.lockedMinutes,
    required this.onRate,
  });

  final int voiceRate;
  final HostRateRange voiceRange;
  final int videoRate;
  final HostRateRange videoRange;
  final int? lockedMinutes;
  final void Function({required bool video, required int perMinute}) onRate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locked = lockedMinutes;
    return SizedBox(
      height: 258,
      child: Glass(
        radius: 20,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RateRow(
                label: l.hostProfileVoice,
                rate: voiceRate,
                range: voiceRange,
                locked: locked != null,
                onChanged: (v) => onRate(video: false, perMinute: v),
              ),
              const SizedBox(height: 20),
              _RateRow(
                label: l.hostProfileVideo,
                rate: videoRate,
                range: videoRange,
                locked: locked != null,
                onChanged: (v) => onRate(video: true, perMinute: v),
              ),
              const SizedBox(height: 12),
              if (locked != null)
                InlineMessage(message: l.hostProfileRateLocked(locked), color: AppColors.slate, glyph: LucideGlyph.lock)
              else
                FText(l.hostProfileRateNotice, style: AppText.notice),
            ],
          ),
        ),
      ),
    );
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({
    required this.label,
    required this.rate,
    required this.range,
    required this.locked,
    required this.onChanged,
  });

  final String label;
  final int rate;
  final HostRateRange range;
  final bool locked;
  final ValueChanged<int> onChanged;

  static const _minMax = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 16, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final span = range.max - range.min;
    final pct = span <= 0 ? 0.0 : (rate - range.min) / span;
    return SizedBox(
      height: 78,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: BaselineBox(
              baseline: 15,
              style: AppText.label,
              child: FText(label, style: AppText.label),
            ),
          ),
          Positioned(
            right: 0,
            top: -4,
            child: Container(
              height: 28,
              padding: const EdgeInsets.only(left: 10, right: 14),
              decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: LucideIcon(LucideGlyph.gem, size: 16, color: AppColors.blue),
                  ),
                  const SizedBox(width: 6),
                  BaselineBox(
                    baseline: 19,
                    style: AppText.label,
                    child: FText(l.hostProfilePerMinute('$rate'), style: AppText.label),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 44 - 12,
            height: 24,
            child: _Slider(fraction: pct, locked: locked, range: range, onChanged: onChanged, label: label),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: BaselineBox(
              baseline: 74,
              style: _minMax,
              child: FText('${range.min}', style: _minMax),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: BaselineBox(
              baseline: 74,
              style: _minMax,
              child: FText('${range.max}', style: _minMax),
            ),
          ),
        ],
      ),
    );
  }
}

/// `slider()`: a 4 px Border track, the Blue fill (grey when locked) to the thumb, and the 22 px
/// White thumb with a 2 px rim and `sh-sm`. Drags in whole diamonds within the range.
class _Slider extends StatelessWidget {
  const _Slider({
    required this.fraction,
    required this.locked,
    required this.range,
    required this.onChanged,
    required this.label,
  });

  final double fraction;
  final bool locked;
  final HostRateRange range;
  final ValueChanged<int> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      void at(double dx) {
        final f = (dx / c.maxWidth).clamp(0.0, 1.0);
        onChanged((range.min + f * (range.max - range.min)).round());
      }

      final value = (range.min + fraction * (range.max - range.min)).round();
      return Semantics(
        slider: true,
        enabled: !locked,
        label: label,
        value: '$value',
        increasedValue: '${math.min(range.max, value + 1)}',
        decreasedValue: '${math.max(range.min, value - 1)}',
        onIncrease: locked ? null : () => onChanged(math.min(range.max, value + 1)),
        onDecrease: locked ? null : () => onChanged(math.max(range.min, value - 1)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: locked ? null : (d) => at(d.localPosition.dx),
          onTapDown: locked ? null : (d) => at(d.localPosition.dx),
          child: CustomPaint(
            size: Size(c.maxWidth, 24),
            painter: _SliderPainter(fraction: fraction.clamp(0.0, 1.0), locked: locked),
          ),
        ),
      );
    },
  );
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter({required this.fraction, required this.locked});

  final double fraction;
  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final fx = (size.width * fraction).roundToDouble();
    final fill = locked ? AppColors.disabledButton : AppColors.blue;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - 2, size.width, 4), const Radius.circular(2)),
        Paint()..color = AppColors.border,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - 2, fx, 4), const Radius.circular(2)),
        Paint()..color = fill,
      );
    final thumb = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(fx, cy), radius: 11),
      const Radius.circular(11),
    );
    paintSvgShadow(canvas, thumb, AppShadows.small);
    canvas
      ..drawRRect(thumb, Paint()..color = AppColors.white)
      ..drawRRect(
        thumb,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = fill,
      );
  }

  @override
  bool shouldRepaint(_SliderPainter old) => old.fraction != fraction || old.locked != locked;
}

/// `menu_row()`: 56 high, the 24 px icon at 16, the 15/500 label at 52, the chevron, a 1 px divider.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.label, required this.glyph, required this.onTap, this.last = false});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Stack(
          children: [
            Positioned(left: 16, top: 16, child: LucideIcon(glyph, color: AppColors.navy)),
            Positioned(
              left: 52,
              right: 44,
              top: 0,
              child: BaselineBox(
                baseline: 33,
                style: AppText.bodyMedium,
                child: FText(label, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const Positioned(
              right: 16,
              top: 18,
              child: LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
            ),
            if (!last)
              const Positioned(
                left: 52,
                right: 16,
                bottom: 0,
                height: 1,
                child: ColoredBox(color: AppColors.cardBorder),
              ),
          ],
        ),
      ),
    ),
  );
}
