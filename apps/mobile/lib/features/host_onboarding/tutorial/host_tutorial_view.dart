import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_terms_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_controller.dart';
import 'package:dilki_mobile/features/onboarding/gender/top_notice.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/checkbox.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// 11A Host Tutorial & Terms, drawn from one [TutorialState] (`s11a_body()` in
/// `_gen/screens_c.py`). No back: it is the first-time gate after 11 Approved.
class HostTutorialView extends StatelessWidget {
  const HostTutorialView({
    super.key,
    required this.state,
    required this.online,
    required this.scrollController,
    required this.onReachedEnd,
    required this.onPlayVideo,
    required this.onToggle,
    required this.onTerms,
    required this.onAccept,
    required this.onRetry,
  });

  final TutorialState state;
  final bool online;
  final ScrollController scrollController;
  final VoidCallback onReachedEnd;
  final VoidCallback? onPlayVideo;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTerms;
  final VoidCallback onAccept;
  final VoidCallback onRetry;

  /// Space after the checkbox row. The frames scroll the guidelines up to 300 (static) and
  /// 520 (video) px, past the natural end (`clip_group` draws on an open canvas); this room
  /// keeps those positions reachable. The guidelines count as read once only this room is left.
  static const trailingRoom = 240.0;

  /// The guidelines run to the bottom of the screen behind the action area (one 56 px button,
  /// 16 px above the home indicator); they end this much further down, 24 px above the button.
  static double actionRoom(BuildContext context) =>
      24 + 56 + ActionArea.bottomGap + MediaQuery.paddingOf(context).bottom;

  /// Bottom of the top bar (status bar 47 + bar 56 in the frames).
  static double contentTop(BuildContext context) => MediaQuery.paddingOf(context).top + DilkiTopBar.height;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final ready = s is TutorialReady ? s : null;
    final notice = !online
        ? TopNotice.offline
        : (ready?.saveFailed ?? false)
        ? TopNotice.error
        : null;
    final endRoom = trailingRoom + actionRoom(context);
    final Widget body = switch (s) {
      TutorialLoading() => const _LoadingContent(),
      TutorialFailed() => _FailedContent(l: l, onRetry: onRetry),
      final TutorialReady r => NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          _checkEnd(n.metrics, endRoom);
          return false;
        },
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            _checkEnd(n.metrics, endRoom);
            return false;
          },
          child: SingleChildScrollView(
            controller: scrollController,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 8, 24, endRoom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Content(state: r, onPlayVideo: onPlayVideo, onToggle: onToggle, onTerms: onTerms),
                ActionArea(
                  inline: true,
                  children: [
                    DilkiButton(
                      label: l.tutorialProceed,
                      onPressed: online && (ready?.canAccept ?? false) ? onAccept : null,
                      loading: ready?.saving ?? false,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    };
    final mq = MediaQuery.of(context);
    final top = contentTop(context);
    return DilkiBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: mq.padding.top),
              DilkiTopBar(title: l.tutorialTitle),
              Expanded(child: body),
            ],
          ),
          // The error / offline banner covers the top of the guidelines without moving them
          // (`s11a_body`: the clip starts 4 px under the banner, the content stays in place).
          if (notice != null)
            Positioned(
              left: 0,
              right: 0,
              top: top,
              child: CustomPaint(
                painter: _BackgroundStrip(top: top, screen: mq.size),
                child: Padding(padding: const EdgeInsets.fromLTRB(24, 4, 24, 4), child: TopNoticeBanner(notice)),
              ),
            ),
        ],
      ),
    );
  }

  void _checkEnd(ScrollMetrics m, double endRoom) {
    if (state case TutorialReady(showVideo: false, reachedEnd: false)) {
      if (m.extentAfter <= endRoom) onReachedEnd();
    }
  }
}

/// The screen's background, clipped to the strip behind the top banner, so the scrolled
/// content under it is hidden as in the frames.
class _BackgroundStrip extends CustomPainter {
  const _BackgroundStrip({required this.top, required this.screen});

  final double top;
  final Size screen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, -top);
    const CloudPainter().paint(canvas, screen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackgroundStrip old) => old.top != top || old.screen != screen;
}

class _Content extends StatelessWidget {
  const _Content({required this.state, required this.onPlayVideo, required this.onToggle, required this.onTerms});

  final TutorialReady state;
  final VoidCallback? onPlayVideo;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTerms;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tutorial = state.tutorial;
    final video = state.showVideo ? tutorial.video : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tutorial.termsUpdated) ...[
          const SizedBox(height: 8),
          PersistentBanner(message: l.tutorialTermsUpdated),
          const SizedBox(height: 16),
        ],
        Semantics(header: true, child: FText(l.tutorialHeading, style: AppText.h2)),
        if (video != null) ...[
          const SizedBox(height: 16),
          _VideoCard(onPlay: onPlayVideo, label: l.tutorialPlayVideo),
          const SizedBox(height: 8),
          _VideoProgress(watched: state.watched, unlockAt: video.unlockAt),
          const SizedBox(height: 4),
          Semantics(
            liveRegion: true,
            child: FText(
              state.unlocked
                  ? l.tutorialVideoDone((state.watched * 100).floor())
                  : l.tutorialVideoHint((video.unlockAt * 100).round()),
              style: AppText.caption,
            ),
          ),
        ],
        const SizedBox(height: 16),
        for (final (i, section) in tutorial.sections.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          _GuideCard(section: section),
        ],
        const SizedBox(height: 24),
        _AcceptRow(state: state, onToggle: onToggle, onTerms: onTerms),
      ],
    );
  }
}

/// The 16:9 video card: Navy, radius 16, a White 95% play disc of 56 in the middle.
class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.onPlay, required this.label});

  final VoidCallback? onPlay;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onPlay,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPlay,
      child: Container(
        height: 192,
        decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(16)),
        alignment: Alignment.center,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.95), shape: BoxShape.circle),
          // The frame draws the play glyph at (185, 84) of the card: 2 px right of center.
          child: const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Center(child: LucideIcon(LucideGlyph.play, color: AppColors.navy)),
          ),
        ),
      ),
    ),
  );
}

/// 4 px bar (radius 2) in Border; the watched part Blue, Success once unlocked.
class _VideoProgress extends StatelessWidget {
  const _VideoProgress({required this.watched, required this.unlockAt});

  final double watched;
  final double unlockAt;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, c) => Container(
        height: 4,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
        child: Container(
          width: (c.maxWidth * watched.clamp(0.0, 1.0)).roundToDouble(),
          decoration: BoxDecoration(
            color: watched >= unlockAt ? AppColors.success : AppColors.blue,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    ),
  );
}

/// A guideline card: frosted, radius 20, icon 24 Blue at (16, 17), H4 title on baseline 35 at
/// x 52, chevron Tertiary at x 302, the Body 50 px from the top, 16 px padding at the bottom.
class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.section});

  final TutorialSection section;

  static LucideGlyph _glyph(TutorialTopic t) => switch (t) {
    TutorialTopic.hostGuidelines => LucideGlyph.bookOpen,
    TutorialTopic.payout => LucideGlyph.coins,
    TutorialTopic.conduct => LucideGlyph.heart,
    TutorialTopic.callHandling => LucideGlyph.phoneCall,
  };

  @override
  Widget build(BuildContext context) => Glass(
    radius: 20,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 50,
            child: Stack(
              children: [
                Positioned(left: 0, top: 17, child: LucideIcon(_glyph(section.topic), color: AppColors.blue)),
                Positioned(
                  left: 36,
                  right: 40,
                  top: 0,
                  child: Semantics(
                    header: true,
                    child: BaselineBox(
                      baseline: 35,
                      style: AppText.h4,
                      child: FText(section.title, style: AppText.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
                // Decorative: the cards are shown open (everything must be read before accepting).
                const Positioned(
                  right: 0,
                  top: 17,
                  child: ExcludeSemantics(child: LucideIcon(LucideGlyph.chevronDown, color: AppColors.tertiary)),
                ),
              ],
            ),
          ),
          FText(section.body, style: AppText.body),
        ],
      ),
    ),
  );
}

/// Checkbox 24 in its 48 touch area at the content's left edge, the label from x 60 (Body,
/// Tertiary while locked) with the Blue 600 terms link; the locked caption 2 px under it.
class _AcceptRow extends StatefulWidget {
  const _AcceptRow({required this.state, required this.onToggle, required this.onTerms});

  final TutorialReady state;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTerms;

  @override
  State<_AcceptRow> createState() => _AcceptRowState();
}

class _AcceptRowState extends State<_AcceptRow> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()..onTap = () => widget.onTerms();

  static const _token = '\u2063TERMS\u2063';

  @override
  void dispose() {
    _terms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = widget.state;
    final locked = !s.unlocked;
    final onChanged = locked || s.saving ? null : widget.onToggle;
    final template = l.tutorialAccept(_token);
    final at = template.indexOf(_token);
    final link = AppText.body.textStyle(color: AppColors.blue, weight: FontWeight.w600);
    final label = FText.rich(
      TextSpan(
        children: [
          if (at > 0) TextSpan(text: template.substring(0, at)),
          TextSpan(text: l.tutorialTermsLink, style: link, recognizer: _terms),
          if (at >= 0 && at + _token.length < template.length) TextSpan(text: template.substring(at + _token.length)),
        ],
      ),
      style: AppText.body,
      color: locked ? AppColors.tertiary : AppColors.navy,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DilkiCheckbox(
          checked: s.checked,
          onChanged: onChanged,
          locked: locked,
          highlight: s.highlight,
          semanticLabel:
              '${template.replaceAll(_token, l.tutorialTermsLink)}'
              '${locked ? '. ${l.tutorialLockedHint}' : ''}',
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChanged == null ? null : () => onChanged(!s.checked),
                  child: label,
                ),
                if (locked) ...[const SizedBox(height: 2), FText(l.tutorialLockedHint, style: AppText.caption)],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingContent extends StatelessWidget {
  const _LoadingContent();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 220, height: 28, radius: 8),
          SizedBox(height: 24),
          Skeleton(height: 132, radius: 20),
          SizedBox(height: 12),
          Skeleton(height: 132, radius: 20),
          SizedBox(height: 12),
          Skeleton(height: 132, radius: 20),
        ],
      ),
    ),
  );
}

class _FailedContent extends StatelessWidget {
  const _FailedContent({required this.l, required this.onRetry});

  final AppLocalizations l;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FText(l.tutorialHeading, style: AppText.h2),
        const SizedBox(height: 16),
        InlineMessage(message: l.genericError),
        const SizedBox(height: 16),
        SizedBox(
          width: 160,
          child: DilkiButton(label: l.tutorialTryAgain, kind: DilkiButtonKind.secondary, onPressed: onRetry),
        ),
      ],
    ),
  );
}
