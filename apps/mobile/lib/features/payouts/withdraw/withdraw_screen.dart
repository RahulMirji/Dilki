import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/features/payouts/reauth/step_up_sheet.dart';
import 'package:dilki_mobile/features/payouts/withdraw/payout_format.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_controller.dart';
import 'package:dilki_mobile/features/payouts/withdraw/withdraw_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  WithdrawController get _ctrl => ref.read(withdrawControllerProvider.notifier);

  @override
  void dispose() {
    _amount.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String text) => _ctrl.setAmount(GroupedDigitsFormatter.parse(text));

  void _max() {
    final s = ref.read(withdrawControllerProvider);
    if (s is! WithdrawReady) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = GroupedDigitsFormatter(locale).format(s.options.availableDiamonds);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _ctrl.setMax();
  }

  Future<void> _confirm() async {
    if (_stepUpOpen) return;
    _stepUpOpen = true;
    _focus.unfocus();
    final token = await showStepUp(
      context,
      api: ref.read(stepUpApiProvider(StepUpPurpose.withdrawal)),
      biometric: ref.read(biometricStepUpProvider),
    );
    _stepUpOpen = false;
    if (!mounted || token == null) return;
    await _ctrl.submit(token);
  }

  void _back() => context.canPop() ? context.pop() : context.goScreen('32');

  /// 51 opens above 34 (the way back stays 34, then 32); KYC is checked again on return.
  Future<void> _openKyc() async {
    await context.pushScreen<void>('51');
    if (mounted) unawaited(_ctrl.retry());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(withdrawControllerProvider);
    final view = WithdrawView(
      state: state,
      deviceOnline: isOnline(ref),
      keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
      amountController: _amount,
      amountFocus: _focus,
      onAmountChanged: _changed,
      onMax: _max,
      onRetryQuote: () => unawaited(_ctrl.retryQuote()),
      onConfirm: () => unawaited(_confirm()),
      onRetry: () => unawaited(_ctrl.retry()),
      onBack: _back,
      onBackToWallet: () => context.goScreen('32'),
      onGoToKyc: () => unawaited(_openKyc()),
      onViewWithdrawal: () => context.goScreen('35'),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        // A submit in flight must finish before the page can go.
        canPop: !(state is WithdrawReady && state.submitting),
        child: Scaffold(body: view),
      ),
    );
  }
}
