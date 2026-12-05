import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

Future<bool?> showRechargeQuote(BuildContext context, RechargeQuote quote) => showDilkiSheet<bool>(
  context,
  builder: (context) {
    final l = AppLocalizations.of(context), locale = Localizations.localeOf(context).toLanguageTag();
    return DilkiSheet(
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FText(l.promoQuoteTitle, style: AppText.h3, align: TextAlign.center),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const LucideIcon(LucideGlyph.gem, size: 28, color: AppColors.blue),
                    const SizedBox(width: 10),
                    Flexible(
                      child: FText(
                        diamondAmount(quote.diamonds, denomination: quote.denomination, locale: locale),
                        style: AppText.h2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FText(
                  l.promoQuoteSavings(rupeeAmount(quote.discountPaise, locale: locale)),
                  style: AppText.body,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 20),
                DilkiButton(
                  label: l.promoPay(rupeeAmount(quote.price.amountMinor, locale: locale)),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                LinkRow(label: l.spinCongratsLater, onTap: () => Navigator.of(context).pop(false)),
              ],
            ),
          ),
        ),
      ),
    );
  },
);
