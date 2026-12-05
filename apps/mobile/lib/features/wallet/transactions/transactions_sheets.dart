import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The sheet of one transaction (`receipt_sheet()`): Receipt for a completed recharge, Payment
/// pending for a pending one, Call details for a call. Failed recharges and chats show the
/// receipt rows without actions.
class TransactionSheet extends StatelessWidget {
  const TransactionSheet({
    super.key,
    required this.detail,
    required this.onClose,
    this.onDownload,
    this.onPaymentIssue,
    required this.onCheckStatus,
  });

  final TransactionDetail detail;
  final VoidCallback onClose;

  /// Null hides Download PDF (no receipts link in the config, or no invoice yet).
  final VoidCallback? onDownload;

  /// Null hides "Payment issue?" (no support link in the config).
  final VoidCallback? onPaymentIssue;
  final VoidCallback onCheckStatus;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    final tx = detail.transaction;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final call = tx.kind == TxKind.call;
    final pending = tx.status == TxStatus.pending;

    final String title;
    final List<KvRow> rows;
    final List<Widget> actions;
    if (call) {
      title = l.txCallDetails;
      rows = [
        KvRow(l.txHost, tx.counterpartName!),
        KvRow(l.txType, tx.videoCall! ? l.txVideoCall : l.txVoiceCall),
        KvRow(l.txDuration, _duration(tx.durationSeconds!)),
        KvRow(l.txRate, l.txRateValue(number.format(detail.ratePerMinute!)), gem: true),
        KvRow(l.txCharged, diamondAmount(tx.diamonds.abs(), denomination: tx.subunitsPerDiamond), gem: true),
      ];
      actions = [
        SizedBox(
          height: 40,
          child: FText(l.txChargeNote, style: AppText.notice, align: TextAlign.center),
        ),
      ];
    } else {
      title = pending ? l.txPaymentPending : l.txReceipt;
      final paid = detail.amountPaid;
      final bonus = detail.bonusDiamonds;
      final bundle = detail.bundleDiamonds;
      rows = [
        if (bundle != null)
          KvRow(
            l.txBundle,
            bonus == null
                ? diamondAmount(bundle, denomination: tx.subunitsPerDiamond)
                : l.txBundleBonus(
                    diamondAmount(bundle, denomination: tx.subunitsPerDiamond),
                    diamondAmount(bonus, denomination: tx.subunitsPerDiamond),
                  ),
            gem: true,
          ),
        if (paid != null)
          KvRow(
            l.txAmountPaid,
            NumberFormat.simpleCurrency(
              locale: locale,
              name: paid.currency,
              decimalDigits: paid.amountMinor % 100 == 0 ? 0 : 2,
            ).format(paid.amountMinor / 100),
          ),
        if (detail.paymentMethod != null) KvRow(l.txPaymentMethod, detail.paymentMethod!),
        KvRow(
          l.txStatus,
          switch (tx.status) {
            TxStatus.succeeded => l.txStatusSuccess,
            TxStatus.pending => l.txStatusPending,
            _ => l.txStatusFailed,
          },
          valueColor: switch (tx.status) {
            TxStatus.succeeded => AppColors.success,
            TxStatus.pending => AppColors.blue,
            _ => AppColors.error,
          },
        ),
        if (detail.invoiceId != null) KvRow(l.txInvoice, detail.invoiceId!),
      ];
      final download = onDownload;
      final issue = onPaymentIssue;
      actions = pending
          ? [DilkiButton(label: l.txCheckStatus, onPressed: onCheckStatus)]
          : [
              if (download != null)
                DilkiButton(label: l.txDownloadPdf, kind: DilkiButtonKind.secondary, onPressed: download),
              if (issue != null) LinkRow(label: l.txPaymentIssue, onTap: issue),
            ];
    }

    // `receipt_sheet()`: the card starts 70 below the sheet top; the actions follow 18 (Receipt),
    // 74 (Payment pending) or 90 (Call details) below it and end above the home inset.
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(bottom: (bottom == 0 ? 34 : bottom) + (call || pending ? 0 : 12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTopBar(title: title, onClose: onClose, closeLabel: l.txClose),
            const SizedBox(height: 70 - SheetTopBar.height),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: KvCard(rows: rows),
            ),
            SizedBox(height: call ? 90 : (pending ? 74 : 18)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: actions),
            ),
          ],
        ),
      ),
    );
  }

  static String _duration(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
