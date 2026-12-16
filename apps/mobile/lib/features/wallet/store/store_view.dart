import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/wallet_colors.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/wallet_background.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/diamond_icon.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 30 Recharge Store. Exact catalog values and checkout behavior share the same
/// responsive wallet design for the tab root and pushed recharge entry points.
class StoreView extends StatelessWidget {
  const StoreView({
    super.key,
    required this.state,
    required this.pushed,
    required this.deviceOnline,
    this.knownBalance,
    this.knownDenomination = 1,
    required this.onBack,
    required this.onHistory,
    required this.onBundle,
    required this.onRetry,
    this.onResume,
  });

  final StoreState state;
  final bool pushed;
  final bool deviceOnline;

  /// Last canonical shell balance, used only when the catalog cannot load.
  final int? knownBalance;
  final int knownDenomination;
  final VoidCallback onBack;
  final VoidCallback onHistory;
  final ValueChanged<StoreBundle> onBundle;
  final VoidCallback onRetry;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final catalog = state is StoreLoaded ? (state as StoreLoaded).catalog : null;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return WalletBackground(
      child: NavigationScrollFrame(
        header: _WalletHeader(onBack: onBack, onHistory: onHistory),
        body: NavigationScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            12.5,
            0,
            11,
            24 + DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!deviceOnline) ...[
                PersistentBanner(message: l.storeOffline, variant: BannerVariant.offline),
                const SizedBox(height: 12),
              ],
              if (catalog != null && catalog.balance < 0) ...[
                PersistentBanner(message: l.storeNegativeBalance, variant: BannerVariant.warning),
                const SizedBox(height: 12),
              ],
              if (state is! StoreLoading || knownBalance != null)
                _BalanceCard(
                  balance: catalog?.balance ?? knownBalance,
                  denomination: catalog?.subunitsPerDiamond ?? knownDenomination,
                  exactBalance: catalog != null && catalog.wholeDiamondBilling,
                )
              else
                Semantics(label: l.storeLoading, child: const Skeleton(height: 118, radius: 24)),
              const SizedBox(height: 17),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  header: true,
                  child: FText(
                    l.storeAddDiamonds,
                    style: const FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30),
                    color: WalletColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              switch (state) {
                StoreLoading() => const _BundleGrid.loading(),
                StoreFailed() => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: EmptyState(
                    glyph: LucideGlyph.cloudOff,
                    title: l.storeFailedTitle,
                    body: l.storeFailedBody,
                    actions: [DilkiButton(label: l.storeRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry)],
                  ),
                ),
                StoreLoaded(:final catalog, :final purchasing) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BundleGrid(
                      bundles: catalog.bundles.take(9).toList(),
                      purchasing: purchasing,
                      enabled: deviceOnline,
                      onBundle: onBundle,
                    ),
                    if (catalog.bundles.length > 9) ...[
                      const SizedBox(height: 20),
                      FText(l.storeMoreBundles, style: AppText.h4),
                      const SizedBox(height: 12),
                      _BundleGrid(
                        bundles: catalog.bundles.skip(9).toList(),
                        purchasing: purchasing,
                        enabled: deviceOnline,
                        onBundle: onBundle,
                        indexOffset: 9,
                      ),
                    ],
                    const SizedBox(height: 18),
                    FText(l.storeSecurityNotice, style: AppText.notice, align: TextAlign.center),
                    if (_exchangePrice(catalog, locale) case final String price) ...[
                      const SizedBox(height: 22),
                      Center(
                        child: _ExchangeCard(key: const ValueKey('wallet-exchange'), price: price),
                      ),
                    ],
                    const SizedBox(height: 13),
                    _LearnMoreDiamonds(
                      onTap: () => _showDiamondInfo(context, wholeDiamondBilling: catalog.wholeDiamondBilling),
                    ),
                  ],
                ),
              },
            ],
          ),
        ),
      ),
    );
  }

  /// Show one exchange value only while every package agrees. Future discounts or
  /// bonuses must not silently turn a package-specific rate into a global promise.
  static String? _exchangePrice(StoreCatalog catalog, String locale) {
    if (catalog.bundles.isEmpty) return null;
    final first = catalog.bundles.first;
    if (first.diamonds <= 0 || first.price.amountMinor <= 0 || first.price.currency != 'INR') return null;
    for (final bundle in catalog.bundles) {
      final rateDelta =
          (BigInt.from(bundle.price.amountMinor) * BigInt.from(first.diamonds) -
                  BigInt.from(first.price.amountMinor) * BigInt.from(bundle.diamonds))
              .abs();
      final referenceRate = BigInt.from(first.price.amountMinor) * BigInt.from(bundle.diamonds);
      if (bundle.price.currency != first.price.currency ||
          bundle.subunitsPerDiamond != first.subunitsPerDiamond ||
          rateDelta * BigInt.from(1000) > referenceRate) {
        return null;
      }
    }
    return NumberFormat.simpleCurrency(locale: locale, name: first.price.currency, decimalDigits: 2)
        .format(first.price.amountMinor * first.subunitsPerDiamond / first.diamonds / 100)
        .replaceFirst(RegExp(r'([.,]00)$'), '');
  }
}

class _WalletHeader extends StatelessWidget {
  const _WalletHeader({required this.onBack, required this.onHistory});
  final VoidCallback onBack;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: DilkiTopBar.height + (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 2) * 28,
    child: Stack(
      children: [
        Positioned(
          left: 12,
          top: 4,
          child: TopBarButton(
            glyph: LucideGlyph.arrowLeft,
            onTap: onBack,
            semanticLabel: AppLocalizations.of(context).back,
          ),
        ),
        Positioned(
          left: 76,
          right: 112,
          top: 12,
          child: Semantics(
            header: true,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: FText(
                  AppLocalizations.of(context).storeTabTitle,
                  style: const FStyle(size: 24, weight: FontWeight.w700, lineHeight: 32),
                  color: WalletColors.ink,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: Semantics(
            key: const ValueKey('wallet-history'),
            button: true,
            label: AppLocalizations.of(context).storeHistory,
            child: GestureDetector(
              onTap: onHistory,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 32,
                constraints: const BoxConstraints(maxWidth: 100),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.white.withValues(alpha: 0.95)),
                  boxShadow: [
                    BoxShadow(
                      color: WalletColors.ink.withValues(alpha: 0.035),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FText(
                        AppLocalizations.of(context).storeHistory,
                        style: const FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16),
                        color: WalletColors.link,
                      ),
                      const SizedBox(width: 5),
                      const LucideIcon(LucideGlyph.receipt, size: 14, color: WalletColors.link),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _WalletSurface extends StatelessWidget {
  const _WalletSurface({required this.child, this.highlight = false, this.radius = 17, this.opaque = false});
  final Widget child;
  final bool highlight;
  final bool opaque;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: highlight
            ? [WalletColors.lavender.withValues(alpha: 0.94), AppColors.white.withValues(alpha: 0.85)]
            : [
                AppColors.white.withValues(alpha: opaque ? 0.98 : 0.9),
                AppColors.white.withValues(alpha: opaque ? 0.92 : 0.62),
              ],
      ),
      border: Border.all(
        color: highlight ? WalletColors.button.withValues(alpha: 0.72) : AppColors.white.withValues(alpha: 0.95),
        width: 0.9,
      ),
      boxShadow: [
        BoxShadow(color: WalletColors.ink.withValues(alpha: 0.055), blurRadius: 14, offset: const Offset(0, 5)),
      ],
    ),
    child: child,
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.denomination, this.exactBalance = false});
  final int? balance;
  final int denomination;
  final bool exactBalance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String format(int value) => exactBalance
        ? (NumberFormat.decimalPattern(
            Localizations.localeOf(context).toLanguageTag(),
          )..maximumFractionDigits = 2).format(value / denomination)
        : roundedDiamondAmount(
            value,
            denomination: denomination,
            locale: Localizations.localeOf(context).toLanguageTag(),
          );
    Widget amountText(FStyle style, {Key? key}) => balance == null
        ? FText(l.dashMetricUnavailable, key: key, style: style, color: WalletColors.ink)
        : CountedValue(
            value: balance!,
            scope: (denomination, exactBalance),
            format: format,
            builder: (text) => FText(text, key: key, style: style, color: WalletColors.ink),
          );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (scale > 1.25) {
      return _WalletSurface(
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FText(l.storeBalanceLabel, style: AppText.label, color: WalletColors.muted),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const DiamondIcon(size: 33),
                  FittedBox(fit: BoxFit.scaleDown, child: amountText(AppText.h2)),
                  FText(l.storeDiamonds, style: AppText.label, color: WalletColors.ink),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return _WalletSurface(
      radius: 18,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 100.2 + (scale - 1).clamp(0, 2) * 36,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(child: Image.asset(DiamondArt.balanceCrystals, fit: BoxFit.fill)),
              ),
              Positioned(
                left: 23,
                top: 14,
                right: 140,
                child: FText(
                  l.storeBalanceLabel,
                  style: const FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18),
                  color: WalletColors.muted,
                  maxLines: 2,
                ),
              ),
              Positioned(
                left: 15.5,
                top: 43 + (scale - 1).clamp(0, 2) * 18,
                right: 132,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const DiamondIcon(key: ValueKey('wallet-balance-diamond'), size: 40),
                        const SizedBox(width: 3),
                        amountText(
                          const FStyle(size: 30, weight: FontWeight.w700, lineHeight: 36),
                          key: const ValueKey('wallet-balance-amount'),
                        ),
                        const SizedBox(width: 5),
                        FText(
                          l.storeDiamonds,
                          key: const ValueKey('wallet-balance-unit'),
                          style: const FStyle(size: 16, weight: FontWeight.w600, lineHeight: 22),
                          color: WalletColors.ink,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BundleGrid extends StatelessWidget {
  const _BundleGrid({
    required this.bundles,
    required this.purchasing,
    required this.enabled,
    required this.onBundle,
    this.indexOffset = 0,
  }) : loading = false;
  const _BundleGrid.loading()
    : bundles = const [],
      purchasing = null,
      enabled = false,
      onBundle = null,
      loading = true,
      indexOffset = 0;
  final List<StoreBundle> bundles;
  final String? purchasing;
  final bool enabled;
  final ValueChanged<StoreBundle>? onBundle;
  final bool loading;
  final int indexOffset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final columns = constraints.maxWidth < 300 || scale > 1.25 ? 2 : 3;
      final count = loading ? 6 : bundles.length;
      final height = 142.0 + (scale - 1).clamp(0, 2) * 62 + (bundles.any((b) => b.bonusPercent > 0) ? 18 : 0);
      return Column(
        children: [
          for (var row = 0; row < count; row += columns) ...[
            if (row > 0) const SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.zero,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) const SizedBox(width: 8),
                    Expanded(
                      child: row + column >= count
                          ? const SizedBox()
                          : loading
                          ? Skeleton(height: height, radius: 17)
                          : _BundleCard(
                              bundle: bundles[row + column],
                              index: indexOffset + row + column,
                              height: columns == 3 && indexOffset + row + column < 9
                                  ? [138.0, 140.0, 136.0][(indexOffset + row + column) ~/ 3] + height - 142
                                  : height + (row ~/ columns).clamp(0, 2),
                              recommended: indexOffset + row + column == 4,
                              purchasing: purchasing == bundles[row + column].id,
                              dimmed: purchasing != null && purchasing != bundles[row + column].id || !enabled,
                              onTap: purchasing == null && enabled ? () => onBundle?.call(bundles[row + column]) : null,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _BundleCard extends StatelessWidget {
  const _BundleCard({
    required this.bundle,
    required this.index,
    required this.height,
    required this.recommended,
    required this.purchasing,
    required this.dimmed,
    required this.onTap,
  });
  final StoreBundle bundle;
  final int index;
  final double height;
  final bool recommended;
  final bool purchasing;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final diamonds = roundedDiamondAmount(bundle.diamonds, denomination: bundle.subunitsPerDiamond, locale: locale);
    final price = NumberFormat.simpleCurrency(
      locale: locale,
      name: bundle.price.currency,
      decimalDigits: bundle.price.amountMinor % 100 == 0 ? 0 : 2,
    ).format(bundle.price.amountMinor / 100);
    final row = index < 9 ? index ~/ 3 : 0;
    final amountTop = [60.0, 64.0, 61.0][row];
    final captionTop = amountTop + 21 * scale;
    return Semantics(
      key: ValueKey('wallet-bundle-${bundle.id}'),
      button: true,
      enabled: onTap != null,
      label: l.storeBundleLabel(diamonds, price),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.48 : 1,
          child: SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: _WalletSurface(
                    highlight: recommended || bundle.vip,
                    opaque: true,
                    radius: 17,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: _BundleArt.topFor(index),
                          child: Center(child: _BundleArt(index: index)),
                        ),
                        Positioned(
                          left: 9,
                          right: 9,
                          top: amountTop,
                          height: 26 * scale,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: FText(
                              diamonds,
                              style: const FStyle(size: 21, weight: FontWeight.w700, lineHeight: 26),
                              color: WalletColors.ink,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 4,
                          right: 4,
                          top: captionTop,
                          child: FText(
                            l.storeDiamonds,
                            style: const FStyle(size: 10.5, weight: FontWeight.w500, lineHeight: 14),
                            color: WalletColors.muted,
                            align: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (bundle.bonusPercent > 0)
                          Positioned(
                            left: 4,
                            right: 4,
                            top: captionTop + 16 * scale,
                            child: FText(
                              l.storeBonusPercent(bundle.bonusPercent),
                              style: AppText.caption,
                              color: AppColors.blue,
                              align: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 11.5,
                          child: Container(
                            height: 26 + (scale - 1).clamp(0, 2) * 16,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(colors: [WalletColors.popular, WalletColors.popularEnd]),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.blue.withValues(alpha: 0.14),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: purchasing
                                ? const Center(child: DilkiSpinner(color: AppColors.white, radius: 8))
                                : Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 5),
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: FText(
                                          price,
                                          style: const FStyle(size: 13, weight: FontWeight.w700, lineHeight: 18),
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (recommended || bundle.vip)
                  Positioned(
                    top: -5,
                    left: 23,
                    right: 23,
                    child: Container(
                      height: 19,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(color: WalletColors.popular, borderRadius: BorderRadius.circular(14)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            const LucideIcon(LucideGlyph.crown, size: 10, color: AppColors.white),
                            const SizedBox(width: 3),
                            FText(
                              bundle.vip ? l.storeVip : l.storePopular,
                              style: const FStyle(size: 10, weight: FontWeight.w600, lineHeight: 14),
                              color: AppColors.white,
                            ),
                          ],
                        ),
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

/// Source-crop dimensions and positions normalized by the reference's 857/390 scale.
class _BundleArt extends StatelessWidget {
  const _BundleArt({required this.index});
  final int index;
  static const _sizes = [
    Size(108, 107),
    Size(139, 112),
    Size(151, 116),
    Size(151, 125),
    Size(182, 96),
    Size(151, 132),
    Size(157, 125),
    Size(153, 128),
    Size(170, 128),
  ];
  static const _tops = [11.5, 9.7, 8.3, 7.1, 18.9, 4.8, 5.9, 4.6, 6.4];
  static double topFor(int index) => _tops[index.clamp(0, 8)];
  @override
  Widget build(BuildContext context) {
    final i = index.clamp(0, 8);
    return Image.asset(
      DiamondArt.bundles[i],
      width: _sizes[i].width * 390 / 857,
      height: _sizes[i].height * 390 / 857,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }
}

class _ExchangeCard extends StatelessWidget {
  const _ExchangeCard({super.key, required this.price});
  final String price;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _WalletSurface(
        radius: 24,
        child: Container(
          width: 130.2,
          height: 36.2,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [WalletColors.lavender.withValues(alpha: 0.8), WalletColors.lavender.withValues(alpha: 0.65)],
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FText(
                    '1',
                    style: const FStyle(size: 18, weight: FontWeight.w700, lineHeight: 22),
                    color: WalletColors.ink,
                  ),
                  const SizedBox(width: 3),
                  const DiamondIcon(size: 29),
                  const SizedBox(width: 3),
                  FText(
                    '= $price',
                    style: const FStyle(size: 18, weight: FontWeight.w700, lineHeight: 22),
                    color: WalletColors.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const Positioned(
        right: 0,
        top: -6,
        child: CustomPaint(size: Size(22, 24), painter: _ExchangeSparks()),
      ),
    ],
  );
}

class _LearnMoreDiamonds extends StatelessWidget {
  const _LearnMoreDiamonds({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = l.storeLearnMoreDiamonds;
    const style = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18);
    return Semantics(
      key: const ValueKey('wallet-learn-more'),
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LucideIcon(LucideGlyph.info, size: 16, color: WalletColors.link),
                const SizedBox(width: 8),
                Flexible(
                  child: FText.rich(
                    TextSpan(
                      text: label,
                      style: style.textStyle(
                        color: WalletColors.link,
                        text: label,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    style: style,
                    color: WalletColors.link,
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

Future<void> _showDiamondInfo(BuildContext context, {bool wholeDiamondBilling = false}) =>
    showDilkiSheet<void>(context, builder: (_) => _DiamondInfoSheet(wholeDiamondBilling: wholeDiamondBilling));

class _DiamondInfoSheet extends StatelessWidget {
  const _DiamondInfoSheet({this.wholeDiamondBilling = false});
  final bool wholeDiamondBilling;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiSheet(
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 28, 24, 24 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FText(l.storeDiamondInfoTitle, style: AppText.h3, color: WalletColors.ink),
                    ),
                    Semantics(
                      button: true,
                      label: l.storeInfoClose,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox.square(
                          dimension: 40,
                          child: Center(child: LucideIcon(LucideGlyph.x, size: 18, color: WalletColors.muted)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FText(l.storeDiamondInfoBody, style: AppText.body, color: WalletColors.muted),
                const SizedBox(height: 12),
                FText(
                  wholeDiamondBilling ? l.storeWholeDiamondPolicy : l.storeDiamondRounding,
                  style: AppText.body,
                  color: WalletColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExchangeSparks extends CustomPainter {
  const _ExchangeSparks();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WalletColors.button
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(2, 8), const Offset(5, 0), paint);
    canvas.drawLine(const Offset(10, 13), const Offset(16, 7), paint);
    canvas.drawLine(const Offset(13, 21), const Offset(21, 20), paint);
  }

  @override
  bool shouldRepaint(_ExchangeSparks oldDelegate) => false;
}
