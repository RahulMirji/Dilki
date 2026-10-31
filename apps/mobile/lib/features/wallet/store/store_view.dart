import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/features/wallet/store/store_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/empty_state.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart';

/// 30 Recharge Store content, drawn from one state. As the Wallet tab root it sits in the app
/// shell (tab title, bottom bar); pushed from another screen it has a back button instead.
class StoreView extends StatelessWidget {
  const StoreView({
    super.key,
    required this.state,
    required this.pushed,
    required this.deviceOnline,
    this.knownBalance,
    required this.onBack,
    required this.onHistory,
    required this.onBundle,
    required this.onRetry,
  });

  final StoreState state;
  final bool pushed;
  final bool deviceOnline;

  /// The balance from the app shell summary, shown when the store itself failed to load.
  final int? knownBalance;
  final VoidCallback onBack;
  final VoidCallback onHistory;
  final ValueChanged<StoreBundle> onBundle;
  final VoidCallback onRetry;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final purchasing = s is StoreLoaded && s.purchasing != null;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            child: ClipRect(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                // Tab root: content stops 24 px above the bar (746); pushed: 24 px above the home inset.
                padding: EdgeInsets.fromLTRB(24, 12, 24, pushed ? 24 + bottomInset : 122),
                child: _Content(
                  state: s,
                  deviceOnline: deviceOnline,
                  knownBalance: knownBalance,
                  onHistory: onHistory,
                  onBundle: onBundle,
                  onRetry: onRetry,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: pushed
                ? FrnduTopBar(
                    title: l.storePushedTitle,
                    leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                  )
                : FrnduTopBar(largeTitle: l.storeTabTitle),
          ),
          if (purchasing)
            Positioned(
              left: 24,
              right: 24,
              // Above the bar on the tab root (bar top 746 - 24 - 56), above the home inset when pushed.
              bottom: pushed ? 844 - 738 - 48 : 844 - 722 + 8,
              child: Semantics(
                liveRegion: true,
                child: FrnduToast(message: l.storeProcessing, glyph: LucideGlyph.clock),
              ),
            ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.deviceOnline,
    required this.knownBalance,
    required this.onHistory,
    required this.onBundle,
    required this.onRetry,
  });

  final StoreState state;
  final bool deviceOnline;
  final int? knownBalance;
  final VoidCallback onHistory;
  final ValueChanged<StoreBundle> onBundle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final knownBalance = this.knownBalance;
    final catalog = s is StoreLoaded ? s.catalog : null;
    return Column(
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
        switch (s) {
          StoreLoading() => Semantics(label: l.storeLoading, child: const Skeleton(height: 112, radius: 20)),
          StoreFailed() when knownBalance != null => _BalanceCard(balance: knownBalance, onHistory: onHistory),
          // No balance known yet (the shell summary has not loaded either).
          StoreFailed() => const SizedBox(height: 112),
          StoreLoaded(:final catalog) => _BalanceCard(balance: catalog.balance, onHistory: onHistory),
        },
        const SizedBox(height: 24),
        SizedBox(
          height: 26,
          child: BaselineBox(
            baseline: 19,
            style: AppText.h4,
            child: Semantics(header: true, child: FText(l.storeChooseBundle, style: AppText.h4)),
          ),
        ),
        const SizedBox(height: 12),
        switch (s) {
          StoreLoading() => const _BundleGrid.loading(),
          StoreFailed() => Padding(
            padding: const EdgeInsets.only(top: 70),
            child: EmptyState(
              glyph: LucideGlyph.cloudOff,
              title: l.storeFailedTitle,
              body: l.storeFailedBody,
              actionGap: 14,
              actions: [
                Center(
                  child: SizedBox(
                    width: 196,
                    child: FrnduButton(label: l.storeRetry, kind: FrnduButtonKind.secondary, onPressed: onRetry),
                  ),
                ),
              ],
            ),
          ),
          StoreLoaded(:final catalog, :final purchasing) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BundleGrid(bundles: catalog.bundles, purchasing: purchasing, enabled: deviceOnline, onBundle: onBundle),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 300,
                  child: FText(l.storeSecurityNotice, style: AppText.notice, align: TextAlign.center),
                ),
              ),
            ],
          ),
        },
      ],
    );
  }
}

/// The Blue balance card (112 high, radius 20): label, a White gem and the balance, the History chip.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.onHistory});

  final int balance;
  final VoidCallback onHistory;

  static const _amount = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 38, letterSpacing: -0.6);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final format = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    return Container(
      height: 112,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(20)),
      child: Stack(
        children: [
          // The circle (centre x 340 of the frame, 26 px in from the card's right edge) and the
          // History pill (x 232..350, 16 px in) keep to the right edge on any width.
          Positioned(
            right: 24 + 2 - 70,
            top: 10 - 70,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 0,
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 50,
                    child: BaselineBox(
                      baseline: 34,
                      style: AppText.label,
                      child: FText(l.storeBalanceLabel, style: AppText.label, color: AppColors.white),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LucideIcon(LucideGlyph.gem, size: 28, color: AppColors.white),
                      const SizedBox(width: 8),
                      BaselineBox(
                        baseline: 25,
                        style: _amount,
                        child: FText(format.format(balance), style: _amount, color: AppColors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 342 - 208 - 118,
            top: 64,
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onHistory,
                child: Container(
                  height: 32,
                  width: 118,
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 7),
                        child: LucideIcon(LucideGlyph.receipt, size: 18, color: AppColors.blue),
                      ),
                      const SizedBox(width: 6),
                      BaselineBox(
                        baseline: 21,
                        style: _chip,
                        child: FText(l.storeHistory, style: _chip, color: AppColors.blue),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _chip = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18);
}

/// Bundles two per row: 165 x 132 cards, 12 px apart across, 12 px between rows.
class _BundleGrid extends StatelessWidget {
  const _BundleGrid({required this.bundles, required this.purchasing, required this.enabled, required this.onBundle})
    : loading = false;

  const _BundleGrid.loading() : bundles = const [], purchasing = null, enabled = false, onBundle = null, loading = true;

  final List<StoreBundle> bundles;
  final String? purchasing;
  final bool enabled;
  final ValueChanged<StoreBundle>? onBundle;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final cells = loading
        ? List<Widget>.generate(4, (_) => const Skeleton(height: 132, radius: 16))
        : [
            for (final b in bundles)
              _BundleCard(
                bundle: b,
                state: purchasing == b.id
                    ? _CardState.processing
                    : (purchasing != null || !enabled)
                    ? _CardState.dimmed
                    : _CardState.ready,
                onTap: () => onBundle?.call(b),
              ),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cells.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cells[i]),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < cells.length ? cells[i + 1] : const SizedBox()),
            ],
          ),
        ],
      ],
    );
  }
}

enum _CardState { ready, processing, dimmed }

class _BundleCard extends StatelessWidget {
  const _BundleCard({required this.bundle, required this.state, required this.onTap});

  final StoreBundle bundle;
  final _CardState state;
  final VoidCallback onTap;

  static const _amount = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30, letterSpacing: -0.3);
  static const _price = FStyle(size: 15, weight: FontWeight.w700, lineHeight: 22);
  static const _badge = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);
  static const _vip = FStyle(size: 11, weight: FontWeight.w700, lineHeight: 14);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final diamonds = NumberFormat.decimalPattern(locale).format(bundle.diamonds);
    final price = NumberFormat.simpleCurrency(
      locale: locale,
      name: bundle.price.currency,
      decimalDigits: 0,
    ).format(bundle.price.amountMinor / 100);
    final ready = state == _CardState.ready;
    final dimmed = state == _CardState.dimmed;
    final card = SizedBox(
      height: 132,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: bundle.vip
                ? CustomPaint(painter: _OutlinedGlassPainter(color: AppColors.coral, width: 1.5))
                : const Glass(radius: 20),
          ),
          if (bundle.vip)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 60,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      left: 0,
                      top: 4,
                      child: LucideIcon(LucideGlyph.crown, size: 16, color: AppColors.white),
                    ),
                    Positioned(
                      left: 20,
                      top: 0,
                      child: BaselineBox(
                        baseline: 17,
                        style: _vip,
                        child: FText(l.storeVip, style: _vip, color: AppColors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            top: 0,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 18),
                        child: LucideIcon(LucideGlyph.gem, size: 24, color: AppColors.blue),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: BaselineBox(
                          baseline: 39,
                          style: _amount,
                          child: FText(diamonds, style: _amount, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 32,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: bundle.bonusPercent > 0
                        ? Container(
                            height: 22,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: AppColors.coralTint,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: BaselineBox(
                              baseline: 15,
                              style: _badge,
                              child: FText(
                                l.storeBonusPercent(bundle.bonusPercent),
                                style: _badge,
                                color: AppColors.coral,
                              ),
                            ),
                          )
                        : BaselineBox(
                            baseline: 15,
                            style: AppText.caption,
                            child: FText(l.storeStarter, style: AppText.caption),
                          ),
                  ),
                ),
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: dimmed ? AppColors.disabledButton : AppColors.blue,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: state == _CardState.processing
                      ? const Center(child: FrnduSpinner(color: AppColors.white, radius: 8))
                      : BaselineBox(
                          baseline: 23,
                          style: _price,
                          child: FText(price, style: _price, color: AppColors.white, align: TextAlign.center),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      enabled: ready,
      label: l.storeBundleLabel(diamonds, price),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ready ? onTap : null,
        child: Opacity(opacity: dimmed ? 0.5 : 1, child: card),
      ),
    );
  }
}

/// `card(..., stroke=CORAL, sw=1.5)`: the frosted card with a colored outline (the VIP bundle).
class _OutlinedGlassPainter extends CustomPainter {
  const _OutlinedGlassPainter({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    const GlassPainter(radius: 20).paint(canvas, size);
    final rrect = svgRRect(Offset.zero & size, 20).deflate(width / 2);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_OutlinedGlassPainter old) => old.color != color || old.width != width;
}
