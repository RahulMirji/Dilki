import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/auth/phone/phone_controller.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart';
import 'package:dilki_mobile/features/auth/phone/sign_in_country.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 02 Phone Input. India only: the country segment shows +91 and opens nothing.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, this.showBack = true});

  final bool showBack;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _fieldKey = GlobalKey();
  final _scroll = ScrollController();
  Timer? _ticker;

  PhoneController get _ctrl => ref.read(phoneControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _ctrl.blurred();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _syncTicker(PhoneFormState s) {
    final limited = s.error is SendRateLimited;
    if (limited && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        _ctrl.tick();
        if (mounted) setState(() {});
      });
    } else if (!limited && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  Future<void> _send() async {
    _focus.unfocus();
    final args = await _ctrl.send(online: ref.read(onlineProvider).value ?? true);
    if (args != null && mounted) unawaited(context.push(args.location));
    if (args == null && mounted) {
      // Reveal validation and request feedback inside the fixed action layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          unawaited(
            _scroll.animateTo(
              _scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
            ),
          );
        }
      });
    }
  }

  String? _message(AppLocalizations l, PhoneFormState s) {
    if (s.showInvalid) return l.phoneInvalid;
    return switch (s.error) {
      SendRateLimited(:final until) => l.phoneRateLimited(formatCountdown(until.difference(ref.read(clockProvider)()))),
      SendFailed(:final failure) => FailureMessage.resolve(l, title: l.phoneSendFailed, failure: failure).body,
      NumberBlocked() => l.phoneBlocked,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(phoneControllerProvider);
    final online = isOnline(ref);
    _syncTicker(s);

    // Keep the action visible and tappable; the controller validates each submission.
    final button = s.sending ? ButtonUi.loading : ButtonUi.enabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: PhoneView(
          isoCode: SignInCountry.iso,
          dialCode: SignInCountry.dialCode,
          controller: _text,
          focusNode: _focus,
          fieldKey: _fieldKey,
          scrollController: _scroll,
          inputFormatters: [NationalNumberFormatter(SignInCountry.isoCode)],
          message: _message(l, s),
          fieldError: s.showInvalid,
          offline: !online,
          button: button,
          onBack: () => context.backToPrevious(),
          showBack: widget.showBack,
          onLanguage: () => showLanguageSheet(context),
          onChanged: (v) => _ctrl.edit(NationalNumberFormatter.digitsOf(v)),
          onSend: _send,
          onTerms: () => context.push(AppRoutes.screen('68', reason: 'Default')),
          onPrivacy: () => context.push(AppRoutes.screen('68', reason: 'Privacy-Policy')),
        ),
      ),
    );
  }
}
