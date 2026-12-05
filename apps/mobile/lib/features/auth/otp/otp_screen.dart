import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/otp/otp_controller.dart';
import 'package:dilki_mobile/features/auth/otp/otp_view.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/layout/keyboard_scroll.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 03 SMS OTP.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.args});

  final OtpArgs args;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _titleKey = GlobalKey();
  final _scroll = ScrollController();
  final _keyboard = KeyboardOpenedNotifier();
  Timer? _ticker;
  Timer? _toastTimer;
  bool _toastVisible = false;

  OtpController get _ctrl => ref.read(otpControllerProvider(widget.args).notifier);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _ctrl.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _toastTimer?.cancel();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _verify(int length) async {
    final session = await _ctrl.verify(online: ref.read(onlineProvider).value ?? true, length: length);
    if (session != null && mounted) goToSession(context, ref, session);
  }

  void _showToast() {
    _toastTimer?.cancel();
    setState(() => _toastVisible = true);
    _toastTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = otpControllerProvider(widget.args);
    final s = ref.watch(provider);
    ref.listen(provider.select((v) => v.sentAgain), (_, _) => _showToast());
    ref.listen(provider.select((v) => v.digits), (_, digits) {
      if (_text.text != digits) _text.text = digits;
    });
    _keyboard.update(context, () {
      if (_focus.hasFocus) scrollTargetToTop(_scroll, _titleKey, gap: 2);
    });

    final online = isOnline(ref);
    final length = ref.watch(remoteConfigProvider).value?.otpLength;
    final now = ref.read(clockProvider)();
    final problem = s.problem;

    final String? message = switch (problem) {
      OtpWrong() => l.otpWrong,
      OtpExpired() => l.otpExpired,
      OtpLocked(:final until) => l.otpLocked(formatCountdown(until.difference(now))),
      OtpResendLimited(:final until) => l.otpLocked(formatCountdown(until.difference(now))),
      OtpRequestFailed(:final failure) => FailureMessage.resolve(l, title: l.otpTitle, failure: failure).body,
      null => length == null ? l.genericError : null,
    };
    final fieldState = switch (problem) {
      OtpWrong() || OtpExpired() => OtpFieldState.error,
      OtpLocked() => OtpFieldState.disabled,
      _ => length == null ? OtpFieldState.disabled : OtpFieldState.normal,
    };
    final ResendUi resend = problem is OtpLocked || problem is OtpResendLimited
        ? const ResendHidden()
        : s.resending
        ? const ResendSending()
        : s.resendAt.isAfter(now)
        ? ResendCountdown(formatCountdown(s.resendAt.difference(now)))
        : const ResendAvailable();
    final button = s.verifying
        ? ButtonUi.loading
        : length != null && _ctrl.canVerify(online: online, length: length)
        ? ButtonUi.enabled
        : ButtonUi.disabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: OtpView(
          phoneDisplay: widget.args.display,
          length: length,
          controller: _text,
          focusNode: _focus,
          titleKey: _titleKey,
          scrollController: _scroll,
          fieldState: fieldState,
          message: message,
          resend: resend,
          offline: !online,
          button: button,
          toast: _toastVisible ? l.otpCodeSent : null,
          onBack: () => context.backToPrevious(),
          onChangeNumber: () => context.backToPrevious(),
          onChanged: _ctrl.edit,
          onResend: () => unawaited(_ctrl.resend()),
          onVerify: length == null ? null : () => unawaited(_verify(length)),
        ),
      ),
    );
  }
}
