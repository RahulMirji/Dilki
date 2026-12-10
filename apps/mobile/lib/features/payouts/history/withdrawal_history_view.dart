import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The pill of a withdrawal status, shared by the rows and the detail sheet.
StatusPill withdrawalStatusPill(AppLocalizations l, WithdrawalStatus status) => switch (status) {
  WithdrawalStatus.requested ||
  WithdrawalStatus.submitting ||
  WithdrawalStatus.pendingApproval ||
  WithdrawalStatus.queued => StatusPill(label: l.wdHistoryPending),
  WithdrawalStatus.processing => StatusPill(label: l.wdHistoryProcessing),
  WithdrawalStatus.completed => StatusPill(label: l.wdHistoryCompleted, kind: StatusPillKind.success),
  WithdrawalStatus.failed => StatusPill(label: l.wdHistoryFailed, kind: StatusPillKind.failed),
  WithdrawalStatus.review => StatusPill(label: l.payoutStatusReview, kind: StatusPillKind.review),
  WithdrawalStatus.cancelled => StatusPill(label: l.payoutStatusCancelled, kind: StatusPillKind.neutral),
  WithdrawalStatus.reversed => StatusPill(label: l.payoutStatusReversed, kind: StatusPillKind.neutral),
};

/// 35 Withdrawal History content, drawn from one state.
class WithdrawalHistoryView extends StatelessWidget {
  const WithdrawalHistoryView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.onBack,
    required this.onRow,
    required this.onRetry,
    required this.onRefresh,
    required this.onNearEnd,
    this.onRecovery,
  });

  final WdHistoryState state;
  final bool deviceOnline;
  final VoidCallback onBack;
  final ValueChanged<Withdrawal> onRow;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final VoidCallback? onRecovery;

  static const _contentTop = 103.0;

  /// Disc top of the full-screen states (centre 360), under the content top.
  static const _stateTop = 320.0 - _contentTop;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          title: l.wdHistoryTitle,
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
          trailing: onRecovery == null
              ? null
              : TopBarButton(glyph: LucideGlyph.wallet, onTap: onRecovery!, semanticLabel: l.withdrawViewWithdrawal),
        ),
        body: ClipRect(
          child: switch (s) {
            WdHistoryLoaded(:final items) when items.isNotEmpty => _List(
              state: s,
              deviceOnline: deviceOnline,
              onRow: onRow,
              onRefresh: onRefresh,
              onNearEnd: onNearEnd,
            ),
            WdHistoryLoading() => Semantics(label: l.wdHistoryLoading, child: const _LoadingRows()),
            WdHistoryLoaded() => _state(
              context,
              EmptyState(glyph: LucideGlyph.receipt, title: l.wdHistoryEmptyTitle, body: l.wdHistoryEmptyBody),
            ),
            WdHistoryFailed() when !deviceOnline => _state(
              context,
              EmptyState(
                glyph: LucideGlyph.wifiOff,
                title: l.wdHistoryOfflineTitle,
                body: l.wdHistoryOfflineBody,
                actions: [_retry(l)],
              ),
            ),
            WdHistoryFailed() => _state(
              context,
              EmptyState(
                glyph: LucideGlyph.cloudOff,
                title: l.wdHistoryErrorTitle,
                body: l.wdHistoryErrorBody,
                actions: [_retry(l)],
              ),
            ),
          },
        ),
      ),
    );
  }

  Widget _retry(AppLocalizations l) => Center(
    child: SizedBox(
      width: 196,
      child: DilkiButton(label: l.wdHistoryRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
    ),
  );

  /// The full-screen states sit mid-screen: a taller or shorter screen than the 844 frame moves
  /// them by half the difference.
  Widget _state(BuildContext context, Widget child) => NavigationScrollView(
    padding: EdgeInsets.fromLTRB(24, _stateTop + (MediaQuery.sizeOf(context).height - 844) / 2, 24, 24),
    child: child,
  );
}

class _List extends StatelessWidget {
  const _List({
    required this.state,
    required this.deviceOnline,
    required this.onRow,
    required this.onRefresh,
    required this.onNearEnd,
  });

  final WdHistoryLoaded state;
  final bool deviceOnline;
  final ValueChanged<Withdrawal> onRow;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat('d MMM y', locale);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return PullToRefreshListener(
      onRefresh: onRefresh,
      onNearEnd: onNearEnd,
      child: NavigationScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: EdgeInsets.fromLTRB(12, 16, 12, 24 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!deviceOnline) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: PersistentBanner(message: l.wdHistoryOffline, variant: BannerVariant.offline),
              ),
              const SizedBox(height: 12),
            ],
            for (final (i, w) in state.items.indexed) ...[
              if (i > 0) const SizedBox(height: 8),
              WithdrawalRow(
                withdrawal: w,
                amount: l.wdHistoryAmount(formatPayoutMoney(w.payout, locale)),
                date: date.format(w.createdAt.toLocal()),
                onTap: () => onRow(w),
              ),
            ],
            if (state.loadingMore)
              Semantics(
                liveRegion: true,
                label: l.wdHistoryLoadingMore,
                child: const SizedBox(
                  height: 56,
                  child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A 35 row (`wd_row()`): frosted, 72 high, the landmark disc, amount, date and reference, and the
/// status pill 12 px from the right edge.
class WithdrawalRow extends StatelessWidget {
  const WithdrawalRow({
    super.key,
    required this.withdrawal,
    required this.amount,
    required this.date,
    required this.onTap,
  });

  final Withdrawal withdrawal;
  final String amount;
  final String date;
  final VoidCallback onTap;

  static const _small = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18);
  static const _titleBaseline = 23.0;
  static const _dateBaseline = 42.0;
  static const _referenceBaseline = 60.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pill = withdrawalStatusPill(l, withdrawal.status);
    // Each line's own baseline from the end of the line above it.
    final titleEnd = _titleBaseline - AppText.bodyMedium.baselineInLine + AppText.bodyMedium.lineHeight;
    final dateEnd = _dateBaseline - _small.baselineInLine + _small.lineHeight;
    return Tap(
      label: l.wdHistoryRowLabel(amount, date, pill.label),
      onTap: onTap,
      child: Glass(
        radius: 20,
        shadow: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: SizedBox.square(
                    dimension: 48,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                      child: Center(child: LucideIcon(LucideGlyph.landmark, size: 24, color: AppColors.blue)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LineText(amount, style: AppText.bodyMedium, baseline: _titleBaseline),
                      LineText(date, style: _small, baseline: _dateBaseline - titleEnd, color: AppColors.slate),
                      LineText(
                        withdrawal.reference,
                        style: _small,
                        baseline: _referenceBaseline - dateEnd,
                        color: AppColors.tertiary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(padding: const EdgeInsets.only(top: 24), child: pill),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `skeleton_rows(y, 5, 72)`: a 48 px disc and three bars per row.
class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => NavigationScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      children: [
        for (var i = 0; i < 5; i++)
          const SizedBox(
            height: 72,
            child: Stack(
              children: [
                Positioned(left: 24, top: 8, child: Skeleton(width: 48, height: 48, radius: 24)),
                Positioned(left: 84, top: 18, child: Skeleton(width: 150, height: 12)),
                Positioned(left: 84, top: 36, child: Skeleton(width: 100, height: 10)),
                Positioned(right: 24, top: 24, child: Skeleton(width: 60, height: 14)),
              ],
            ),
          ),
      ],
    ),
  );
}
