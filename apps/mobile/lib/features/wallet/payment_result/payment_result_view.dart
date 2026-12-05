import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/payment_result/widgets/payment_failure_view.dart';
import 'package:dilki_mobile/features/wallet/payment_result/widgets/payment_progress.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/icon_hero.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

class PaymentResultView extends StatelessWidget {
  const PaymentResultView({
    super.key,
    required this.order,
    this.isChecking = false,
    this.supportUrl,
    required this.onContinue,
    required this.onViewReceipt,
    required this.onCheckStatus,
    required this.onBackToApp,
    required this.onTryAgain,
    required this.onChooseAnotherBundle,
    required this.onContactSupport,
  });

  final PaymentOrder order;
  final bool isChecking;
  final String? supportUrl;

  final VoidCallback onContinue;
  final VoidCallback onViewReceipt;
  final VoidCallback onCheckStatus;
  final VoidCallback onBackToApp;
  final VoidCallback onTryAgain;
  final VoidCallback onChooseAnotherBundle;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    if (order.status == PaymentOrderStatus.failed) {
      return PaymentFailureView(
        order: order,
        onBack: onContinue,
        onTryAgain: onTryAgain,
        onChooseAnotherBundle: onChooseAnotherBundle,
        onContactSupport: onContactSupport,
      );
    }
    final l = AppLocalizations.of(context);
    final success = order.status == PaymentOrderStatus.succeeded;
    final pending = order.status == PaymentOrderStatus.pending;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final body = order.checkoutIncomplete
        ? l.paymentCheckoutIncompleteBody
        : pending
        ? l.paymentPendingBody
        : switch (order.failureReason) {
            PaymentFailureReason.declined => l.paymentReasonDeclined,
            PaymentFailureReason.insufficientFunds => l.paymentReasonFunds,
            PaymentFailureReason.storeError => l.paymentReasonStore,
            PaymentFailureReason.timeout => l.paymentReasonTimeout,
            null => null,
          };
    final actions = <Widget>[
      if (success) ...[
        DilkiButton(label: l.paymentContinue, onPressed: onContinue),
        LinkRow(label: l.paymentViewReceipt, onTap: onViewReceipt),
      ] else if (pending) ...[
        DilkiButton(
          label: l.paymentCheckStatus,
          loading: isChecking,
          onPressed: onCheckStatus,
          iconLeft: LucideGlyph.refreshCw,
        ),
        LinkRow(label: l.paymentBackToApp, onTap: onBackToApp),
      ] else ...[
        DilkiButton(label: l.paymentTryAgain, onPressed: onTryAgain),
        LinkRow(label: l.paymentChooseAnotherBundle, onTap: onChooseAnotherBundle),
        if (onContactSupport != null) LinkRow(label: l.paymentContactSupport, onTap: onContactSupport),
      ],
    ];
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          leading: TopBarButton(
            glyph: LucideGlyph.arrowLeft,
            onTap: pending ? onBackToApp : onContinue,
            semanticLabel: l.back,
          ),
        ),
        body: UnderActionArea(
          gap: 16,
          actions: ActionArea(children: actions),
          builder: (context, endPadding) => NavigationScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + endPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: success
                      ? const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: SuccessMark(size: 132))
                      : pending
                      ? const PaymentProgressHero()
                      : const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: IconHero(
                            glyph: LucideGlyph.xCircle,
                            color: AppColors.error,
                            background: AppColors.coralTint,
                          ),
                        ),
                ),
                const SizedBox(height: 20),
                _TextColumn(
                  child: Semantics(
                    header: true,
                    child: FText(
                      success
                          ? l.paymentSuccessTitle
                          : pending
                          ? l.paymentPendingTitle
                          : l.paymentFailedTitle,
                      style: AppText.h2,
                      align: TextAlign.center,
                    ),
                  ),
                ),
                if (success) ...[
                  const SizedBox(height: 16),
                  // One 44 px line: the 30 px gem and the amount share the baseline 30 px below its top.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const LucideIcon(LucideGlyph.gem, size: 26, color: AppColors.blue),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FText(
                          l.paymentAmountAdded(
                            diamondAmount(order.diamonds, denomination: order.subunitsPerDiamond, locale: locale),
                          ),
                          style: AppText.h3,
                          align: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  if (order.bonusDiamonds != null) ...[
                    const SizedBox(height: 6),
                    FText(
                      l.paymentBonusDiamonds(NumberFormat.decimalPattern(locale).format(order.bonusDiamonds!)),
                      style: AppText.notice,
                      align: TextAlign.center,
                    ),
                  ],
                ] else if (body != null) ...[
                  const SizedBox(height: 12),
                  _TextColumn(
                    child: Semantics(
                      liveRegion: true,
                      child: FText(body, style: AppText.body, align: TextAlign.center),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (pending) const PaymentProgressSteps(),
                if (success && order.newBalance != null)
                  _ExactKvCard(
                    rows: [
                      _KvCardRowData(
                        label: l.paymentNewBalanceLabel,
                        value: diamondAmount(order.newBalance!, denomination: order.subunitsPerDiamond, locale: locale),
                        isGem: true,
                      ),
                    ],
                  ),
                if (!success && !pending && !order.checkoutIncomplete)
                  FText(l.paymentFailureNote, style: AppText.notice, align: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title and body wrap at 320 px, centred on the 342 px content column.
class _TextColumn extends StatelessWidget {
  const _TextColumn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(child: SizedBox(width: 320, child: child));
}

class _KvCardRowData {
  const _KvCardRowData({required this.label, required this.value, required this.isGem});

  final String label;
  final String value;
  final bool isGem;
}

/// [KvCard]'s geometry (Glass radius 20, padding 16, 32 px rows, baselines 21 px below the row
/// top) with a gem before diamond values; [KvCard] has no gem slot. Long values ellipsize.
class _ExactKvCard extends StatelessWidget {
  const _ExactKvCard({required this.rows});

  final List<_KvCardRowData> rows;

  static const _baseline = 21.0;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final row in rows) _row(row)],
        ),
      ),
    );
  }

  Widget _row(_KvCardRowData row) => MergeSemantics(
    child: SizedBox(
      height: 32,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaselineBox(
            baseline: _baseline,
            style: AppText.body,
            child: FText(row.label, style: AppText.body),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (row.isGem)
                  const Padding(
                    padding: EdgeInsets.only(top: 7, right: 8),
                    child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                  ),
                Flexible(
                  child: BaselineBox(
                    baseline: _baseline,
                    style: AppText.bodyMedium,
                    child: FText(
                      row.value,
                      style: AppText.bodyMedium,
                      align: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
