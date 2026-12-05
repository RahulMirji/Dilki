import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The in-call balance banner (22): "Running low" with an Add action, or the zero-balance grace
/// countdown. Placed by the call screen at y 259, 24 px from each side.
class LowBalanceBanner extends StatelessWidget {
  const LowBalanceBanner({super.key, this.graceSeconds, required this.onAdd, this.sheetOpen = false});

  /// Seconds before the call ends; null while the balance is only low.
  final int? graceSeconds;
  final VoidCallback onAdd;

  /// The 22 sheet is open under the banner: the countdown states the balance as well.
  final bool sheetOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final grace = graceSeconds;
    if (grace != null) {
      final time = '${grace ~/ 60}:${(grace % 60).toString().padLeft(2, '0')}';
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onAdd,
        child: PersistentBanner(
          message: sheetOpen ? l.lowBalanceGrace(time) : l.inCallGrace(time),
          variant: BannerVariant.error,
        ),
      );
    }
    return PersistentBanner(
      message: l.lowBalanceRunningLow,
      variant: BannerVariant.warning,
      actionLabel: l.lowBalanceAdd,
      onAction: onAdd,
    );
  }
}

/// The 22 top-up sheet (`low_sheet()`): title, time left, an optional inline error, the three
/// micro-bundles (72 px cards, 12 apart) and "See all bundles". While one bundle is purchasing the
/// others are dimmed.
class LowBalanceSheet extends StatelessWidget {
  const LowBalanceSheet({
    super.key,
    required this.bundles,
    required this.minutesLeft,
    required this.purchasing,
    required this.failed,
    required this.onBundle,
    required this.onSeeAll,
  });

  final List<StoreBundle> bundles;
  final int minutesLeft;
  final String? purchasing;
  final bool failed;
  final ValueChanged<StoreBundle> onBundle;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, bottom == 0 ? 34 : bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.lowBalanceTitle, style: AppText.h3)),
            const SizedBox(height: 8),
            FText(l.lowBalanceMinutesLeft(minutesLeft), style: AppText.body),
            const SizedBox(height: 16),
            // The error line adds 30 px to the sheet (`low_sheet('failed')`).
            if (failed) SizedBox(height: 30, child: InlineMessage(message: l.lowBalanceFailed)),
            for (final b in bundles) ...[
              _MicroBundle(
                bundle: b,
                state: purchasing == null
                    ? _MicroState.ready
                    : purchasing == b.id
                    ? _MicroState.purchasing
                    : _MicroState.disabled,
                onTap: () => onBundle(b),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 4),
            LinkRow(label: l.lowBalanceSeeAll, onTap: onSeeAll),
          ],
        ),
      ),
    );
  }
}

enum _MicroState { ready, purchasing, disabled }

/// A 72 px White card with a Card Border outline: gem 24, the amount (22/700) and the price pill.
class _MicroBundle extends StatelessWidget {
  const _MicroBundle({required this.bundle, required this.state, required this.onTap});

  final StoreBundle bundle;
  final _MicroState state;
  final VoidCallback onTap;

  static const _amount = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30);
  static const _price = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final diamonds = diamondAmount(bundle.diamonds, denomination: bundle.subunitsPerDiamond, locale: locale);
    final p = bundle.price;
    final price = NumberFormat.simpleCurrency(
      locale: locale,
      name: p.currency,
      decimalDigits: p.amountMinor % 100 == 0 ? 0 : 2,
    ).format(p.amountMinor / 100);
    final disabled = state == _MicroState.disabled;
    final ready = state == _MicroState.ready;
    return Semantics(
      button: true,
      enabled: ready,
      label: '$diamonds, $price',
      hint: l.storeBundleLabel(diamonds, price),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ready ? onTap : null,
        child: Opacity(
          opacity: disabled ? 0.5 : 1,
          child: SizedBox(
            height: 72,
            child: Stack(
              children: [
                // `rect x+0.5 w-1 rx 16 stroke CBORDER`: White with a 1 px outline on the half-pixel line.
                const Positioned(
                  left: 0.5,
                  top: 0.5,
                  right: 0.5,
                  bottom: 0.5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.cardBorder, strokeAlign: BorderSide.strokeAlignCenter),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 16,
                  top: 24,
                  child: LucideIcon(LucideGlyph.gem, size: 24, color: AppColors.blue),
                ),
                Positioned(
                  left: 48,
                  right: 120,
                  top: 0,
                  child: BaselineBox(
                    baseline: 45,
                    style: _amount,
                    child: FText(diamonds, style: _amount, color: disabled ? AppColors.disabledText : AppColors.navy),
                  ),
                ),
                // The price pill ends at x 350 (16 from the card's right), 16 down, 40 high.
                Positioned(
                  right: 16,
                  top: 16,
                  height: 40,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: disabled ? AppColors.disabledButton : AppColors.blue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: state == _MicroState.purchasing
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(opacity: 0, child: FText(price, style: _price)),
                              const DilkiSpinner(color: AppColors.white, radius: 8),
                            ],
                          )
                        : BaselineBox(
                            baseline: 25,
                            style: _price,
                            child: FText(price, style: _price, color: AppColors.white, align: TextAlign.center),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
