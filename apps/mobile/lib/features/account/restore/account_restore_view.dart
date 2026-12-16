import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/account/restore/data/account_deletion.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The banner above the content: offline (no network) or error (the last request failed).
enum RestoreBanner { offline, error }

/// 03A Account Restore, drawn from its inputs (see `AccountRestoreScreen` for the wiring).
/// No top bar and no back: the content scrolls between the status bar (or the top banner)
/// and the pinned actions, clipped 24 px above them.
class AccountRestoreView extends StatelessWidget {
  const AccountRestoreView({
    super.key,
    required this.deletion,
    required this.loading,
    required this.banner,
    required this.limitReached,
    required this.restoring,
    required this.onRestore,
    required this.onContinueDeletion,
    required this.onContactSupport,
    this.scrollController,
    this.failure,
    this.onRetry,
    this.online,
    this.adminOnly = false,
  });

  /// Null while loading, or when loading failed (then only the banner and the actions show).
  final AccountDeletion? deletion;
  final bool loading;
  final AppFailure? failure;
  final VoidCallback? onRetry;
  final bool? online;
  final RestoreBanner? banner;
  final bool limitReached;
  final bool adminOnly;
  final bool restoring;

  /// Null disables Restore My Account.
  final VoidCallback? onRestore;
  final VoidCallback onContinueDeletion;

  /// Null hides Contact Support (the config has no support link).
  final VoidCallback? onContactSupport;
  final ScrollController? scrollController;

  /// The generator wraps the H1 at 342 px with its approximate width table, which runs about
  /// 3% wide for 32/700; with real glyphs "scheduled for deletion" (337.5 px) would fit on one
  /// line. 330 keeps the frame's three lines.
  static const headingWidth = 330.0;

  /// Space after the last item. The Error and Offline frames scroll the content up to 75 px
  /// past its end while the top banner takes room, so the end space allows that.
  static const endSpace = 80.0;

  /// Start-aligned text with letter spacing: SkParagraph spreads the spacing half before and
  /// half after each glyph, Chrome puts it all after, so the frame's first glyph sits
  /// `-letterSpacing / 2` further right (0.3 px for H1).
  static Widget alignStart(FStyle style, Widget text) =>
      Transform.translate(offset: Offset(-style.letterSpacing / 2, 0), child: text);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = deletion;
    final top = MediaQuery.paddingOf(context).top;

    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: top),
          if (banner == RestoreBanner.offline && d != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
            ),
          // The content runs on behind the actions to the bottom edge, ending 24 px above them.
          Expanded(
            child: UnderActionArea(
              gap: 24,
              actions: ActionArea(
                children: [
                  DilkiButton(label: l.restoreButton, onPressed: onRestore, loading: restoring),
                  DilkiButton(
                    label: l.restoreContinueDeletion,
                    kind: DilkiButtonKind.ghost,
                    onPressed: onContinueDeletion,
                  ),
                  if (onContactSupport != null) LinkRow(label: l.restoreContactSupport, onTap: onContactSupport),
                ],
              ),
              builder: (context, endPadding) => d == null
                  ? Padding(
                      padding: EdgeInsets.only(bottom: endPadding),
                      child: loading
                          ? const Center(child: DilkiSpinner(color: AppColors.blue))
                          : FailureStateRegion(
                              child: FailureStateCard(
                                title: l.restoreLoadFailedTitle,
                                failure: failure,
                                online: online,
                                onRetry: onRetry,
                              ),
                            ),
                    )
                  : NavigationScrollView(
                      controller: scrollController,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(24, 24, 24, endSpace + endPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (banner == RestoreBanner.error) ...[
                            FailureStateCard(
                              title: l.restoreActionFailedTitle,
                              failure: failure,
                              online: online,
                              compact: true,
                            ),
                            const SizedBox(height: 16),
                          ],
                          _Content(deletion: d, limitReached: limitReached, adminOnly: adminOnly || d.adminOnly),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.deletion, required this.limitReached, required this.adminOnly});

  final AccountDeletion deletion;
  final bool limitReached;
  final bool adminOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final numbers = NumberFormat.decimalPattern(l.localeName);
    final date = DateFormat('d MMM y', l.localeName).format(deletion.deleteAt.toLocal());
    final pending = deletion.pendingWithdrawals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CalendarHero(days: deletion.erasurePending ? '—' : numbers.format(deletion.daysLeft)),
        const SizedBox(height: 24),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AccountRestoreView.headingWidth),
            child: Semantics(
              header: true,
              child: AccountRestoreView.alignStart(AppText.h1, FText(l.restoreTitle, style: AppText.h1)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AccountRestoreView.alignStart(
          AppText.h2,
          FText(
            deletion.erasurePending ? l.restoreErasurePending : l.restoreDaysLeft(deletion.daysLeft),
            style: AppText.h2,
          ),
        ),
        FText(l.restoreDeletionDate(date), style: AppText.body),
        const SizedBox(height: 24),
        Glass(
          radius: 20,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _SummaryRow(label: l.restoreDiamondBalance, value: numbers.format(deletion.diamondBalance), gem: true),
                const SizedBox(height: 12),
                _SummaryRow(
                  label: l.restoreHostStatus,
                  value: deletion.approvedHost ? l.restoreApprovedHost : l.restoreNotHost,
                ),
                const SizedBox(height: 12),
                _SummaryRow(label: l.restorePendingWithdrawals, value: pending ?? l.restoreNoPendingWithdrawals),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        PersistentBanner(message: l.restoreWarning, variant: BannerVariant.warning),
        if (adminOnly) ...[
          const SizedBox(height: 12),
          InlineMessage(message: l.restoreAdminOnly),
        ] else if (limitReached) ...[
          const SizedBox(height: 12),
          InlineMessage(message: l.restoreLimitReached),
        ],
      ],
    );
  }
}

/// The calendar of `hero_calendar()` (160 high) with the days left drawn on it: 34/700 Navy,
/// centred, baseline 106 below the top of the hero.
class _CalendarHero extends StatelessWidget {
  const _CalendarHero({required this.days});

  final String days;

  static final _dayStyle = AppText.h1.copyWith(size: 34, lineHeight: 42, letterSpacing: 0);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const HeroArt(ArtAssets.heroCalendar, height: 160),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: BaselineBox(
              baseline: 106,
              style: _dayStyle,
              child: FText(days, style: _dayStyle, align: TextAlign.center, maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }
}

/// A summary card row (22 high): Label 14/600 Slate on the left, Body Medium Navy on the
/// right, both on the baseline 16; the diamond glyph (18, Blue) 6 px before the value.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.gem = false});

  final String label;
  final String value;
  final bool gem;

  static Widget _onBaseline(FStyle style, Widget child) =>
      Transform.translate(offset: Offset(0, 16 - style.baselineInLine), child: child);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _onBaseline(
              AppText.label,
              FText(label, style: AppText.label, color: AppColors.slate, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          if (gem) ...[
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
            ),
            const SizedBox(width: 6),
          ],
          _onBaseline(AppText.bodyMedium, FText(value, style: AppText.bodyMedium, maxLines: 1)),
        ],
      ),
    );
  }
}
