import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_controller.dart';
import 'package:dilki_mobile/features/settings/deletion/deletion_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 42 Account Deletion, pushed from 40. The step-up code is entered in a sheet; once the
/// account is `DELETING`, OK signs out (the router guard then opens 01).
class DeletionScreen extends ConsumerStatefulWidget {
  const DeletionScreen({super.key});

  @override
  ConsumerState<DeletionScreen> createState() => _DeletionScreenState();
}

class _DeletionScreenState extends ConsumerState<DeletionScreen> {
  final _scroll = ScrollController();
  Timer? _toastTimer;
  String? _toast;
  bool _signingOut = false;

  DeletionController get _ctrl => ref.read(deletionControllerProvider.notifier);

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goScreen('40');
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final failure = await _ctrl.requestCode();
    if (!mounted) return;
    if (failure is CancelledFailure) return;
    if (failure != null) {
      _showToast(switch (failure) {
        ApiFailure(code: 'AUTH_OTP_RATE_LIMITED' || 'AUTH_OTP_LOCKED', :final retryAfter?) => l.otpLocked(
          formatCountdown(retryAfter),
        ),
        _ => FailureMessage.resolve(
          l,
          failure: failure,
          title: l.deletionSendFailed,
          online: isOnline(ref),
        ).description,
      });
      return;
    }
    if (ref.read(deletionControllerProvider) case DeletionReady(otp: _?)) {
      await showDilkiSheet<void>(
        context,
        // A code being checked must not be dismissed by a stray swipe.
        isDismissible: false,
        builder: (_) => const _OtpSheetHost(),
      );
      if (mounted) _ctrl.closeOtp();
    }
  }

  Future<void> _ok() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      // Local sign-out first; the router guard then opens 01.
      await ref.read(signOutProvider)();
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(deletionControllerProvider);
    final online = isOnline(ref);

    final Widget body = switch (s) {
      DeletionLoading() => DeletionView(body: DeletionBody.loading, online: online, onBack: _back, onRetry: _ctrl.load),
      DeletionFailed(:final failure) => DeletionView(
        body: DeletionBody.failed,
        failure: failure,
        online: online,
        onBack: _back,
        onRetry: _ctrl.load,
      ),
      final DeletionReady r => DeletionView(
        body: DeletionBody.form,
        online: online,
        toast: _toast,
        scrollController: _scroll,
        form: DeletionForm(
          diamondBalance: r.details.diamondBalance,
          checked: r.checked,
          canDelete: r.canDelete,
          sendingCode: r.sendingCode,
          restoreUnavailable: !r.details.canRestore,
          financialReference: r.details.unpaidHostEarnings == null ? null : r.details.financialReference,
          payoutBanner: r.earningsPending
              ? l.deletionEarningsUnpaid
              : !r.payoutPending
              ? null
              : switch (r.details.pendingWithdrawals) {
                  final amount? => l.deletionPayoutPending(amount),
                  null => l.deletionPayoutPendingNoAmount,
                },
        ),
        onBack: _back,
        onRetry: _ctrl.load,
        onChecked: _ctrl.setChecked,
        onDelete: () => unawaited(_delete()),
      ),
      DeletionDone(:final deleteAt) => DeletionDoneView(
        deleteAt: deleteAt.toLocal(),
        busy: _signingOut,
        onOk: () => unawaited(_ok()),
      ),
    };

    return PopScope(
      // Once scheduled there is no page to go back to: OK is the way on.
      canPop: s is! DeletionDone,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(resizeToAvoidBottomInset: false, body: body),
      ),
    );
  }
}

/// The OTP sheet's route content: it follows the controller and closes itself when the sheet
/// is no longer open there (deleted, or refused for a pending payout).
class _OtpSheetHost extends ConsumerStatefulWidget {
  const _OtpSheetHost();

  @override
  ConsumerState<_OtpSheetHost> createState() => _OtpSheetHostState();
}

class _OtpSheetHostState extends ConsumerState<_OtpSheetHost> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _tick;
  bool _closing = false;

  DeletionController get _ctrl => ref.read(deletionControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The resend countdown and the lock time move once a second.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  Future<void> _confirm() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await _ctrl.confirm(_code.text);
    if (!mounted || ok) return;
    final otp = switch (ref.read(deletionControllerProvider)) {
      DeletionReady(:final otp) => otp,
      _ => null,
    };
    // A wrong or expired code is typed again from the first box.
    if (otp?.problem is DeletionOtpWrong || otp?.problem is DeletionOtpExpired) {
      _code.clear();
      _focus.requestFocus();
    }
  }

  Future<void> _resend() async {
    _code.clear();
    await _ctrl.resend();
    if (mounted) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DeletionState>(deletionControllerProvider, (_, next) {
      final open = next is DeletionReady && next.otp != null;
      if (!open) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _close() : null);
    });
    final l = AppLocalizations.of(context);
    final s = ref.watch(deletionControllerProvider);
    final otp = switch (s) {
      DeletionReady(:final otp) => otp,
      _ => null,
    };
    if (otp == null) return const SizedBox.shrink();
    final now = ref.read(clockProvider)();
    final locked = otp.lockedAt(now);
    final message = switch (otp.problem) {
      DeletionOtpWrong() => l.otpWrong,
      DeletionOtpExpired() => l.otpExpired,
      DeletionOtpLocked(:final until) when locked => l.otpLocked(formatCountdown(until.difference(now))),
      DeletionOtpLocked() => null,
      DeletionOtpFailed(:final failure) =>
        failure is CancelledFailure
            ? null
            : FailureMessage.resolve(
                l,
                failure: failure,
                title: l.deletionOtpFailed,
                online: isOnline(ref),
              ).description,
      null => null,
    };
    final resendLeft = otp.resendAt.difference(now);
    // The message takes the countdown's place; the link comes back once the wait is over.
    final DeletionResend resend = otp.resending
        ? const DeletionResendSending()
        : locked
        ? const DeletionResendHidden()
        : resendLeft > Duration.zero
        ? (message == null ? DeletionResendIn(resendLeft) : const DeletionResendHidden())
        : const DeletionResendReady();
    return DeletionOtpSheet(
      phone: otp.challenge.maskedDestination,
      length: otp.challenge.codeLength,
      controller: _code,
      focusNode: _focus,
      resend: resend,
      message: message,
      fieldState: locked
          ? OtpFieldState.disabled
          : message == null || otp.problem is DeletionOtpFailed
          ? OtpFieldState.normal
          : OtpFieldState.error,
      deleting: otp.deleting,
      onChanged: (_) => _ctrl.editCode(),
      onConfirm: () => unawaited(_confirm()),
      onResend: () => unawaited(_resend()),
      onClose: () {
        if (!otp.deleting) _close();
      },
    );
  }
}
