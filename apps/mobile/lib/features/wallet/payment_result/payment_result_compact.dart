import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

class PaymentResultCompact extends StatelessWidget {
  const PaymentResultCompact({
    super.key,
    required this.order,
    this.onPrimaryAction,
    this.onTryAgain,
    this.onBackToCall,
  });

  final PaymentOrder order;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onTryAgain;
  final VoidCallback? onBackToCall;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    final (LucideGlyph glyph, Color color, Color bg) = switch (order.status) {
      PaymentOrderStatus.succeeded => (LucideGlyph.checkCircle, AppColors.success, AppColors.blueTint),
      PaymentOrderStatus.pending => (LucideGlyph.clock, AppColors.blue, AppColors.blueTint),
      PaymentOrderStatus.failed => (LucideGlyph.xCircle, AppColors.error, AppColors.coralTint),
    };

    final String title = switch (order.status) {
      PaymentOrderStatus.succeeded => l.paymentAmountAdded(
        diamondAmount(order.diamonds, denomination: order.subunitsPerDiamond),
      ),
      PaymentOrderStatus.pending => l.paymentPendingTitle,
      PaymentOrderStatus.failed => l.paymentCompactFailedTitle,
    };

    final String body = switch (order.status) {
      PaymentOrderStatus.succeeded => l.paymentCompactSuccessBody(
        diamondAmount(order.newBalance ?? order.diamonds, denomination: order.subunitsPerDiamond),
      ),
      PaymentOrderStatus.pending => l.paymentCompactPendingBody,
      PaymentOrderStatus.failed when order.checkoutIncomplete => l.paymentCompactCheckoutIncompleteBody,
      PaymentOrderStatus.failed => switch (order.failureReason) {
        PaymentFailureReason.declined => l.paymentCompactDeclinedBody,
        PaymentFailureReason.insufficientFunds => l.paymentReasonFunds,
        PaymentFailureReason.storeError => l.paymentReasonStore,
        PaymentFailureReason.timeout => l.paymentReasonTimeout,
        null => '',
      },
    };

    final String primaryBtnLabel = switch (order.status) {
      PaymentOrderStatus.succeeded => l.paymentCompactContinueCall,
      PaymentOrderStatus.pending => l.paymentCompactBackToCall,
      PaymentOrderStatus.failed => l.paymentTryAgain,
    };

    final VoidCallback? primaryAction = switch (order.status) {
      PaymentOrderStatus.failed => onTryAgain ?? onPrimaryAction,
      _ => onPrimaryAction,
    };

    // The sheet takes the screen's width; its rows are placed from both edges.
    return SizedBox(
      height: 300,
      child: DilkiSheet(
        handle: true,
        child: Stack(
          children: [
            Positioned(
              left: 24,
              top: 24,
              width: 56,
              height: 56,
              child: order.status == PaymentOrderStatus.succeeded
                  ? const SuccessMark(size: 56)
                  : DecoratedBox(
                      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                      child: Center(child: LucideIcon(glyph, size: 24, color: color)),
                    ),
            ),
            Positioned(
              left: 96,
              right: 24,
              top: 47 - 18 * 0.85,
              child: BaselineBox(
                baseline: 18 * 0.85,
                style: const FStyle(size: 18, weight: FontWeight.w700, lineHeight: 18),
                child: FText(
                  title,
                  style: const FStyle(size: 18, weight: FontWeight.w700, lineHeight: 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Positioned(
              left: 96,
              right: 24,
              top: 70 - 14 * 0.85,
              child: BaselineBox(
                baseline: 14 * 0.85,
                style: const FStyle(size: 14, weight: FontWeight.w400, lineHeight: 14, color: AppColors.slate),
                child: FText(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const FStyle(size: 14, weight: FontWeight.w400, lineHeight: 14, color: AppColors.slate),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 120,
              child: DilkiButton(label: primaryBtnLabel, onPressed: primaryAction),
            ),
            if (order.status == PaymentOrderStatus.failed)
              Positioned(
                left: 24,
                right: 24,
                top: 188,
                child: LinkRow(label: l.paymentCompactBackToCall, onTap: onBackToCall),
              ),
          ],
        ),
      ),
    );
  }
}
