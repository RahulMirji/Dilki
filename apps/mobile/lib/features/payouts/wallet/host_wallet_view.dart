import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 32 Host Earnings Wallet content, drawn from one state. The host shell (tab title, bottom
/// bar) sits around it.
class HostWalletView extends StatelessWidget {
  const HostWalletView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.onCommission,
    required this.onHistory,
    required this.onMethod,
    required this.onKyc,
    required this.onCashOut,
    required this.onRetry,
  });

  final HostWalletState state;
  final bool deviceOnline;
  final VoidCallback onCommission;
  final VoidCallback onHistory;
  final VoidCallback onMethod;
  final VoidCallback onKyc;
  final VoidCallback onCashOut;
  final VoidCallback onRetry;

  /// The bottom action sits 16 px above the floating bar.
  static const _actionGap = 16.0;

  /// The action area starts 40 px above the button (10 above a note). The content runs on
  /// behind it and the bar to the bottom edge; its end scrolls clear of the action area.
  static const _coverAbove = 40.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final inset = MediaQuery.paddingOf(context).bottom;
    final barTop = DilkiBottomNav.occupiedHeight(inset);
    final wallet = s is HostWalletLoaded ? s.wallet : null;
    if (wallet?.earningsCurrency != null) {
      final amount = NumberFormat.currency(symbol: '₹', decimalDigits: 2).format(wallet!.available / 100);
      return DilkiBackground(
        child: NavigationScrollFrame(
          header: DilkiTopBar(largeTitle: l.hostWalletTitle),
          body: NavigationScrollView(
            padding: EdgeInsets.fromLTRB(24, 24, 24, barTop + 24),
            child: KvCard(
              rows: [
                KvRow(l.hostEarningsApproved, amount, emphasis: true),
                KvRow(
                  l.hostEarningsPending,
                  NumberFormat.currency(symbol: '₹', decimalDigits: 2).format(wallet.pending / 100),
                ),
                KvRow(
                  l.hostWalletLifetime,
                  NumberFormat.currency(symbol: '₹', decimalDigits: 2).format(wallet.lifetimeEarned / 100),
                ),
              ],
            ),
          ),
        ),
      );
    }
    // Room at the content's end: up to 4 px above the action area, or 4 px above the bar.
    final endRoom = wallet == null ? barTop + 4 : barTop + _actionGap + 56 + _coverAbove + 4;
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(largeTitle: l.hostWalletTitle),
        body: ClipRect(
          child: NavigationScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(24, 12, 24, 16 + endRoom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!deviceOnline) ...[
                  PersistentBanner(message: l.hostWalletOffline, variant: BannerVariant.offline),
                  const SizedBox(height: 12),
                ],
                switch (s) {
                  HostWalletLoading() => Semantics(
                    label: l.hostWalletLoading,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Skeleton(height: 176, radius: 20),
                        SizedBox(height: 24),
                        Skeleton(height: 96, radius: 16),
                        SizedBox(height: 24),
                        Skeleton(height: 120, radius: 16),
                      ],
                    ),
                  ),
                  HostWalletFailed() => Padding(
                    padding: const EdgeInsets.only(top: 120),
                    child: EmptyState(
                      glyph: LucideGlyph.cloudOff,
                      title: l.hostWalletFailedTitle,
                      body: l.hostWalletFailedBody,
                      actionGap: 14,
                      actions: [
                        Center(
                          child: SizedBox(
                            width: 196,
                            child: DilkiButton(
                              label: l.hostWalletRetry,
                              kind: DilkiButtonKind.secondary,
                              onPressed: onRetry,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  HostWalletLoaded(:final wallet) => _Loaded(
                    wallet: wallet,
                    onCommission: onCommission,
                    onHistory: onHistory,
                    onMethod: onMethod,
                    onKyc: onKyc,
                  ),
                },
              ],
            ),
          ),
        ),
        overlays: [
          if (wallet != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: barTop + 4,
              child: _Action(wallet: wallet, enabled: deviceOnline, onCashOut: onCashOut, onAddMethod: onMethod),
            ),
        ],
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({
    required this.wallet,
    required this.onCommission,
    required this.onHistory,
    required this.onMethod,
    required this.onKyc,
  });

  final HostWallet wallet;
  final VoidCallback onCommission;
  final VoidCallback onHistory;
  final VoidCallback onMethod;
  final VoidCallback onKyc;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final method = wallet.payoutMethod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroCard(wallet: wallet),
        const SizedBox(height: 16),
        KvCard(
          rows: [
            KvRow(l.hostWalletLifetime, number.format(wallet.lifetimeEarned), gem: true),
            KvRow(
              l.hostWalletCommission,
              l.hostWalletPercent(wallet.commissionPercent),
              onTap: onCommission,
              labelTrailing: Semantics(
                label: l.hostWalletCommissionInfo,
                child: const Padding(
                  padding: EdgeInsets.only(top: 7),
                  child: LucideIcon(LucideGlyph.info, size: 18, color: AppColors.slate),
                ),
              ),
            ),
            KvRow(l.hostWalletPending, number.format(wallet.pending), gem: true),
          ],
        ),
        const SizedBox(height: 16),
        Glass(
          radius: 20,
          shadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MenuRow(label: l.hostWalletHistory, glyph: LucideGlyph.receipt, onTap: onHistory),
              _MenuRow(
                label: l.hostWalletMethod,
                glyph: LucideGlyph.landmark,
                value: method == null
                    ? l.hostWalletMethodAdd
                    : l.hostWalletMethodMasked(payoutTypeShort(l, method.type), method.last4),
                onTap: onMethod,
              ),
              _MenuRow(
                label: l.hostWalletKycRow,
                glyph: LucideGlyph.badgeCheck,
                value: switch (wallet.kycStatus) {
                  WalletKycStatus.verified => l.hostWalletKycValueVerified,
                  WalletKycStatus.pending => l.hostWalletKycValuePending,
                  WalletKycStatus.actionNeeded => l.hostWalletKycValueActionNeeded,
                },
                onTap: onKyc,
                last: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The short name of a payout method type, as the masked method shows it.
String payoutTypeShort(AppLocalizations l, PayoutMethodType type) => switch (type) {
  PayoutMethodType.upi => l.hostWalletTypeUpi,
  PayoutMethodType.bank => l.hostWalletTypeBank,
  PayoutMethodType.paypal => l.hostWalletTypePaypal,
  PayoutMethodType.localWallet => l.hostWalletTypeLocalWallet,
};

/// The Blue card (radius 20, 176 high): label, the White gem and the amount, the estimate, the KYC pill.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.wallet});

  final HostWallet wallet;

  static const _amount = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 38, letterSpacing: -0.6);
  static const _estimate = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final amount = NumberFormat.decimalPattern(locale).format(wallet.available);
    final fiat = wallet.fiatEstimate;
    final (pill, kind) = switch (wallet.kycStatus) {
      WalletKycStatus.verified => (l.hostWalletKycVerified, StatusPillKind.success),
      WalletKycStatus.pending => (l.hostWalletKycPending, StatusPillKind.review),
      WalletKycStatus.actionNeeded => (l.hostWalletKycActionNeeded, StatusPillKind.warning),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 176),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(20)),
      child: Stack(
        children: [
          // The circle keeps its distance from the card's right edge (centre x 316 of 342).
          Positioned(
            right: 342 - 316 - 80,
            top: 10 - 80,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BaselineBox(
                  baseline: 34,
                  style: AppText.label,
                  child: FText(l.hostWalletAvailable, style: AppText.label, color: AppColors.white),
                ),
                // The gem row starts 50 px from the top: 16 below the label's 34 px baseline.
                SizedBox(height: 50 - 34 - (AppText.label.lineHeight - AppText.label.baselineInLine)),
                Semantics(
                  label: l.hostWalletAvailableLabel(amount),
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LucideIcon(LucideGlyph.gem, size: 28, color: AppColors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: BaselineBox(
                          baseline: 25,
                          style: _amount,
                          child: FText(amount, style: _amount, color: AppColors.white, maxLines: 1),
                        ),
                      ),
                    ],
                  ),
                ),
                if (fiat != null)
                  // Baseline 25 px below the amount's; the amount row is its 38 px line.
                  BaselineBox(
                    baseline: 25 - (_amount.lineHeight - 25),
                    style: _estimate,
                    child: FText(
                      l.hostWalletEstimate(formatPayoutMoney(fiat, locale)),
                      style: _estimate,
                      color: AppColors.white,
                    ),
                  ),
                // The pill starts 126 px from the top: the estimate line ends at 107, the amount row at 88.
                SizedBox(height: fiat == null ? 126 - 88 : 126 - 107),
                StatusPill(label: pill, kind: kind, height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `menu_row()` with a trailing value: 56 high, the 24 px icon at 16, the 15/500 label at 52,
/// the 14/500 Slate value ending 44 px from the right, the chevron, a 1 px divider.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.label, required this.glyph, required this.onTap, this.value, this.last = false});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final String? value;
  final bool last;

  static final FStyle _value = AppText.caption.copyWith(size: 14, lineHeight: 20);

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: LucideIcon(glyph, color: AppColors.navy),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BaselineBox(
                        baseline: 33,
                        style: AppText.bodyMedium,
                        child: FText(label, style: AppText.bodyMedium),
                      ),
                    ),
                    if (value != null) ...[
                      const SizedBox(width: 8),
                      BaselineBox(
                        baseline: 33,
                        style: _value,
                        child: FText(value, style: _value, maxLines: 1),
                      ),
                    ],
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(top: 18),
                      child: LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
                    ),
                  ],
                ),
              ),
              if (!last)
                const Positioned(
                  left: 52,
                  right: 16,
                  bottom: 0,
                  height: 1,
                  child: ColoredBox(color: AppColors.cardBorder),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bottom action on the app background: the lock note when there is one, then the button.
class _Action extends StatelessWidget {
  const _Action({required this.wallet, required this.enabled, required this.onCashOut, required this.onAddMethod});

  final HostWallet wallet;
  final bool enabled;
  final VoidCallback onCashOut;
  final VoidCallback onAddMethod;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final action = walletActionOf(wallet);
    final note = switch (action) {
      WalletAction.kycLocked => l.hostWalletKycNote,
      WalletAction.belowMinimum => l.hostWalletMinimumNote(
        NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(wallet.minWithdrawal),
      ),
      WalletAction.addMethod || WalletAction.cashOut => null,
    };
    final button = action == WalletAction.addMethod
        ? DilkiButton(label: l.hostWalletAddMethod, onPressed: enabled ? onAddMethod : null)
        : DilkiButton(
            label: l.hostWalletCashOut,
            onPressed: enabled && action == WalletAction.cashOut ? onCashOut : null,
          );
    return Padding(
      padding: EdgeInsets.fromLTRB(24, note == null ? HostWalletView._coverAbove : 10, 24, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null) ...[
            Semantics(
              liveRegion: true,
              child: FText(note, style: AppText.notice, align: TextAlign.center),
            ),
            const SizedBox(height: 11),
          ],
          button,
        ],
      ),
    );
  }
}

/// The "How earnings work" sheet: what the commission takes from an example spend.
class CommissionSheet extends StatelessWidget {
  const CommissionSheet({super.key, required this.commissionPercent});

  final int commissionPercent;

  /// The example spend the sheet works through (explanatory, not account data).
  static const exampleSpend = 1000;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final fee = exampleSpend * commissionPercent ~/ 100;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 16, (bottom == 0 ? 34 : bottom) + 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.hostWalletSheetTitle, style: AppText.h3)),
            const SizedBox(height: 8),
            // The frame wraps this paragraph 8 px into the right margin (the generator measures text narrower).
            FText(l.hostWalletSheetBody(100 - commissionPercent, commissionPercent), style: AppText.body),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: KvCard(
                rowHeight: 30,
                rows: [
                  KvRow(l.hostWalletSheetSpends, number.format(exampleSpend), gem: true),
                  KvRow(
                    l.hostWalletSheetCommission(commissionPercent),
                    l.hostWalletSheetMinus(number.format(fee)),
                    gem: true,
                  ),
                  KvRow(
                    l.hostWalletSheetEarn,
                    number.format(exampleSpend - fee),
                    emphasis: true,
                    valueColor: AppColors.success,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
