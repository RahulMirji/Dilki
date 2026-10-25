import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/auth/phone/country_sheet.dart';
import 'package:frndu_mobile/features/auth/phone/phone_controller.dart';
import 'package:frndu_mobile/features/auth/phone/phone_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:frndu_mobile/shared/widgets/layout/keyboard_scroll.dart';
import 'package:go_router/go_router.dart';

/// 02 Phone Input.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _fieldKey = GlobalKey();
  final _scroll = ScrollController();
  final _keyboard = KeyboardOpenedNotifier();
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

  Future<void> _pickCountry() async {
    final s = ref.read(phoneControllerProvider);
    final priority = ref.read(remoteConfigProvider).value?.priorityCountries ?? const <String>[];
    final picked = await showCountrySheet(context, selected: s.country, priority: priority);
    if (picked == null || !mounted) return;
    _ctrl.selectCountry(picked);
    final formatted = NationalNumberFormatter(picked.isoCode).formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: _text.text,
        selection: TextSelection.collapsed(offset: _text.text.length),
      ),
    );
    _text.value = formatted;
    _ctrl.edit(NationalNumberFormatter.digitsOf(formatted.text));
  }

  Future<void> _send() async {
    _focus.unfocus();
    final args = await _ctrl.send(online: ref.read(onlineProvider).value ?? true);
    if (args != null && mounted) unawaited(context.push(AppRoutes.otp, extra: args));
  }

  String? _message(AppLocalizations l, PhoneFormState s) {
    if (s.showInvalid) return l.phoneInvalid;
    return switch (s.error) {
      SendRateLimited(:final until) => l.phoneRateLimited(formatCountdown(until.difference(ref.read(clockProvider)()))),
      SendFailed() => l.phoneSendFailed,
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
    _keyboard.update(context, () {
      if (_focus.hasFocus) scrollTargetToTop(_scroll, _fieldKey, gap: 48);
    });

    final country = s.country;
    final button = s.sending
        ? ButtonUi.loading
        : _ctrl.canSend(online: online)
        ? ButtonUi.enabled
        : ButtonUi.disabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: PhoneView(
          isoCode: country?.iso,
          dialCode: country?.dialCode,
          controller: _text,
          focusNode: _focus,
          fieldKey: _fieldKey,
          scrollController: _scroll,
          inputFormatters: [if (country != null) NationalNumberFormatter(country.isoCode)],
          message: _message(l, s),
          fieldError: s.showInvalid,
          offline: !online,
          button: button,
          onBack: () => context.pop(),
          onCountryTap: _pickCountry,
          onChanged: (v) => _ctrl.edit(NationalNumberFormatter.digitsOf(v)),
          onSend: _send,
          onTerms: () => context.push(AppRoutes.screen('68', reason: 'Default')),
          onPrivacy: () => context.push(AppRoutes.screen('68', reason: 'Privacy-Policy')),
        ),
      ),
    );
  }
}
