import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/host_earnings_colors.dart';
import 'package:dilki_mobile/features/payouts/data/host_earnings_repository.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_background.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/host_earnings_art.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _ink = HostEarningsColors.ink, _muted = HostEarningsColors.muted, _blue = HostEarningsColors.blue;
const _label = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 18);
const _small = FStyle(size: 12.2, weight: FontWeight.w400, lineHeight: 17);
const _amount = FStyle(size: 21, weight: FontWeight.w700, lineHeight: 24, letterSpacing: -.4);

String earningsPeriodLabel(AppLocalizations l, EarningsPeriod period) => switch (period) {
  EarningsPeriod.today => l.callHistoryToday,
  EarningsPeriod.yesterday => l.callHistoryYesterday,
  EarningsPeriod.week => l.hostEarningsLast7,
  EarningsPeriod.month => l.hostEarningsLast30,
  EarningsPeriod.quarter => l.hostEarningsLast90,
  EarningsPeriod.year => l.hostEarningsLastYear,
};

class HostEarningsView extends StatelessWidget {
  const HostEarningsView({
    super.key,
    required this.state,
    required this.wallet,
    required this.onKyc,
    required this.onMethod,
    required this.onWithdraw,
    required this.onHistory,
    required this.onLanguage,
    required this.deviceOnline,
    required this.onBack,
    required this.onPeriod,
    required this.onRefresh,
    required this.onMore,
    this.avatar,
    this.name,
    this.imageForEntry,
  });
  final HostEarningsState state;
  final HostWallet wallet;
  final VoidCallback onKyc, onMethod, onWithdraw, onHistory, onLanguage;
  final ImageProvider? avatar;
  final String? name;
  final ImageProvider? Function(HostEarning)? imageForEntry;
  final bool deviceOnline;
  final VoidCallback onBack, onMore;
  final ValueChanged<EarningsPeriod> onPeriod;
  final Future<void> Function() onRefresh;

  Future<void> _filter(BuildContext context) async {
    final selected = await showDilkiSheet<EarningsPeriod>(
      context,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return DilkiSheet(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FText(l.hostEarningsFilterTitle, style: AppText.h3),
                  const SizedBox(height: 12),
                  for (final period in EarningsPeriod.values)
                    Semantics(
                      button: true,
                      selected: period == state.period,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(period),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Row(
                            children: [
                              Expanded(child: FText(earningsPeriodLabel(l, period), style: AppText.bodyMedium)),
                              if (period == state.period)
                                const LucideIcon(LucideGlyph.checkCircle, size: 21, color: _blue),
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
      },
    );
    if (selected != null && selected != state.period) onPeriod(selected);
  }

  void _lifetime(BuildContext context) {
    final l = AppLocalizations.of(context);
    unawaited(
      showDilkiSheet<void>(
        context,
        builder: (_) => DilkiSheet(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FText(l.hostWalletLifetime, style: AppText.h3),
                  const SizedBox(height: 12),
                  FText(l.hostEarningsLifetimeInfo, style: AppText.body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), report = state.report;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(int amount) =>
        NumberFormat.simpleCurrency(locale: locale, name: 'INR', decimalDigits: 2).format(amount / 100);
    return HostEarningsBackground(
      child: Material(
        type: MaterialType.transparency,
        child: NavigationScrollFrame(
          initialHeaderHeight: 48,
          header: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
                  const SizedBox(width: 11),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: FText(
                        l.hostWalletTitle,
                        style: const FStyle(size: 24, weight: FontWeight.w700, lineHeight: 32, letterSpacing: -.5),
                        color: _ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .46),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: LanguagePill(
                        label: l.languageNativeName,
                        onTap: onLanguage,
                        semanticLabel: l.changeLanguage,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: PullToRefreshListener(
            onRefresh: onRefresh,
            onNearEnd: onMore,
            child: NavigationScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                17,
                18,
                17,
                DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AvailableBalance(
                    wallet: wallet,
                    avatar: avatar,
                    name: name,
                    online: deviceOnline,
                    onKyc: onKyc,
                    onWithdraw: onWithdraw,
                  ),
                  const SizedBox(height: 12),
                  _SetupStatus(wallet: wallet, onKyc: onKyc, onMethod: onMethod),
                  const SizedBox(height: 12),
                  if (!deviceOnline) ...[
                    PersistentBanner(message: l.hostWalletOffline, variant: BannerVariant.offline),
                    const SizedBox(height: 12),
                  ],
                  if (report == null && state.loading) ...[
                    const Skeleton(height: 152, radius: 24),
                    const SizedBox(height: 15),
                    const Skeleton(height: 134, radius: 24),
                    const SizedBox(height: 28),
                    const Skeleton(height: 170, radius: 24),
                  ] else if (report == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 72),
                      child: EmptyState(
                        glyph: LucideGlyph.cloudOff,
                        title: l.hostWalletFailedTitle,
                        body: l.hostWalletFailedBody,
                        actions: [DilkiButton(label: l.hostWalletRetry, onPressed: onRefresh)],
                      ),
                    )
                  else ...[
                    if (state.failure != null) ...[
                      PersistentBanner(message: l.hostEarningsRefreshFailed, variant: BannerVariant.warning),
                      const SizedBox(height: 12),
                    ],
                    _Summary(
                      total: report.totals.total,
                      lifetime: wallet.lifetimeEarned,
                      format: money,
                      scope: state.period,
                      heading: state.period == EarningsPeriod.today ? l.hostEarningsToday : l.hostEarningsPeriodTotal,
                      filter: _PeriodFilter(label: earningsPeriodLabel(l, state.period), onTap: () => _filter(context)),
                      loading: state.loading,
                      onLifetime: () => _lifetime(context),
                    ),
                    const SizedBox(height: 15),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth < 310 || MediaQuery.textScalerOf(context).scale(1) > 1.25
                            ? 2
                            : 3;
                        final cards = [
                          _Breakdown(
                            glyph: LucideGlyph.phone,
                            label: l.hostEarningsVoice,
                            amount: money(report.totals.voice),
                            detail: _duration(report.totals.voiceSeconds),
                          ),
                          _Breakdown(
                            glyph: LucideGlyph.video,
                            label: l.hostEarningsVideo,
                            amount: money(report.totals.video),
                            detail: _duration(report.totals.videoSeconds),
                          ),
                          _Breakdown(
                            glyph: LucideGlyph.messageCircle,
                            label: l.hostEarningsMessages,
                            amount: money(report.totals.messages),
                            detail: l.hostEarningsPaidCount(report.totals.messageCount),
                            message: true,
                          ),
                        ];
                        return Column(
                          children: [
                            for (var row = 0; row < cards.length; row += columns) ...[
                              if (row > 0) const SizedBox(height: 10),
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var column = 0; column < columns; column++) ...[
                                      if (column > 0) const SizedBox(width: 10),
                                      Expanded(
                                        child: row + column < cards.length
                                            ? cards[row + column]
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    if (report.totals.adjustments != 0) ...[
                      const SizedBox(height: 12),
                      FText('${l.hostEarningsAdjustment}: ${money(report.totals.adjustments)}', style: AppText.notice),
                    ],
                    const SizedBox(height: 16),
                    FText(
                      l.hostEarningsActivity,
                      style: const FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26),
                      color: _ink,
                    ),
                    const SizedBox(height: 8),
                    if (report.items.isEmpty)
                      _Surface(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            const LucideIcon(LucideGlyph.receipt, size: 28, color: _blue),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FText(
                                    state.period == EarningsPeriod.today
                                        ? l.hostEarningsEmptyToday
                                        : l.hostEarningsEmptyTitle,
                                    style: AppText.label,
                                    color: _ink,
                                  ),
                                  const SizedBox(height: 3),
                                  FText(l.hostEarningsEmptyShort, style: _small, color: _muted),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final entry in report.items) ...[
                      _Entry(entry: entry, money: money, image: imageForEntry?.call(entry)),
                      const SizedBox(height: 12),
                    ],
                    if (state.loadingMore)
                      const Center(child: DilkiSpinner(radius: 10, color: _blue))
                    else if (state.pageFailed)
                      LinkRow(label: l.callHistoryRetry, onTap: onMore)
                    else if (report.nextCursor != null)
                      LinkRow(label: l.hostEarningsLoadMore, onTap: onMore),
                  ],
                  const SizedBox(height: 10),
                  _Surface(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    child: _AccountRow(
                      glyph: LucideGlyph.rotateCcw,
                      label: l.hostWalletHistory,
                      subtitle: l.wdHistoryEmptyBody,
                      onTap: onHistory,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _duration(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

class _Surface extends StatelessWidget {
  const _Surface({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.highlight = false});
  final Widget child;
  final EdgeInsets padding;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.white.withValues(alpha: .98)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: highlight
            ? [AppColors.white.withValues(alpha: .85), HostEarningsColors.lavender.withValues(alpha: .7)]
            : [AppColors.white.withValues(alpha: .87), AppColors.white.withValues(alpha: .7)],
      ),
      boxShadow: [BoxShadow(color: _muted.withValues(alpha: .07), offset: const Offset(0, 8), blurRadius: 15)],
    ),
    child: child,
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait({required this.size, this.image, this.name, this.rim = false});
  final double size;
  final ImageProvider? image;
  final String? name;
  final bool rim;
  @override
  Widget build(BuildContext context) {
    final initial = name?.trim().characters.firstOrNull?.toUpperCase();
    final fallback = ColoredBox(
      color: HostEarningsColors.tint,
      child: Center(
        child: initial == null
            ? LucideIcon(LucideGlyph.user, size: size * .45, color: _blue)
            : FText(initial, style: AppText.h3, color: _blue),
      ),
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(rim ? 2 : 0),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [HostEarningsColors.avatarPink, HostEarningsColors.lavender],
        ),
      ),
      child: ClipOval(
        child: image == null
            ? fallback
            : Image(
                image: image!,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class _AvailableBalance extends StatelessWidget {
  const _AvailableBalance({
    required this.wallet,
    required this.online,
    required this.onKyc,
    required this.onWithdraw,
    this.avatar,
    this.name,
  });
  final HostWallet wallet;
  final bool online;
  final VoidCallback onKyc, onWithdraw;
  final ImageProvider? avatar;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), locale = Localizations.localeOf(context).toLanguageTag();
    String money(int paise, {bool compact = false}) => NumberFormat.simpleCurrency(
      locale: locale,
      name: 'INR',
      decimalDigits: compact && paise % 100 == 0 ? 0 : 2,
    ).format(paise / 100);
    final verified = wallet.kycStatus == WalletKycStatus.verified;
    final pending = wallet.kycStatus == WalletKycStatus.pending;
    final eligible =
        verified &&
        wallet.payoutMethod != null &&
        wallet.withdrawalsEnabled &&
        wallet.blockedReasons.isEmpty &&
        wallet.available >= wallet.minWithdrawal;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.25 || MediaQuery.sizeOf(context).width < 350;
    final next = wallet.nextWithdrawalAt;
    final hint = !verified
        ? pending
              ? l.kycPillInReview
              : l.hostEarningsVerifyToWithdraw
        : wallet.payoutMethod == null
        ? l.hostEarningsAddAccount
        : wallet.blockedReasons.contains('WITHDRAWAL_COOLDOWN') && next != null
        ? l.payoutNextWithdrawal(DateFormat.yMd(locale).add_jm().format(next.toLocal()))
        : wallet.available < wallet.minWithdrawal
        ? l.withdrawBelowMinimum(money(wallet.minWithdrawal, compact: true))
        : eligible
        ? null
        : l.hostEarningsWithdrawUnavailable;
    return _Surface(
      key: const ValueKey('earnings-available-card'),
      padding: const EdgeInsets.all(14),
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Portrait(size: large ? 52 : 64, image: avatar, name: name, rim: true),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FText(l.hostEarningsAvailable, style: _label, color: _muted),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: CountedValue(
                        value: wallet.available,
                        format: money,
                        builder: (text) => FText(
                          text,
                          style: const FStyle(size: 35, weight: FontWeight.w700, lineHeight: 44, letterSpacing: -1),
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FText(
                      l.hostEarningsWithdrawalRule(money(wallet.minWithdrawal, compact: true)),
                      style: const FStyle(size: 10.5, weight: FontWeight.w500, lineHeight: 15),
                      color: _muted,
                    ),
                  ],
                ),
              ),
              if (!large) ...[
                const SizedBox(width: 7),
                Image.asset(HostEarningsArt.wallet, width: 62, height: 74, fit: BoxFit.contain),
              ],
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: HostEarningsColors.divider),
          if (hint != null) ...[const SizedBox(height: 10), FText(hint, style: _label, color: _muted)],
          const SizedBox(height: 10),
          DilkiButton(
            key: const ValueKey('earnings-primary-action'),
            height: large ? 56 : 42,
            label: verified
                ? l.hostEarningsWithdraw
                : pending
                ? l.hostEarningsViewKyc
                : l.kycComplete,
            onPressed: !online
                ? null
                : !verified
                ? onKyc
                : eligible
                ? onWithdraw
                : null,
          ),
        ],
      ),
    );
  }
}

class _SetupStatus extends StatelessWidget {
  const _SetupStatus({required this.wallet, required this.onKyc, required this.onMethod});
  final HostWallet wallet;
  final VoidCallback onKyc, onMethod;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), method = wallet.payoutMethod;
    final verified = wallet.kycStatus == WalletKycStatus.verified;
    final status = switch (wallet.kycStatus) {
      WalletKycStatus.verified => l.hostWalletKycValueVerified,
      WalletKycStatus.pending => l.kycPillInReview,
      WalletKycStatus.actionNeeded => l.hostEarningsRequired,
    };
    return _Surface(
      key: const ValueKey('earnings-setup-card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Column(
        children: [
          _AccountRow(
            glyph: LucideGlyph.shieldCheck,
            label: l.hostEarningsIdentity,
            onTap: onKyc,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: verified ? AppColors.successTint : AppColors.warningTint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: FText(status, style: _small, color: verified ? AppColors.success : AppColors.warning),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: HostEarningsColors.divider),
          _AccountRow(
            glyph: LucideGlyph.landmark,
            label: l.hostEarningsAccount,
            onTap: onMethod,
            trailing: FText(method == null ? l.hostEarningsAddAccount : method.last4, style: _label, color: _blue),
            subtitle: switch (method?.state) {
              'PENDING' => l.hostWalletKycValuePending,
              'REVIEW' => l.payoutStatusReview,
              'FAILED' => l.hostWalletKycValueActionNeeded,
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.glyph, required this.label, required this.onTap, this.trailing, this.subtitle});
  final LucideGlyph glyph;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            LucideIcon(glyph, size: 24, color: _blue),
            const SizedBox(width: 15),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FText(label, style: AppText.label, color: _ink),
                  if (subtitle != null) ...[const SizedBox(height: 3), FText(subtitle!, style: _small, color: _muted)],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Align(alignment: Alignment.centerRight, child: trailing!),
              ),
            ],
            const SizedBox(width: 8),
            const LucideIcon(LucideGlyph.chevronRight, size: 17, color: _ink),
          ],
        ),
      ),
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.total,
    required this.lifetime,
    required this.format,
    required this.scope,
    required this.heading,
    required this.filter,
    required this.loading,
    required this.onLifetime,
  });
  final int total, lifetime;
  final String heading;
  final String Function(int) format;
  final EarningsPeriod scope;
  final Widget filter;
  final bool loading;
  final VoidCallback onLifetime;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    return _Surface(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (large) ...[
            FText(heading, style: AppText.h4, color: _ink),
            Align(alignment: Alignment.centerRight, child: filter),
          ] else
            Row(
              children: [
                Expanded(
                  child: FText(heading, style: AppText.h4, color: _ink),
                ),
                const SizedBox(width: 6),
                filter,
              ],
            ),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountedValue(
                    value: total,
                    scope: scope,
                    format: format,
                    builder: (text) => FText(
                      text,
                      style: const FStyle(size: 34, weight: FontWeight.w700, lineHeight: 40, letterSpacing: -1),
                      color: _ink,
                    ),
                  ),
                ),
              ),
              if (loading) const DilkiSpinner(radius: 6, color: _blue),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, thickness: 1, color: HostEarningsColors.divider),
          InkWell(
            onTap: onLifetime,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Image.asset(HostEarningsArt.lifetime, width: 17, height: 18),
                  const SizedBox(width: 9),
                  Expanded(
                    child: FText(l.hostWalletLifetime, style: _small, color: _muted),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CountedValue(
                      value: lifetime,
                      format: format,
                      builder: (text) => FText(text, style: AppText.label, color: _ink, align: TextAlign.end),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodFilter extends StatelessWidget {
  const _PeriodFilter({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppLocalizations.of(context).hostEarningsFilterTitle,
    child: InkWell(
      key: const ValueKey('earnings-filter'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 132, minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.white),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LucideIcon(LucideGlyph.slidersHorizontal, size: 14, color: _blue),
            const SizedBox(width: 7),
            Flexible(
              child: FText(label, style: _label, color: _blue),
            ),
            const SizedBox(width: 5),
            const LucideIcon(LucideGlyph.chevronDown, size: 13, color: _blue),
          ],
        ),
      ),
    ),
  );
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({
    required this.glyph,
    required this.label,
    required this.amount,
    required this.detail,
    this.message = false,
  });
  final LucideGlyph glyph;
  final String label, amount, detail;
  final bool message;
  @override
  Widget build(BuildContext context) => _Surface(
    padding: const EdgeInsets.fromLTRB(13, 13, 11, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LucideIcon(glyph, size: 21, color: _blue),
        const SizedBox(height: 7),
        FText(label, style: _label, color: _muted),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: FText(amount, style: _amount, color: _ink),
        ),
        const SizedBox(height: 5),
        if (message)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(HostEarningsArt.message, width: 17, height: 16),
              const SizedBox(width: 7),
              Expanded(
                child: FText(
                  detail,
                  style: const FStyle(size: 12, weight: FontWeight.w400, lineHeight: 14),
                  color: _muted,
                ),
              ),
            ],
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(color: HostEarningsColors.tint, borderRadius: BorderRadius.circular(11)),
            child: Row(
              children: [
                const LucideIcon(LucideGlyph.clock, size: 13, color: _blue, strokeWidth: 1.3),
                const SizedBox(width: 5),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: FText(detail, style: _small, color: _blue),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry, required this.money, this.image});
  final HostEarning entry;
  final String Function(int) money;
  final ImageProvider? image;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), locale = Localizations.localeOf(context).toLanguageTag();
    final label = switch (entry.kind) {
      EarningKind.voice => l.hostEarningVoiceCall,
      EarningKind.video => l.hostEarningVideoCall,
      EarningKind.mixed => l.hostEarningMixedCall,
      EarningKind.message => l.hostEarningMessage,
      EarningKind.adjustment => l.hostEarningsAdjustment,
    };
    final glyph = switch (entry.kind) {
      EarningKind.voice => LucideGlyph.phone,
      EarningKind.video || EarningKind.mixed => LucideGlyph.video,
      EarningKind.message => LucideGlyph.messageCircle,
      EarningKind.adjustment => LucideGlyph.wallet,
    };
    final name = entry.name?.trim();
    final displayAmount = (entry.amountPaise > 0 ? '+' : '') + money(entry.amountPaise);
    final at = DateFormat(
      'd MMM y, h:mm a',
      locale,
    ).format(entry.creditedAt.toUtc().add(const Duration(hours: 5, minutes: 30)));
    final enlarged = MediaQuery.textScalerOf(context).scale(1) > 1.25 || MediaQuery.sizeOf(context).width < 350;
    final amount = FText(
      displayAmount,
      style: _amount.copyWith(size: 20),
      color: entry.amountPaise < 0 ? _ink : HostEarningsColors.positive,
    );
    final duration = Row(
      children: [
        LucideIcon(
          entry.isCall ? LucideGlyph.clock : LucideGlyph.messageCircle,
          size: 17,
          color: _ink,
          strokeWidth: 1.3,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FText(
                entry.isCall
                    ? _duration(entry.durationSeconds)
                    : entry.kind == EarningKind.message
                    ? l.hostEarningsMessageCount(1)
                    : label,
                style: const FStyle(size: 13, weight: FontWeight.w700, lineHeight: 16),
                color: _ink,
              ),
              if (entry.isCall)
                FText(
                  entry.kind == EarningKind.mixed
                      ? l.hostEarningsModeSplit(_duration(entry.voiceSeconds), _duration(entry.videoSeconds))
                      : l.hostEarningsDurationLabel,
                  style: const FStyle(size: 10.5, weight: FontWeight.w400, lineHeight: 14),
                  color: _muted,
                ),
            ],
          ),
        ),
      ],
    );
    final date = Semantics(
      label: l.hostEarningsCreditedAt(at),
      excludeSemantics: true,
      child: Row(
        children: [
          const LucideIcon(LucideGlyph.calendar, size: 15, color: _ink, strokeWidth: 1.3),
          const SizedBox(width: 9),
          Expanded(
            child: enlarged
                ? FText(at, style: _small, color: _muted)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: FText(
                      at,
                      style: const FStyle(size: 11.5, weight: FontWeight.w500, lineHeight: 17),
                      color: _muted,
                    ),
                  ),
          ),
        ],
      ),
    );
    return _Surface(
      key: ValueKey('earning-${entry.id}'),
      padding: const EdgeInsets.fromLTRB(15, 11, 13, 11),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _Portrait(size: 44, image: image, name: name),
                  Positioned(
                    right: -6,
                    bottom: -1,
                    child: Container(
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 1.5),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [HostEarningsColors.blueLight, _blue],
                        ),
                      ),
                      child: Center(child: LucideIcon(glyph, size: 11, color: AppColors.white, strokeWidth: 1.2)),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 19),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FText(
                      label,
                      style: const FStyle(size: 14, weight: FontWeight.w700, lineHeight: 20, letterSpacing: -.25),
                      color: _ink,
                    ),
                    FText(
                      l.hostEarningsFrom(name == null || name.isEmpty ? l.hostEarningsUnknownMember : name),
                      style: _small,
                      color: _muted,
                    ),
                    if (enlarged) amount,
                  ],
                ),
              ),
              if (!enlarged) ...[const SizedBox(width: 8), amount],
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, thickness: 1, color: HostEarningsColors.divider),
          const SizedBox(height: 8),
          if (enlarged) ...[
            duration,
            const SizedBox(height: 12),
            date,
          ] else
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(flex: 8, child: duration),
                  const VerticalDivider(width: 18, thickness: 1, color: HostEarningsColors.divider),
                  Expanded(flex: 7, child: date),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
