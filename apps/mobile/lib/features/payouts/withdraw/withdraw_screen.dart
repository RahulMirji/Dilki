import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 34 Withdrawal Confirm; route 34.1 lands here too, since the step-up sheet needs an amount and
/// opens from Confirm. KYC is checked by the controller on every entry, so no route shows the form
/// to a host who is not Verified.
class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _amount = TextEditingController();
  final _focus = FocusNode();
  bool _stepUpOpen = false;
  int _flowGeneration = 0;

  WithdrawController get _ctrl => ref.read(withdrawControllerProvider.notifier);

  @override
  void dispose() {
    _flowGeneration++;
    _amount.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String text) {
    final state = ref.read(withdrawControllerProvider);
    if (_stepUpOpen || state is! WithdrawReady || !state.canEdit) return;
    _ctrl.setAmount(RupeeAmountFormatter.parse(text, locale: Localizations.localeOf(context).toLanguageTag()));
  }

  void _max() {
    final s = ref.read(withdrawControllerProvider);
    if (_stepUpOpen || s is! WithdrawReady || !s.canEdit) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = RupeeAmountFormatter(locale).format(s.options.maximumAvailablePaise);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _ctrl.setMax();
  }

  Future<void> _confirm() async {
    if (_stepUpOpen) return;
    final account = ref.read(chatAccountProvider);
    if (account == null || account.isEmpty) return;
    final controller = _ctrl, generation = ++_flowGeneration;
    bool current() =>
        mounted &&
        generation == _flowGeneration &&
        ref.read(chatAccountProvider) == account &&
        identical(_ctrl, controller);
    setState(() => _stepUpOpen = true);
    _focus.unfocus();
    try {
      final pending = ref.read(withdrawControllerProvider);
      if (pending is WithdrawReady && pending.recoveryPending) {
        // A lost response is resolved with the original key before another OTP is sent.
        await controller.recoverPending();
        if (!current() || ref.read(withdrawControllerProvider) is WithdrawRequested) return;
      }
      final confirmation = await controller.prepareConfirmation();
      if (!mounted || !current() || confirmation == null) return;
      final token = await showStepUp(
        context,
        api: ref.read(intentStepUpApiProvider((purpose: StepUpPurpose.withdrawal, intentId: confirmation.intentId))),
        biometric: ref.read(biometricStepUpProvider),
      );
      if (!current() || token == null) return;
      final frozen = ref.read(withdrawControllerProvider);
      if (frozen is! WithdrawReady ||
          !frozen.confirming ||
          frozen.quote is! QuoteLoaded ||
          (frozen.quote as QuoteLoaded).quote.id != confirmation.quoteId) {
        return;
      }
      await controller.submit(token);
    } finally {
      if (current()) {
        controller.cancelConfirmation();
        setState(() => _stepUpOpen = false);
      }
    }
  }

  bool get _busy {
    final state = ref.read(withdrawControllerProvider);
    return _stepUpOpen || (state is WithdrawReady && (state.submitting || state.confirming));
  }

  void _back() {
    if (!_busy) context.backOrScreen('32');
  }

  void _wallet() {
    if (!_busy) context.goScreen('32');
  }

  void _syncAmount(WithdrawState state) {
    if (state is! WithdrawReady) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (RupeeAmountFormatter.parse(_amount.text, locale: locale) == state.amount) return;
    final generation = _flowGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _flowGeneration || !identical(ref.read(withdrawControllerProvider), state)) return;
      final text = state.amount == null ? '' : RupeeAmountFormatter(locale).format(state.amount!);
      _amount.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  /// 51 opens above 34 (the way back stays 34, then 32); KYC is checked again on return.
  Future<void> _openKyc() async {
    if (_busy) return;
    final account = ref.read(chatAccountProvider), generation = _flowGeneration, controller = _ctrl;
    await context.pushScreen<void>('51');
    if (mounted && generation == _flowGeneration && ref.read(chatAccountProvider) == account) {
      unawaited(controller.retry());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(chatAccountProvider, (previous, next) {
      if (previous == next) return;
      _flowGeneration++;
      _stepUpOpen = false;
      _amount.clear();
      _focus.unfocus();
    });
    final state = ref.watch(withdrawControllerProvider);
    _syncAmount(state);
    final view = WithdrawView(
      state: state,
      deviceOnline: isOnline(ref),
      keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
      amountController: _amount,
      amountFocus: _focus,
      onAmountChanged: _changed,
      onPayoutMode: _ctrl.setPayoutMode,
      onMax: _max,
      onRetryQuote: () => unawaited(_ctrl.retryQuote()),
      onConfirm: () => unawaited(_confirm()),
      onRetry: () => unawaited(_ctrl.retry()),
      onBack: _back,
      onBackToWallet: _wallet,
      onGoToKyc: () => unawaited(_openKyc()),
      onViewWithdrawal: () => context.goScreen('35'),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        // A submit in flight must finish before the page can go.
        canPop: !_stepUpOpen && !(state is WithdrawReady && (state.submitting || state.confirming)),
        child: Scaffold(body: view),
      ),
    );
  }
}
