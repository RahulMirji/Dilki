import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/art/icon_hero.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/buttons/link_row.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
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
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final numberFormat = NumberFormat.decimalPattern(locale);

    final (LucideGlyph glyph, Color color, Color bg) = switch (order.status) {
      PaymentOrderStatus.succeeded => (LucideGlyph.checkCircle, AppColors.success, AppColors.blueTint),
      PaymentOrderStatus.pending => (LucideGlyph.clock, AppColors.blue, AppColors.blueTint),
      PaymentOrderStatus.failed => (LucideGlyph.xCircle, AppColors.error, AppColors.coralTint),
    };

    final String title;
    final String? body;
    final String? amountText;
    final String? subText;
    final FStyle titleStyle;

    switch (order.status) {
      case PaymentOrderStatus.succeeded:
        amountText = l.paymentAmountAdded(numberFormat.format(order.diamonds));
        subText = order.bonusDiamonds != null
            ? l.paymentBonusDiamonds(numberFormat.format(order.bonusDiamonds!))
            : null;
        title = l.paymentSuccessTitle;
        titleStyle = AppText.h4;
        body = null;
      case PaymentOrderStatus.pending:
        amountText = null;
        subText = null;
        title = l.paymentPendingTitle;
        titleStyle = AppText.h2;
        body = l.paymentPendingBody;
      case PaymentOrderStatus.failed:
        amountText = null;
        subText = null;
        title = l.paymentFailedTitle;
        titleStyle = AppText.h2;
        body = switch (order.failureReason) {
          PaymentFailureReason.declined => l.paymentReasonDeclined,
          PaymentFailureReason.insufficientFunds => l.paymentReasonFunds,
          PaymentFailureReason.storeError => l.paymentReasonStore,
          PaymentFailureReason.timeout => l.paymentReasonTimeout,
          null => null,
        };
    }

    const amountStyle = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 30);
    const subStyle = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);
    final content = <Widget>[
      if (amountText != null) ...[
        // One 44 px line: the 30 px gem and the amount share the baseline 30 px below its top.
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 5),
                child: LucideIcon(LucideGlyph.gem, size: 30, color: AppColors.blue),
              ),
              const SizedBox(width: 4),
              BaselineBox(
                baseline: 30,
                style: amountStyle,
                child: FText(amountText, style: amountStyle, align: TextAlign.center),
              ),
            ],
          ),
        ),
        if (subText != null)
          SizedBox(
            height: 22,
            child: BaselineBox(
              baseline: 14,
              style: subStyle,
              child: FText(subText, style: subStyle, align: TextAlign.center),
            ),
          ),
        const SizedBox(height: 8),
      ],
      _TextColumn(
        child: Semantics(
          header: true,
          child: FText(title, style: titleStyle, align: TextAlign.center),
        ),
      ),
      if (body != null) ...[
        const SizedBox(height: 8),
        _TextColumn(
          child: Semantics(
            liveRegion: true,
            child: FText(body, style: AppText.body, align: TextAlign.center),
          ),
        ),
      ],
      if (order.status != PaymentOrderStatus.failed) ...[
        const SizedBox(height: 24),
        _ExactKvCard(
          rows: [
            if (order.status == PaymentOrderStatus.succeeded && order.newBalance != null)
              _KvCardRowData(
                label: l.paymentNewBalanceLabel,
                value: numberFormat.format(order.newBalance!),
                isGem: true,
              ),
            _KvCardRowData(label: l.paymentOrderIdLabel, value: order.id, isGem: false),
          ],
        ),
      ],
    ];

    final actionItems = <Widget>[
      if (order.status == PaymentOrderStatus.failed)
        Padding(
          padding: const EdgeInsets.only(bottom: 0),
          child: FText(l.paymentFailureNote, style: AppText.notice, align: TextAlign.center),
        ),
      if (order.status == PaymentOrderStatus.succeeded) ...[
        FrnduButton(label: l.paymentContinue, onPressed: onContinue),
        LinkRow(label: l.paymentViewReceipt, onTap: onViewReceipt),
      ] else if (order.status == PaymentOrderStatus.pending) ...[
        FrnduButton(label: l.paymentCheckStatus, loading: isChecking, onPressed: onCheckStatus),
        LinkRow(label: l.paymentBackToApp, onTap: onBackToApp),
      ] else if (order.status == PaymentOrderStatus.failed) ...[
        FrnduButton(label: l.paymentTryAgain, onPressed: onTryAgain),
        LinkRow(label: l.paymentChooseAnotherBundle, onTap: onChooseAnotherBundle),
        if (onContactSupport != null) LinkRow(label: l.paymentContactSupport, onTap: onContactSupport),
      ],
    ];

    // Hero centre 230 and content top 318 on the 844 frame: 183 / 271 below the 47 px status bar.
    return FrnduBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          // The content runs on behind the actions to the bottom edge, ending 24 px above them.
          Expanded(
            child: UnderActionArea(
              gap: 0,
              actions: ActionArea(children: actionItems),
              builder: (context, endPadding) => SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 127, 24, 24 + endPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: IconHero(glyph: glyph, color: color, background: bg),
                    ),
                    const SizedBox(height: 32),
                    ...content,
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
