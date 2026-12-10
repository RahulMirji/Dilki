import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/payouts/reauth/data/step_up_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the step-up sheet (34.1) over [context] and completes with the step-up token, or null
/// when the person closes it. [api] is bound to the protected action (`stepUpApiProvider(purpose)`);
/// with a [biometric] check the sheet asks for it first and falls back to the code.
Future<String?> showStepUp(BuildContext context, {required StepUpApi api, BiometricStepUp? biometric}) {
  return showDilkiSheet<String>(
    context,
    builder: (sheetContext) => StepUpSheet(
      api: api,
      biometric: biometric,
      onVerified: (token) => Navigator.of(sheetContext).pop(token),
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// Why the last send or check of a code did not pass.
enum StepUpProblem { wrong, expired, locked, network, failed }

enum _Phase { biometric, sending, sendFailed, code }

/// The step-up flow of 34.1: biometric first when offered, else a code sent by the server,
/// checked with [StepUpApi.verify]. Reports the token with [onVerified]. 42 uses the same
/// [StepUpApi] (purpose `ACCOUNT_DELETION`) with its own sheet, as the designs draw it.
class StepUpSheet extends StatefulWidget {
  const StepUpSheet({super.key, required this.api, this.biometric, required this.onVerified, required this.onClose});

  final StepUpApi api;
  final BiometricStepUp? biometric;
  final ValueChanged<String> onVerified;
  final VoidCallback onClose;

  @override
  State<StepUpSheet> createState() => _StepUpSheetState();
}

class _StepUpSheetState extends State<StepUpSheet> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  late _Phase _phase = widget.biometric == null ? _Phase.sending : _Phase.biometric;
  StepUpChallenge? _challenge;
  StepUpProblem? _problem;
  int? _attemptsLeft;
  bool _confirming = false;
  bool _sending = false;
  bool _authenticating = false;
  bool _retired = false;
  bool _closing = false;
  int _generation = 0;
  StreamSubscription<void>? _accountRetirement;
  ProviderSubscription<String?>? _accountSubscription;

  /// Seconds until a new code may be requested, counted by [_tick] so it follows the timer.
  int _resendSeconds = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    final api = widget.api;
    if (api is AccountBoundStepUpApi) {
      _accountRetirement = api.retired.listen((_) => _retire());
      final container = ProviderScope.containerOf(context, listen: false);
      _accountSubscription = container.listen(chatAccountProvider, (_, account) {
        if (account != api.accountId) _retire();
      });
      if (!api.isActive || container.read(chatAccountProvider) != api.accountId) {
        _retire();
        return;
      }
    }
    if (_phase == _Phase.biometric) {
      unawaited(_authenticate());
    } else {
      unawaited(_send());
    }
  }

  @override
  void didUpdateWidget(StepUpSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api || oldWidget.biometric != widget.biometric) _retire();
  }

  @override
  void dispose() {
    _fence();
    unawaited(_accountRetirement?.cancel());
    _accountSubscription?.close();
    _tick?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _fence() {
    if (_retired) return;
    _retired = true;
    _generation++;
    _tick?.cancel();
  }

  void _retire() {
    if (_retired) return;
    _fence();
    // Account providers may retire during a rebuild. Fence now, then close outside it.
    scheduleMicrotask(() {
      if (mounted) _close();
    });
  }

  bool _current(int generation) {
    if (!mounted || _retired || generation != _generation) return false;
    final api = widget.api;
    if (api is AccountBoundStepUpApi && !api.isActive) {
      _retire();
      return false;
    }
    return true;
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    _fence();
    _code.clear();
    _focus.unfocus();
    widget.onClose();
  }

  void _verified(String token) {
    if (!_current(_generation) || _closing) return;
    _closing = true;
    _fence();
    _code.clear();
    _focus.unfocus();
    widget.onVerified(token);
  }

  Future<void> _authenticate() async {
    if (!_current(_generation)) return;
    final biometric = widget.biometric;
    if (biometric == null || _authenticating) return;
    final generation = _generation;
    _authenticating = true;
    String? token;
    try {
      token = await biometric.authenticate();
    } on Object catch (_) {
      token = null;
    } finally {
      _authenticating = false;
    }
    if (!_current(generation) || _phase != _Phase.biometric) return;
    if (token != null && token.isNotEmpty) {
      _verified(token);
    } else {
      _useCode();
    }
  }

  void _useCode() {
    if (!_current(_generation) || _phase != _Phase.biometric) return;
    _generation++;
    setState(() => _phase = _Phase.sending);
    unawaited(_send());
  }

  /// Sends the first code, or a new one; a new code replaces the old challenge.
  Future<void> _send() async {
    if (!_current(_generation) || _sending || _confirming || (_challenge != null && _resendSeconds > 0)) return;
    final generation = _generation;
    setState(() {
      _sending = true;
      if (_challenge == null) _phase = _Phase.sending;
    });
    StepUpChallenge? challenge;
    StepUpProblem? problem;
    try {
      challenge = await widget.api.send();
    } on NetworkFailure {
      problem = StepUpProblem.network;
    } on ApiFailure catch (f) {
      problem = f.code == 'AUTH_OTP_LOCKED' ? StepUpProblem.locked : StepUpProblem.failed;
    } on AppFailure {
      problem = StepUpProblem.failed;
    } finally {
      _sending = false;
    }
    if (!_current(generation)) return;
    setState(() {
      if (challenge != null) {
        _challenge = challenge;
        _phase = _Phase.code;
        _problem = null;
        _attemptsLeft = null;
        _code.clear();
        _startCountdown(challenge.resendAfter);
      } else if (_challenge == null) {
        _phase = _Phase.sendFailed;
      } else {
        _problem = problem;
      }
    });
    if (challenge != null) _focus.requestFocus();
  }

  void _startCountdown(Duration wait) {
    _tick?.cancel();
    _resendSeconds = (wait.inMilliseconds / 1000).ceil();
    if (_resendSeconds <= 0) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_current(_generation)) {
        t.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) t.cancel();
    });
  }

  void _changed(String _) {
    if (!_current(_generation)) return;
    if (_problem != null && _problem != StepUpProblem.locked) {
      setState(() {
        _problem = null;
        _attemptsLeft = null;
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _confirm() async {
    final challenge = _challenge;
    if (!_current(_generation) ||
        challenge == null ||
        _confirming ||
        _sending ||
        _problem == StepUpProblem.locked ||
        _code.text.length != challenge.codeLength) {
      return;
    }
    final generation = _generation;
    setState(() => _confirming = true);
    String? token;
    StepUpProblem? problem;
    int? attempts;
    try {
      token = await widget.api.verify(challenge.id, _code.text);
    } on NetworkFailure {
      problem = StepUpProblem.network;
    } on ApiFailure catch (f) {
      switch (f.code) {
        case 'AUTH_OTP_INVALID':
          problem = StepUpProblem.wrong;
          attempts = f.attemptsLeft;
        case 'AUTH_OTP_EXPIRED':
          problem = StepUpProblem.expired;
        case 'AUTH_OTP_LOCKED':
          problem = StepUpProblem.locked;
        default:
          problem = StepUpProblem.failed;
      }
    } on AppFailure {
      problem = StepUpProblem.failed;
    }
    if (!_current(generation) || !identical(challenge, _challenge)) return;
    if (token != null) {
      _verified(token);
      return;
    }
    setState(() {
      _confirming = false;
      _problem = problem;
      _attemptsLeft = attempts;
      // An expired code can be replaced at once.
      if (problem == StepUpProblem.expired) {
        _tick?.cancel();
        _resendSeconds = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final challenge = _challenge;
    return switch (_phase) {
      _Phase.biometric => StepUpBiometricView(onSensor: () => unawaited(_authenticate()), onUseCode: _useCode),
      _Phase.sending => StepUpStatusView(onClose: _close),
      _Phase.sendFailed => StepUpStatusView(onClose: _close, onRetry: () => unawaited(_send())),
      _Phase.code => StepUpCodeView(
        destination: challenge!.maskedDestination,
        codeLength: challenge.codeLength,
        controller: _code,
        focusNode: _focus,
        problem: _problem,
        attemptsLeft: _attemptsLeft,
        confirming: _confirming,
        busy: _confirming || _sending || _retired,
        resendIn: Duration(seconds: _resendSeconds),
        onChanged: _changed,
        onResend: _sending || _confirming || _retired ? null : () => unawaited(_send()),
        onConfirm: () => unawaited(_confirm()),
        onClose: _close,
      ),
    };
  }
}

/// Bottom padding of a step-up sheet: above the keyboard while it is open, else above the home
/// inset (34 on phones without one, as the frames draw it).
double _bottomGap(BuildContext context) {
  final keyboard = MediaQuery.viewInsetsOf(context).bottom;
  if (keyboard > 0) return keyboard + 16;
  final inset = MediaQuery.paddingOf(context).bottom;
  return inset == 0 ? 34 : inset;
}

const _notice500 = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);

/// 34.1 OTP sheet (`reauth_sheet()`): title and close, where the code went, the code boxes, the
/// resend countdown or the problem, and Confirm (disabled until the code is complete).
class StepUpCodeView extends StatelessWidget {
  const StepUpCodeView({
    super.key,
    required this.destination,
    required this.codeLength,
    required this.controller,
    required this.focusNode,
    required this.problem,
    required this.attemptsLeft,
    required this.confirming,
    required this.resendIn,
    required this.onChanged,
    required this.onResend,
    required this.onConfirm,
    required this.onClose,
    this.busy = false,
    this.autofocus = true,
  });

  final String destination;
  final int codeLength;
  final TextEditingController controller;
  final FocusNode focusNode;
  final StepUpProblem? problem;
  final int? attemptsLeft;
  final bool confirming;
  final bool busy;
  final Duration resendIn;
  final ValueChanged<String> onChanged;

  /// Null while a new code is on its way.
  final VoidCallback? onResend;
  final VoidCallback onConfirm;
  final VoidCallback onClose;
  final bool autofocus;

  /// Standard gap between code feedback and Confirm.
  static const _actionGap = 16.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final problem = this.problem;
    final locked = problem == StepUpProblem.locked;
    final complete = controller.text.length == codeLength;
    final message = switch (problem) {
      StepUpProblem.wrong => attemptsLeft == null ? l.reauthWrongNoCount : l.reauthWrong(attemptsLeft!),
      StepUpProblem.expired => l.reauthExpired,
      StepUpProblem.locked => l.reauthLocked,
      StepUpProblem.network => l.reauthNetwork,
      StepUpProblem.failed => l.reauthFailed,
      null => null,
    };
    final boxState = busy
        ? OtpFieldState.disabled
        : switch (problem) {
            StepUpProblem.locked => OtpFieldState.disabled,
            StepUpProblem.wrong || StepUpProblem.expired => OtpFieldState.error,
            _ => OtpFieldState.normal,
          };
    final showResend = problem == null || problem == StepUpProblem.expired;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(bottom: _bottomGap(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTopBar(title: l.reauthTitle, onClose: onClose, closeLabel: l.reauthClose),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FText(l.reauthSentTo(codeLength, destination), style: AppText.body),
            ),
            const SizedBox(height: 14),
            OtpField(
              length: codeLength,
              controller: controller,
              focusNode: focusNode,
              state: boxState,
              onChanged: onChanged,
              semanticLabel: l.reauthCodeField,
              autofocus: autofocus,
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (message != null) InlineMessage(message: message),
                    if (message != null && showResend) const SizedBox(height: 8),
                    if (showResend) _ResendLine(resendIn: resendIn, onResend: onResend),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _actionGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: DilkiButton(
                label: l.reauthConfirm,
                loading: confirming,
                onPressed: complete && !locked && !busy ? onConfirm : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Resend code in 0:42" (13/500 Slate on a 19 px line, baseline 14 below the slot top), then a
/// Blue "Resend code" link once the wait is over.
class _ResendLine extends StatelessWidget {
  const _ResendLine({required this.resendIn, required this.onResend});

  final Duration resendIn;
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final seconds = (resendIn.inMilliseconds / 1000).ceil();
    if (seconds > 0) {
      final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
      return LineText(l.reauthResendIn(time), style: _notice500, baseline: 14);
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Tap(
        label: l.reauthResend,
        onTap: onResend,
        child: SizedBox(
          height: 44,
          child: LineText(
            l.reauthResend,
            style: _notice500.copyWith(weight: FontWeight.w600),
            baseline: 14,
            color: onResend == null ? AppColors.disabledText : AppColors.blue,
          ),
        ),
      ),
    );
  }
}

/// The code sheet before a code is there: sending (spinner), or the send failed (Try again).
class StepUpStatusView extends StatelessWidget {
  const StepUpStatusView({super.key, required this.onClose, this.onRetry});

  final VoidCallback onClose;

  /// Non-null when the send failed.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final retry = onRetry;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(bottom: _bottomGap(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTopBar(title: l.reauthTitle, onClose: onClose, closeLabel: l.reauthClose),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: retry == null
                  ? Semantics(liveRegion: true, child: FText(l.reauthSending, style: AppText.body))
                  : InlineMessage(message: l.reauthSendFailed),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 56,
              child: retry == null ? const Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)) : null,
            ),
            const SizedBox(height: 24),
            if (retry != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: DilkiButton(label: l.reauthTryAgain, kind: DilkiButtonKind.secondary, onPressed: retry),
              ),
          ],
        ),
      ),
    );
  }
}

/// 34.1 Biometric sheet: the centred H3 title, the 64 px fingerprint (tap to try again) and
/// "Use code instead".
class StepUpBiometricView extends StatelessWidget {
  const StepUpBiometricView({super.key, required this.onSensor, required this.onUseCode});

  final VoidCallback onSensor;
  final VoidCallback onUseCode;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(bottom: _bottomGap(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(
                header: true,
                child: FText(l.reauthBiometricTitle, style: AppText.h3, align: TextAlign.center),
              ),
            ),
            const SizedBox(height: 26),
            Center(
              child: Tap(
                label: l.reauthBiometricLabel,
                onTap: onSensor,
                child: const LucideIcon(LucideGlyph.fingerprint, size: 64, color: AppColors.blue),
              ),
            ),
            const SizedBox(height: 60),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: DilkiButton(label: l.reauthUseCode, kind: DilkiButtonKind.ghost, onPressed: onUseCode),
            ),
          ],
        ),
      ),
    );
  }
}
