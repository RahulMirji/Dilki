import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_view.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The 35 detail sheet: title and status, the amount, payout, destination and reference, then the
/// failure reason with the refund, or "Download receipt" when the server has one.
class WithdrawalSheet extends StatelessWidget {
  const WithdrawalSheet({super.key, required this.withdrawal, required this.onReceipt});

  final Withdrawal withdrawal;

  /// Opens [Withdrawal.receiptUrl].
  final VoidCallback onReceipt;

  static const _bandUnderLink = 44.0;
  static const _bandUnderCard = 62.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final w = withdrawal;
    final completed = w.status == WithdrawalStatus.completed;
    final inset = MediaQuery.paddingOf(context).bottom;
    final receipt = completed && w.receiptUrl != null;
    // The sheet keeps a free band above the home inset: smaller under the receipt link, which is a 44 px target itself.
    final band = receipt ? _bandUnderLink : _bandUnderCard;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, (inset == 0 ? 34 : inset) + band),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PersistentBanner(message: l.payoutTestNotice),
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: BaselineBox(
                      baseline: 45.2 - 28,
                      style: AppText.h3,
                      child: Semantics(header: true, child: FText(l.wdHistoryDetailsTitle, style: AppText.h3)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  withdrawalStatusPill(l, w.status),
                ],
              ),
            ),
            const SizedBox(height: 12),
            KvCard(
              rows: [
                KvRow(l.wdHistoryAmountLabel, formatPayoutMoney(w.payout, locale)),
                KvRow(completed ? l.wdHistoryReceived : l.wdHistoryPayout, formatPayoutMoney(w.payout, locale)),
                KvRow(l.wdHistorySentTo, payoutDestinationLabel(l, w.destination)),
                KvRow(l.wdHistoryReference, w.reference),
              ],
            ),
            if (w.fundsReturned || w.fundsStatus == WithdrawalFundsStatus.reserved) ...[
              const SizedBox(height: 16),
              PersistentBanner(
                message: w.fundsReturned ? l.payoutFundsReturned : l.payoutFundsHeld,
                variant: w.fundsReturned ? BannerVariant.warning : BannerVariant.error,
              ),
            ],
            if (receipt) ...[const SizedBox(height: 12), LinkRow(label: l.wdHistoryDownloadReceipt, onTap: onReceipt)],
          ],
        ),
      ),
    );
  }
}
