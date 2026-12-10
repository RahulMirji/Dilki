import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/caret.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// 34 Withdrawal Confirm, drawn from one [WithdrawState]. The amount field's controller and focus
/// belong to the screen so the typed text survives rebuilds.
class WithdrawView extends StatelessWidget {
  const WithdrawView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.keyboardOpen,
    required this.amountController,
    required this.amountFocus,
    required this.onAmountChanged,
    required this.onMax,
    required this.onRetryQuote,
    required this.onConfirm,
    required this.onRetry,
    required this.onBack,
    required this.onBackToWallet,
    required this.onGoToKyc,
    required this.onViewWithdrawal,
    this.onPayoutMode,
  });

  final WithdrawState state;
  final bool deviceOnline;

  /// The Typing frame draws no Confirm button while the keyboard is up.
  final bool keyboardOpen;
  final TextEditingController amountController;
  final FocusNode amountFocus;
  final ValueChanged<String> onAmountChanged;
  final VoidCallback onMax;
  final VoidCallback onRetryQuote;
  final VoidCallback onConfirm;
  final VoidCallback onRetry;

  /// The top bar back.
  final VoidCallback onBack;

  /// "Back to wallet": 32 Host Wallet.
  final VoidCallback onBackToWallet;
  final VoidCallback onGoToKyc;
  final VoidCallback onViewWithdrawal;
  final ValueChanged<String>? onPayoutMode;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final s = state;
    return switch (s) {
      WithdrawBlocked(:final recoveryPending) => CenterState(
        glyph: LucideGlyph.lock,
        color: AppColors.navy,
        background: AppColors.coralTint,
        title: l.withdrawBlockedTitle,
        body: l.withdrawBlockedBody,
        actions: [
          if (recoveryPending) DilkiButton(label: l.withdrawTryAgain, onPressed: deviceOnline ? onRetry : null),
          DilkiButton(label: l.withdrawGoToKyc, onPressed: onGoToKyc),
          LinkRow(label: l.withdrawBackToWallet, onTap: onBackToWallet),
        ],
      ),
      WithdrawFailed() => CenterState(
        glyph: LucideGlyph.cloudOff,
        title: l.withdrawErrorTitle,
        body: l.withdrawErrorBody,
        actions: [
          DilkiButton(label: l.withdrawTryAgain, onPressed: onRetry),
          LinkRow(label: l.withdrawBackToWallet, onTap: onBackToWallet),
        ],
      ),
      WithdrawRequested(:final withdrawal) => CenterState(
        glyph: LucideGlyph.checkCircle,
        color: AppColors.success,
        title: l.withdrawRequestedTitle,
        body: l.withdrawRequestedBody(
          formatPayoutMoney(withdrawal.net, locale),
          payoutDestinationLabel(l, withdrawal.destination),
        ),
        actions: [
          DilkiButton(label: l.withdrawViewWithdrawal, onPressed: onViewWithdrawal),
          LinkRow(label: l.withdrawBackToWallet, onTap: onBackToWallet),
        ],
      ),
      WithdrawLoading() || WithdrawReady() => _form(context, l, locale, s),
    };
  }

  Widget _form(BuildContext context, AppLocalizations l, String locale, WithdrawState s) {
    final ready = s is WithdrawReady ? s : null;
    final canConfirm =
        ready != null && (ready.canConfirm || ready.recoveryPending) && !ready.submitting && deviceOnline;
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          title: l.withdrawTitle,
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        ),
        body: ClipRect(
          child: NavigationScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              24 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!deviceOnline) ...[
                  PersistentBanner(message: l.withdrawOffline, variant: BannerVariant.offline),
                  const SizedBox(height: 12),
                ],
                if (ready == null)
                  Semantics(
                    label: l.withdrawLoading,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 28),
                        Skeleton(height: 56, radius: 28),
                        SizedBox(height: 24),
                        Skeleton(height: 160, radius: 20),
                      ],
                    ),
                  )
                else
                  _ReadyContent(
                    state: ready,
                    locale: locale,
                    amountController: amountController,
                    amountFocus: amountFocus,
                    onAmountChanged: onAmountChanged,
                    onMax: onMax,
                    onRetryQuote: onRetryQuote,
                    onPayoutMode: onPayoutMode,
                  ),
                ActionArea(
                  inline: true,
                  children: [
                    DilkiButton(
                      label: ready?.recoveryPending == true ? l.withdrawTryAgain : l.withdrawConfirm,
                      loading: (ready?.submitting ?? false) || (ready?.confirming ?? false),
                      onPressed: canConfirm ? onConfirm : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadyContent extends StatelessWidget {
  const _ReadyContent({
    required this.state,
    required this.locale,
    required this.amountController,
    required this.amountFocus,
    required this.onAmountChanged,
    required this.onMax,
    required this.onRetryQuote,
    this.onPayoutMode,
  });

  final WithdrawReady state;
  final String locale;
  final TextEditingController amountController;
  final FocusNode amountFocus;
  final ValueChanged<String> onAmountChanged;
  final VoidCallback onMax;
  final VoidCallback onRetryQuote;
  final ValueChanged<String>? onPayoutMode;

  static const _availableStyle = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String money(int paise) => formatPayoutMoney(Money(amountMinor: paise, currency: 'INR'), locale);
    final s = state;
    final problem = s.problem;
    final quote = s.quote;
    final message = switch (problem) {
      AmountProblem.belowMinimum => l.withdrawBelowMinimum(money(s.options.minimumPaise)),
      AmountProblem.aboveAvailable => l.withdrawAboveAvailable(money(s.options.availablePaise)),
      AmountProblem.aboveMaximum => l.payoutMaximum(money(s.options.maximumPaise)),
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PersistentBanner(message: l.payoutTestNotice),
        const SizedBox(height: 12),
        InlineMessage(message: l.payoutWithdrawalRule),
        if (s.options.payoutModes.length > 1)
          DropdownButton<String>(
            value: s.options.payoutModes.contains(s.payoutMode) ? s.payoutMode : null,
            isExpanded: true,
            items: [for (final mode in s.options.payoutModes) DropdownMenuItem(value: mode, child: Text(mode))],
            onChanged: s.canEdit && onPayoutMode != null
                ? (mode) {
                    if (mode != null) onPayoutMode!(mode);
                  }
                : null,
          ),
        if (s.options.nextWithdrawalAt case final next?)
          InlineMessage(message: l.payoutNextWithdrawal(DateFormat.yMd(locale).add_jm().format(next.toLocal()))),
        SizedBox(
          height: 28,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: LineText(l.withdrawAmountLabel, style: AppText.label, baseline: 15)),
              const SizedBox(width: 12),
              LineText(
                l.withdrawAvailable(money(s.options.availablePaise)),
                style: _availableStyle,
                baseline: 15,
                align: TextAlign.end,
              ),
            ],
          ),
        ),
        _AmountInput(
          controller: amountController,
          focusNode: amountFocus,
          error: problem != null,
          enabled: s.canEdit,
          locale: locale,
          onChanged: onAmountChanged,
          onMax: onMax,
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          InlineMessage(message: message),
          const SizedBox(height: 23),
        ] else if (s.amount == null)
          const SizedBox(height: 24)
        else ...[
          const SizedBox(height: 24),
          switch (quote) {
            QuoteLoaded(:final quote) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KvCardSummary(
                  payout: formatPayoutMoney(quote.fiatAmount, locale),
                  fee: formatPayoutMoney(quote.fee, locale),
                  withholding: formatPayoutMoney(quote.withholding, locale),
                  // The TEST contract permits no host GST charge. Provider GST is a separate business cost.
                  gst: money(0),
                  net: formatPayoutMoney(quote.net, locale),
                  destination: s.options.destination == null
                      ? l.hostWalletMethodAdd
                      : payoutDestinationLabel(l, s.options.destination!),
                ),
                const SizedBox(height: 8),
                InlineMessage(message: l.withdrawTaxReviewPending),
              ],
            ),
            QuoteFailed() => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InlineMessage(message: l.withdrawQuoteFailed),
                Align(
                  alignment: Alignment.centerLeft,
                  child: LinkRow(label: l.withdrawTryAgain, onTap: onRetryQuote),
                ),
              ],
            ),
            QuoteLoading() ||
            QuoteNone() => Semantics(label: l.withdrawCheckingQuote, child: const Skeleton(height: 160, radius: 20)),
          },
          const SizedBox(height: 16),
        ],
        if (s.options.blockedReasons.isNotEmpty) InlineMessage(message: l.withdrawBlockedBody),
        if (s.submitFailed) ...[const SizedBox(height: 12), InlineMessage(message: l.withdrawSubmitFailed)],
      ],
    );
  }
}

/// The 34 summary card: payout, fee, the green total and where it goes.
class KvCardSummary extends StatelessWidget {
  const KvCardSummary({
    super.key,
    required this.payout,
    required this.fee,
    required this.withholding,
    required this.gst,
    required this.net,
    required this.destination,
  });

  final String payout;
  final String fee;
  final String withholding;
  final String gst;
  final String net;
  final String destination;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return KvCard(
      wrapLabels: true,
      rows: [
        KvRow(l.withdrawPayoutEstimate, payout),
        KvRow(l.withdrawFee, fee),
        KvRow(l.withdrawTds, withholding),
        KvRow(l.withdrawGst, gst),
        KvRow(l.withdrawYouReceive, net, emphasis: true, valueColor: AppColors.success),
        KvRow(l.withdrawSentTo, destination),
      ],
    );
  }
}

/// The diamond amount field of 34: a 24 px Blue gem, the grouped digits from x 52 on the input
/// baseline, the frames' caret, and the Max pill 16 px from the right edge.
class _AmountInput extends StatelessWidget {
  const _AmountInput({
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.enabled,
    required this.locale,
    required this.onChanged,
    required this.onMax,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool error;
  final bool enabled;
  final String locale;
  final ValueChanged<String> onChanged;
  final VoidCallback onMax;

  static const _maxStyle = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 19, color: AppColors.blue);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTop = DilkiInputBox.baseline - AppText.input.baselineInLine;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final empty = controller.text.isEmpty;
        return DilkiInputBox(
          empty: empty,
          focused: focusNode.hasFocus,
          look: error ? DilkiInputLook.error : DilkiInputLook.normal,
          child: Stack(
            children: [
              Positioned(left: 16, top: 16, child: FText(l.payoutCurrencySymbol, style: AppText.input)),
              Positioned(
                left: 52,
                right: 84,
                top: textTop,
                bottom: 0,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (empty) IgnorePointer(child: FText(l.withdrawAmountHint, style: AppText.inputHint, maxLines: 1)),
                    // Paint-only shift onto the frame baseline, as DilkiTextInput does.
                    Transform.translate(
                      offset: Offset(0, AppText.input.paintShift),
                      child: Semantics(
                        label: l.withdrawAmountField,
                        child: TextField(
                          contextMenuBuilder: buildSelectionToolbar,
                          controller: controller,
                          focusNode: focusNode,
                          enabled: enabled,
                          style: AppText.input.textStyle(color: AppColors.navy),
                          strutStyle: AppText.input.strut,
                          showCursor: false,
                          decoration: const InputDecoration.collapsed(hintText: null),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textInputAction: TextInputAction.done,
                          inputFormatters: [RupeeAmountFormatter(locale)],
                          onChanged: onChanged,
                          maxLines: 1,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: FieldCaret(
                        controller: controller,
                        focusNode: focusNode,
                        style: AppText.input,
                        top: DilkiInputBox.height / 2 - BlinkingCaret.height / 2 - textTop,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 12,
                top: 6,
                child: Tap(
                  label: l.withdrawMaxLabel,
                  onTap: enabled ? onMax : null,
                  child: SizedBox(
                    width: 68,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 60,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.blueTint,
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                        ),
                        child: LineText(l.withdrawMax, style: _maxStyle, baseline: 21, align: TextAlign.center),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
