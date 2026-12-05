import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 31 Transaction History, drawn from one state: tabs, chip filter, rows grouped by month,
/// paging spinner, and the loading, empty and error states. Content scrolls under the top bar.
class TransactionsView extends StatelessWidget {
  const TransactionsView({
    super.key,
    required this.state,
    required this.onBack,
    required this.onExport,
    required this.onTab,
    required this.onType,
    required this.onStatus,
    required this.onRow,
    required this.onRetry,
    required this.onRefresh,
    required this.onNearEnd,
    this.scrollController,
    this.exportEnabled = true,
  });

  final TxState state;
  final bool exportEnabled;
  final VoidCallback onBack;
  final VoidCallback onExport;
  final ValueChanged<TxTab> onTab;
  final ValueChanged<TxKind?> onType;
  final ValueChanged<TxStatus?> onStatus;
  final ValueChanged<Transaction> onRow;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = state.query;
    final body = state.body;
    final header = <Widget>[
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SegmentedTabs<TxTab>(
          items: [(TxTab.all, l.txTabAll), (TxTab.purchases, l.txTabPurchases)],
          selected: q.tab,
          onSelect: onTab,
        ),
      ),
      const SizedBox(height: 12 - 6),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SizedBox(
          height: 48,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: _spaced(
                    q.tab == TxTab.all
                        ? [
                            _chip(l.txFilterAllTypes, q.type == null, () => onType(null)),
                            _chip(l.txFilterRecharges, q.type == TxKind.recharge, () => onType(TxKind.recharge)),
                            _chip(l.txFilterCalls, q.type == TxKind.call, () => onType(TxKind.call)),
                            _chip(l.txFilterChat, q.type == TxKind.chat, () => onType(TxKind.chat)),
                          ]
                        : [
                            _chip(l.txFilterAll, q.status == null, () => onStatus(null)),
                            _chip(
                              l.txStatusSuccess,
                              q.status == TxStatus.succeeded,
                              () => onStatus(TxStatus.succeeded),
                            ),
                            _chip(l.txStatusPending, q.status == TxStatus.pending, () => onStatus(TxStatus.pending)),
                            _chip(l.txStatusFailed, q.status == TxStatus.failed, () => onStatus(TxStatus.failed)),
                          ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8 - 6),
    ];
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          title: l.txTitle,
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
          trailing: exportEnabled
              ? TopBarButton(glyph: LucideGlyph.mail, onTap: onExport, semanticLabel: l.txExport)
              : null,
        ),
        body: ClipRect(
          child: switch (body) {
            TxLoaded(:final items) when items.isNotEmpty => _List(
              header: header,
              body: body,
              onRow: onRow,
              onRefresh: onRefresh,
              onNearEnd: onNearEnd,
              controller: scrollController,
            ),
            _ => NavigationScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...header,
                  switch (body) {
                    TxLoading() => Semantics(label: l.txLoading, child: const _LoadingRows()),
                    TxFailed() => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 150 - 40, 24, 0),
                      child: EmptyState(
                        glyph: LucideGlyph.cloudOff,
                        title: l.txErrorTitle,
                        body: l.txErrorBody,
                        actionGap: 14,
                        actions: [
                          Center(
                            child: SizedBox(
                              width: 196,
                              child: DilkiButton(label: l.txRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 160 - 40, 24, 0),
                      child: EmptyState(glyph: LucideGlyph.receipt, title: l.txEmptyTitle, body: l.txEmptyBody),
                    ),
                  },
                ],
              ),
            ),
          },
        ),
        controller: scrollController,
      ),
    );
  }

  static List<Widget> _spaced(List<Widget> chips) => [
    for (final (i, chip) in chips.indexed) ...[if (i > 0) const SizedBox(width: 6), chip],
  ];

  static DilkiChip _chip(String label, bool on, VoidCallback onTap) => DilkiChip(
    label: label,
    state: on ? DilkiChipState.selected : DilkiChipState.unselected,
    onTap: onTap,
    chipHeight: 36,
    horizontalPadding: 10,
  );
}

class _List extends StatelessWidget {
  const _List({
    required this.header,
    required this.body,
    required this.onRow,
    required this.onRefresh,
    required this.onNearEnd,
    required this.controller,
  });

  final List<Widget> header;
  final TxLoaded body;
  final ValueChanged<Transaction> onRow;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final month = DateFormat.yMMMM(locale);
    final when = DateFormat('d MMM, h:mm a', locale);
    final number = NumberFormat.decimalPattern(locale);
    final children = <Widget>[...header];
    String? current;
    for (final tx in body.items) {
      final local = tx.createdAt.toLocal();
      final label = month.format(local);
      if (label != current) {
        current = label;
        children.add(_SectionLabel(label));
      }
      children.add(_TxRow(tx: tx, time: when.format(local), number: number, onTap: () => onRow(tx)));
    }
    if (body.loadingMore) {
      children.add(
        Semantics(
          liveRegion: true,
          label: l.txLoadingMore,
          child: const SizedBox(
            height: 48,
            child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
          ),
        ),
      );
    }
    // Room under the last row so the list scrolls past its end, as the frames do (Load-More at 140).
    children.add(const SizedBox(height: 200));
    return PullToRefreshListener(
      onRefresh: onRefresh,
      onNearEnd: onNearEnd,
      child: NavigationScrollView(
        controller: controller,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

/// `section_label()`: 14/600 Slate on the baseline 15 of a 28 px slot.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: SizedBox(
      height: 28,
      child: Semantics(
        header: true,
        child: LineText(label, style: AppText.label, baseline: 15, color: AppColors.slate),
      ),
    ),
  );
}

/// `list_row(h=80)` of a transaction: a frosted tile (x 12, 8 px shorter than the slot), a 48 px
/// icon disc, the title, the time and the detail line, and the signed amount with a pill or unit.
class _TxRow extends StatelessWidget {
  const _TxRow({required this.tx, required this.time, required this.number, required this.onTap});

  final Transaction tx;
  final String time;
  final NumberFormat number;
  final VoidCallback onTap;

  static const _amount = FStyle(size: 15, weight: FontWeight.w700, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final credit = tx.diamonds > 0;
    final title = switch (tx.kind) {
      TxKind.recharge => l.txRecharge,
      TxKind.call => l.txCallWith(tx.counterpartName!),
      TxKind.chat => l.txChatWith(tx.counterpartName!),
    };
    final detail = switch (tx.kind) {
      TxKind.recharge => switch (tx.status) {
        TxStatus.succeeded => l.paymentSuccessTitle,
        TxStatus.pending => l.txPaymentPending,
        _ => l.paymentFailedTitle,
      },
      TxKind.call => l.txMinutes(_minutes(tx.durationSeconds!)),
      TxKind.chat => l.txMessages(tx.messageCount!),
    };
    final glyph = switch (tx.kind) {
      TxKind.recharge => LucideGlyph.gem,
      TxKind.call => tx.videoCall! ? LucideGlyph.video : LucideGlyph.phone,
      TxKind.chat => LucideGlyph.messageCircle,
    };
    final abs = diamondAmount(tx.diamonds.abs(), denomination: tx.subunitsPerDiamond);
    final amount = credit ? '+$abs' : '\u2212$abs';
    final status = tx.status;
    final amountColor = !credit
        ? AppColors.navy
        : (status == null || status == TxStatus.succeeded)
        ? AppColors.success
        : AppColors.slate;
    final pill = switch (status) {
      TxStatus.pending => StatusPill(label: l.txStatusPending, height: 20),
      TxStatus.failed => StatusPill(label: l.txStatusFailed, kind: StatusPillKind.failed, height: 20),
      _ => null,
    };
    return Tap(
      label: l.txRowLabel(title, amount, time),
      onTap: onTap,
      child: SizedBox(
        height: 80,
        child: Stack(
          children: [
            const Positioned(left: 12, right: 12, top: 4, bottom: 4, child: Glass(radius: 20, shadow: false)),
            Positioned(
              left: 24,
              top: 16,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: credit ? AppColors.blueTint : AppColors.creamSurface,
                  shape: BoxShape.circle,
                ),
                child: Center(child: LucideIcon(glyph, size: 24, color: credit ? AppColors.blue : AppColors.slate)),
              ),
            ),
            Positioned(left: 84, right: 120, top: 0, child: LineText(title, style: AppText.bodyMedium, baseline: 27)),
            Positioned(left: 84, right: 120, top: 0, child: LineText(time, style: AppText.caption, baseline: 46)),
            Positioned(
              left: 84,
              right: 120,
              top: 0,
              child: LineText(detail, style: AppText.caption, baseline: 64, color: AppColors.tertiary),
            ),
            Positioned(
              right: 24,
              top: 0,
              child: LineText(amount, style: _amount, baseline: 32, color: amountColor, align: TextAlign.end),
            ),
            Positioned(
              right: 24,
              top: 42,
              child: pill ?? LineText(l.txDiamonds, style: AppText.caption, baseline: 10, color: AppColors.tertiary),
            ),
          ],
        ),
      ),
    );
  }

  static String _minutes(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// `skeleton_rows(y, 6, 80)`: a 48 px disc and three bars per row.
class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 6; i++)
        const SizedBox(
          height: 80,
          child: Stack(
            children: [
              Positioned(left: 24, top: 16, child: Skeleton(width: 48, height: 48, radius: 24)),
              Positioned(left: 84, top: 26, child: Skeleton(width: 150, height: 12)),
              Positioned(left: 84, top: 44, child: Skeleton(width: 100, height: 10)),
              // The value bar ends 24 px from the right edge (x 306..366 of the frame).
              Positioned(right: 24, top: 32, child: Skeleton(width: 60, height: 14)),
            ],
          ),
        ),
    ],
  );
}
