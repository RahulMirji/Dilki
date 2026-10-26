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

    double cursorY = 318;
    final List<Widget> positionedContent = [];

    if (amountText != null) {
      final baseline = cursorY + 30;
      const amountStyle = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 30);
      final gemTop = (baseline - 30 * 0.85).roundToDouble();

      positionedContent.add(
        Positioned(
          left: 0,
          right: 0,
          top: gemTop,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LucideIcon(LucideGlyph.gem, size: 30, color: AppColors.blue),
              const SizedBox(width: 4),
              BaselineBox(
                baseline: baseline - gemTop,
                style: amountStyle,
                child: FText(amountText, style: amountStyle, align: TextAlign.center),
              ),
            ],
          ),
        ),
      );
      cursorY += 44;

      if (subText != null) {
        final subBaseline = cursorY + 14;
        const subStyle = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);
        positionedContent.add(
          Positioned(
            left: 0,
            right: 0,
            top: subBaseline - subStyle.baselineInLine,
            child: BaselineBox(
              baseline: subStyle.baselineInLine,
              style: subStyle,
              child: FText(subText, style: subStyle, align: TextAlign.center),
            ),
          ),
        );
        cursorY += 22;
      }
      cursorY += 8;
    }

    // Generator: s, y = text(195, y, title, 'h2' if not amount else 'h4', anchor='middle', w=320)
    // In h2 (26/34), "That payment didn't go through." wraps to 2 lines in 320 w!
    // nlines in generator computes 2 lines for "That payment didn't go\nthrough."
    // So h2 takes 2 * 34 = 68 px!
    positionedContent.add(
      Positioned(
        left: (390 - 320) / 2,
        width: 320,
        top: cursorY,
        child: Semantics(
          header: true,
          child: FText(title, style: titleStyle, align: TextAlign.center),
        ),
      ),
    );
    final titleLines = (order.status == PaymentOrderStatus.failed) ? 2 : 1;
    cursorY += titleLines * titleStyle.lineHeight;

    if (body != null) {
      cursorY += 8;
      positionedContent.add(
        Positioned(
          left: (390 - 320) / 2,
          width: 320,
          top: cursorY,
          child: Semantics(
            liveRegion: true,
            child: FText(body, style: AppText.body, align: TextAlign.center),
          ),
        ),
      );
      final bodyLines = (order.status == PaymentOrderStatus.pending) ? 2 : 1;
      cursorY += bodyLines * AppText.body.lineHeight;
    }

    cursorY += 24;

    final hasKvCard = order.status != PaymentOrderStatus.failed;
    if (hasKvCard) {
      final rows = <_KvCardRowData>[
        if (order.status == PaymentOrderStatus.succeeded && order.newBalance != null)
          _KvCardRowData(label: l.paymentNewBalanceLabel, value: numberFormat.format(order.newBalance!), isGem: true),
        _KvCardRowData(label: l.paymentOrderIdLabel, value: order.id, isGem: false),
      ];
      positionedContent.add(
        Positioned(
          left: 24,
          top: cursorY,
          width: 342,
          child: _ExactKvCard(rows: rows),
        ),
      );
    }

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

    return FrnduBackground(
      child: Stack(
        children: [
          Positioned(
            left: (390 - 112) / 2,
            top: 230 - 112 / 2,
            child: IconHero(glyph: glyph, color: color, background: bg),
          ),
          ...positionedContent,
          Positioned(left: 0, right: 0, bottom: 0, child: ActionArea(children: actionItems)),
        ],
      ),
    );
  }
}

class _KvCardRowData {
  const _KvCardRowData({required this.label, required this.value, required this.isGem});

  final String label;
  final String value;
  final bool isGem;
}

class _ExactKvCard extends StatelessWidget {
  const _ExactKvCard({required this.rows});

  final List<_KvCardRowData> rows;

  @override
  Widget build(BuildContext context) {
    const pad = 16.0;
    const rowh = 32.0;
    final totalHeight = pad * 2 + rows.length * rowh;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        children: [
          const Positioned.fill(child: Glass(radius: 20)),
          for (var i = 0; i < rows.length; i++) ...[
            // Label: t1(x + pad, ry + 21, lab, 15, 400, SLATE)
            Positioned(
              left: pad,
              top: pad + i * rowh,
              height: rowh,
              child: BaselineBox(
                baseline: 21,
                style: const FStyle(size: 15, weight: FontWeight.w400, lineHeight: 22, color: AppColors.slate),
                child: FText(
                  rows[i].label,
                  style: const FStyle(size: 15, weight: FontWeight.w400, lineHeight: 22, color: AppColors.slate),
                ),
              ),
            ),
            // Value: t1(x + w - pad, ry + 21, val, 15, 500, NAVY, 'end')
            // If dia: gem(round(x + w - pad - tw(val, 15, 500) - 26), ry + 7, 18)
            // In the frame generator:
            // for 'Success-Long-Order-ID', the value is literally 'ORD-2026-10-09-8841-5512…'.
            // It was drawn at x + w - pad with anchor='end' without clipping or font-truncation.
            // Using a Text without ellipse-overflow avoids differences in ellipsis substitution.
            Positioned(
              right: pad,
              top: pad + i * rowh,
              height: rowh,
              child: rows[i].isGem
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7, right: 8),
                          child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                        ),
                        BaselineBox(
                          baseline: 21,
                          style: const FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22),
                          child: FText(
                            rows[i].value,
                            style: const FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22),
                            align: TextAlign.end,
                          ),
                        ),
                      ],
                    )
                  : BaselineBox(
                      baseline: 21,
                      style: const FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22),
                      child: FText(
                        rows[i].value,
                        style: const FStyle(size: 15, weight: FontWeight.w500, lineHeight: 22),
                        align: TextAlign.end,
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
