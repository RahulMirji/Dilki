import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/ended/call_ended_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 23 Call Ended, drawn from one loaded summary (see `CallEndedScreen` for the wiring).
/// Users rate the call (calls of 30 s or more) and can add the host as a friend or favourite;
/// hosts see their earnings. Content scrolls between the top bar and the actions.
class CallEndedView extends StatelessWidget {
  const CallEndedView({
    super.key,
    required this.summary,
    this.rating = 0,
    this.selectedTags = const {},
    required this.commentController,
    this.commentFocus,
    this.addFriend = false,
    this.addFavorite = false,
    this.submitting = false,
    this.banner,
    this.photo,
    required this.onClose,
    required this.onSubmit,
    required this.onSkip,
    required this.onRatingChanged,
    required this.onTagToggled,
    required this.onFriendToggled,
    required this.onFavoriteToggled,
    required this.onReport,
  });

  final CallSummary summary;
  final int rating;
  final Set<CallTag> selectedTags;
  final TextEditingController commentController;
  final FocusNode? commentFocus;
  final bool addFriend;
  final bool addFavorite;
  final bool submitting;
  final EndedBannerKind? banner;
  final ImageProvider? photo;

  /// Close, Done and Skip all leave the screen.
  final VoidCallback onClose;
  final VoidCallback onSubmit;
  final VoidCallback onSkip;
  final ValueChanged<int> onRatingChanged;
  final ValueChanged<CallTag> onTagToggled;
  final VoidCallback onFriendToggled;
  final VoidCallback onFavoriteToggled;
  final VoidCallback onReport;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final host = summary.role == CallRole.host;
    final rateable = !host && summary.rateable;
    final actions = host || !rateable
        ? [DilkiButton(label: l.endedDone, onPressed: onClose)]
        : [
            DilkiButton(label: l.endedSubmit, loading: submitting, onPressed: onSubmit),
            DilkiButton(label: l.endedSkip, kind: DilkiButtonKind.ghost, onPressed: submitting ? null : onSkip),
          ];
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            // Clips the content under the top bar only.
            child: ClipRect(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  24 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    host ? _HostSummary(summary: summary, photo: photo) : _userContent(context, rateable),
                    ActionArea(inline: true, children: actions),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: DilkiTopBar(
              trailing: TopBarButton(glyph: LucideGlyph.x, semanticLabel: l.endedClose, onTap: onClose),
            ),
          ),
        ],
      ),
    );
  }

  Widget _userContent(BuildContext context, bool rateable) {
    final l = AppLocalizations.of(context);
    final format = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final banner = this.banner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banner != null) ...[
          Semantics(
            liveRegion: true,
            child: PersistentBanner(
              message: banner == EndedBannerKind.offline ? l.endedOfflineBanner : l.endedErrorBanner,
              variant: banner == EndedBannerKind.offline ? BannerVariant.offline : BannerVariant.error,
            ),
          ),
          const SizedBox(height: 12),
        ],
        _Heading(title: l.endedCallEnded),
        const SizedBox(height: 16),
        _Peer(name: summary.counterpart.name, photo: photo),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Metric(label: l.endedDuration, value: formatCallDuration(summary.durationSeconds)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Metric(label: l.endedSpent, value: format.format(summary.diamondsSpent!), gem: true),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (rateable) ...[
          SizedBox(
            height: 26,
            child: BaselineBox(
              baseline: 19,
              style: AppText.h4,
              child: Semantics(
                header: true,
                child: FText(l.endedHowWasCall, style: AppText.h4, align: TextAlign.center),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: _Stars(rating: rating, onChanged: onRatingChanged, label: l.endedStarLabel),
          ),
          const SizedBox(height: 16),
          if (rating > 0 && rating <= 2) ...[_ReportRow(onReport: onReport), const SizedBox(height: 16)],
          // DilkiChipWrap pads its chips by 4 px above and below (touch targets).
          Transform.translate(
            offset: const Offset(0, -4),
            child: DilkiChipWrap(
              children: [
                for (final tag in CallTag.values)
                  DilkiChip(
                    label: switch (tag) {
                      CallTag.friendly => l.endedTagFriendly,
                      CallTag.greatVoice => l.endedTagGreatVoice,
                      CallTag.polite => l.endedTagPolite,
                    },
                    state: selectedTags.contains(tag) ? DilkiChipState.selected : DilkiChipState.unselected,
                    onTap: () => onTagToggled(tag),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _CommentField(controller: commentController, focusNode: commentFocus, hint: l.endedCommentPlaceholder),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _Toggle(
                label: addFriend ? l.endedAddedFriend : l.endedAddFriend,
                glyph: addFriend ? LucideGlyph.check : LucideGlyph.userPlus,
                on: addFriend,
                onTap: onFriendToggled,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Toggle(
                label: addFavorite ? l.endedInFavorites : l.endedAddToFavorites,
                glyph: addFavorite ? LucideGlyph.check : LucideGlyph.heart,
                on: addFavorite,
                onTap: onFavoriteToggled,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// `m:ss` for calls under an hour, `h:mm:ss` above.
String formatCallDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = (seconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// The 26/700 "Call ended" title on a 34 px line, baseline 26.
class _Heading extends StatelessWidget {
  const _Heading({required this.title});

  final String title;

  static const _style = FStyle(size: 26, weight: FontWeight.w700, lineHeight: 34, letterSpacing: -0.4);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 34,
    child: Semantics(
      header: true,
      child: BaselineBox(
        baseline: 26,
        style: _style,
        child: FText(title, style: _style),
      ),
    ),
  );
}

/// Avatar 56 centred, the name (18/700) on the baseline 19 px below an 8 px gap.
class _Peer extends StatelessWidget {
  const _Peer({required this.name, required this.photo, this.nameGap = 8});

  final String name;
  final ImageProvider? photo;

  /// Gap between the avatar and the name line (the host summary sets the name 1 px lower).
  final double nameGap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DilkiAvatar(size: 56, image: photo, initial: name.isEmpty ? null : name.characters.first.toUpperCase()),
      SizedBox(height: nameGap),
      SizedBox(
        height: 26,
        width: double.infinity,
        child: BaselineBox(
          baseline: 19,
          style: AppText.h4,
          child: FText(name, style: AppText.h4, align: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ],
  );
}

/// An 80 px frosted card: the label (12/500 Slate) on the baseline 30, the value (22/700) on 62,
/// after a 22 px gem when [gem].
class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.gem = false});

  final String label;
  final String value;
  final bool gem;

  static const _value = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30);

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: SizedBox(
      height: 80,
      child: Glass(
        radius: 20,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: BaselineBox(
                  baseline: 30,
                  style: AppText.caption,
                  child: FText(label, style: AppText.caption),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (gem) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 42),
                        child: LucideIcon(LucideGlyph.gem, size: 22, color: AppColors.blue),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: BaselineBox(
                        baseline: 62,
                        style: _value,
                        child: FText(value, style: _value, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Five 40 px stars, 8 px apart, each in a 48 px tap target. Filled Warning up to [rating].
class _Stars extends StatelessWidget {
  const _Stars({required this.rating, required this.onChanged, required this.label});

  final int rating;
  final ValueChanged<int> onChanged;
  final String Function(int stars) label;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) const SizedBox(width: 8),
          Semantics(
            button: true,
            selected: i <= rating,
            label: label(i),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: SizedBox.square(
                dimension: 40,
                child: OverflowBox(
                  maxWidth: 48,
                  maxHeight: 48,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: CustomPaint(
                        size: const Size.square(40),
                        painter: _StarPainter(filled: i <= rating),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter({required this.filled});

  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas
      ..save()
      ..scale(scale);
    final path = LucideIcon.pathOf(LucideGlyph.star);
    final color = filled ? AppColors.warning : AppColors.tertiary;
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / scale
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.filled != filled;
}

/// Coral Tint row after a low rating: flag, the question, and a Report link into 39.
class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(color: AppColors.coralTint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: LucideIcon(LucideGlyph.flag, size: 24, color: AppColors.coral),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: BaselineBox(
              baseline: 33,
              style: AppText.bodyMedium,
              child: FText(
                l.endedWantToReport,
                style: AppText.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onReport,
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: BaselineBox(
                    baseline: 33,
                    style: AppText.label,
                    child: FText(l.endedReport, style: AppText.label, color: AppColors.blue),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The 80 px multiline comment box (radius 20): the text or the hint 16 px in, first line top 14.
class _CommentField extends StatelessWidget {
  const _CommentField({required this.controller, required this.focusNode, required this.hint});

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;

  static const _text = FStyle(size: 16, weight: FontWeight.w500, lineHeight: 24);
  static const _hint = FStyle(size: 16, weight: FontWeight.w400, lineHeight: 24, color: AppColors.placeholder);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final empty = controller.text.isEmpty;
      return SizedBox(
        height: 80,
        child: Glass(
          radius: 20,
          shadow: empty,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Stack(
              children: [
                if (empty) ExcludeSemantics(child: FText(hint, style: _hint)),
                Semantics(
                  label: hint,
                  textField: true,
                  child: EditableText(
                    contextMenuBuilder: buildSelectionToolbar,
                    controller: controller,
                    focusNode: focusNode ?? FocusNode(),
                    style: _text.textStyle(color: AppColors.navy),
                    strutStyle: StrutStyle.disabled,
                    cursorColor: AppColors.blue,
                    backgroundCursorColor: AppColors.border,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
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

/// Add Friend / Add to Favorites: 56 px, radius 16, White with a Border outline, Blue Tint with a
/// Blue outline once on.
class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.glyph, required this.on, required this.onTap});

  final String label;
  final LucideGlyph glyph;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: on,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: on ? AppColors.blueTint : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? AppColors.blue : AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: LucideIcon(glyph, size: 20, color: AppColors.blue),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BaselineBox(
                baseline: 33,
                style: AppText.label,
                child: FText(
                  label,
                  style: AppText.label,
                  color: AppColors.blue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Host: title, the caller, and the earnings card (gross, commission, net credited).
class _HostSummary extends StatelessWidget {
  const _HostSummary({required this.summary, required this.photo});

  final CallSummary summary;
  final ImageProvider? photo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final format = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final earnings = summary.hostEarnings!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(title: l.endedCallEnded),
        const SizedBox(height: 16),
        _Peer(name: summary.counterpart.name, photo: photo, nameGap: 9),
        const SizedBox(height: 24),
        KvCard(
          rows: [
            KvRow(l.endedDuration, formatCallDuration(summary.durationSeconds)),
            KvRow(l.endedGrossEarned, format.format(earnings.grossDiamonds), gem: true),
            KvRow(
              l.endedCommission(earnings.commissionPercent),
              '\u2212${format.format(earnings.commissionDiamonds)}',
              gem: true,
            ),
            KvRow(
              l.endedNetCredited,
              format.format(earnings.netDiamonds),
              emphasis: true,
              valueColor: AppColors.success,
            ),
          ],
        ),
      ],
    );
  }
}
