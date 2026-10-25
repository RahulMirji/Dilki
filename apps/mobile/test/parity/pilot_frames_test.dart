@Tags(['parity'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/auth/otp/otp_view.dart';
import 'package:frndu_mobile/features/auth/phone/countries.dart';
import 'package:frndu_mobile/features/auth/phone/country_sheet.dart';
import 'package:frndu_mobile/features/auth/phone/phone_view.dart';
import 'package:frndu_mobile/features/welcome/language_sheet.dart';
import 'package:frndu_mobile/features/welcome/splash_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:frndu_mobile/shared/widgets/layout/keyboard_scroll.dart';

import '../support/frame_harness.dart';

// Test fixtures (sample data lives only under test/).
const _number = '98765 43210';
const _display = '+91 98765 43210';
final _india = CountryCatalog.byIso('IN')!;
const _priority = ['IN', 'AE', 'US', 'GB', 'SA', 'SG', 'AU', 'CA', 'NP'];

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

void _noop() {}

Widget _splash(SplashPhase phase) => SplashView(
  phase: phase,
  languageLabel: lookupAppLocalizations(const Locale('en')).languageNativeName,
  onGetStarted: _noop,
  onLanguage: _noop,
  onTerms: _noop,
  onPrivacy: _noop,
);

/// A sheet over its screen, as the modal route draws it: scrim, then the sheet at the bottom.
Widget _withSheet(Widget screen, Widget sheet) => Stack(
  fit: StackFit.expand,
  children: [
    screen,
    ColoredBox(color: AppColors.scrim),
    Align(alignment: Alignment.bottomCenter, child: sheet),
  ],
);

class _Phone {
  _Phone({this.focused = false});

  final controller = TextEditingController();
  final focus = FocusNode();
  final key = GlobalKey();
  final scroll = ScrollController();
  final bool focused;

  Widget view({String? message, bool fieldError = false, bool offline = false, ButtonUi button = ButtonUi.disabled}) =>
      PhoneView(
        isoCode: _india.iso,
        dialCode: _india.dialCode,
        controller: controller,
        focusNode: focus,
        fieldKey: key,
        scrollController: scroll,
        message: message,
        fieldError: fieldError,
        offline: offline,
        button: button,
        onBack: _noop,
        onCountryTap: _noop,
        onChanged: (_) {},
        onSend: _noop,
        onTerms: _noop,
        onPrivacy: _noop,
      );
}

Future<void> _pumpPhone(WidgetTester tester, String frame, _Phone p, Widget view, {double keyboard = 0}) async {
  await pumpFrame(tester, _scaffold(view), keyboard: keyboard);
  if (p.focused) {
    p.focus.requestFocus();
    await tester.pump();
    await tester.pump();
  }
  if (keyboard > 0) {
    scrollTargetToTop(p.scroll, p.key, gap: 48, animate: false);
    await tester.pump();
  }
  await expectParity(tester, frame, masks: keyboard > 0 ? const [keyboardMask] : const []);
}

class _Otp {
  _Otp(String digits, {this.focused = false}) {
    controller.text = digits;
  }

  final controller = TextEditingController();
  final focus = FocusNode();
  final key = GlobalKey();
  final scroll = ScrollController();
  final bool focused;

  Widget view({
    OtpFieldState state = OtpFieldState.normal,
    String? message,
    ResendUi resend = const ResendCountdown('00:42'),
    bool offline = false,
    ButtonUi button = ButtonUi.disabled,
    String? toast,
  }) => OtpView(
    phoneDisplay: _display,
    length: 6,
    controller: controller,
    focusNode: focus,
    titleKey: key,
    scrollController: scroll,
    fieldState: state,
    message: message,
    resend: resend,
    offline: offline,
    button: button,
    toast: toast,
    onBack: _noop,
    onChangeNumber: _noop,
    onChanged: (_) {},
    onResend: _noop,
    onVerify: _noop,
  );
}

Future<void> _pumpOtp(WidgetTester tester, String frame, _Otp o, Widget view, {double keyboard = 0}) async {
  await pumpFrame(tester, _scaffold(view), keyboard: keyboard);
  if (o.focused) {
    o.focus.requestFocus();
    await tester.pump();
    await tester.pump();
  }
  if (keyboard > 0) {
    scrollTargetToTop(o.scroll, o.key, gap: 2, animate: false);
    await tester.pump();
  }
  await expectParity(tester, frame, masks: keyboard > 0 ? const [keyboardMask] : const []);
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('01 Splash & Welcome', () {
    testWidgets('Loading', (t) async {
      await pumpFrame(t, _scaffold(_splash(SplashPhase.loading)));
      await expectParity(t, '01_Splash-Welcome_Loading');
    });
    testWidgets('Ready', (t) async {
      await pumpFrame(t, _scaffold(_splash(SplashPhase.ready)));
      await expectParity(t, '01_Splash-Welcome_Ready');
    });
    testWidgets('Low-Power', (t) async {
      await pumpFrame(t, _scaffold(_splash(SplashPhase.ready)));
      await expectParity(t, '01_Splash-Welcome_Low-Power');
    });
  });

  group('01.1 Language Sheet', () {
    Widget sheet({required Locale current, Locale? pressed, Locale? switching}) => _scaffold(
      _withSheet(
        _splash(SplashPhase.ready),
        LanguageSheetView(
          title: en.languageSheetTitle,
          current: current,
          pressed: pressed,
          switching: switching,
          onSelect: (_) {},
        ),
      ),
    );
    testWidgets('English-Selected', (t) async {
      await pumpFrame(t, sheet(current: const Locale('en')));
      await expectParity(t, '01.1_Language-Sheet_English-Selected');
    });
    testWidgets('Hindi-Selected', (t) async {
      await pumpFrame(t, sheet(current: const Locale('hi')));
      await expectParity(t, '01.1_Language-Sheet_Hindi-Selected');
    });
    testWidgets('Pressed', (t) async {
      await pumpFrame(t, sheet(current: const Locale('en'), pressed: const Locale('hi')));
      await expectParity(t, '01.1_Language-Sheet_Pressed');
    });
    testWidgets('Switching-Loading', (t) async {
      await pumpFrame(t, sheet(current: const Locale('en'), switching: const Locale('hi')));
      await expectParity(t, '01.1_Language-Sheet_Switching-Loading');
    });
  });

  group('02 Phone Input', () {
    testWidgets('Empty', (t) async {
      final p = _Phone();
      await _pumpPhone(t, '02_Phone-Input_Empty', p, p.view());
    });
    testWidgets('Focused', (t) async {
      final p = _Phone(focused: true);
      await _pumpPhone(t, '02_Phone-Input_Focused', p, p.view());
    });
    testWidgets('Filled-Valid', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(t, '02_Phone-Input_Filled-Valid', p, p.view(button: ButtonUi.enabled));
    });
    testWidgets('Invalid-Number', (t) async {
      final p = _Phone()..controller.text = '98765 4321';
      await _pumpPhone(t, '02_Phone-Input_Invalid-Number', p, p.view(message: en.phoneInvalid, fieldError: true));
    });
    testWidgets('Rate-Limited', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(t, '02_Phone-Input_Rate-Limited', p, p.view(message: en.phoneRateLimited('04:59')));
    });
    testWidgets('Send-Failed', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(
        t,
        '02_Phone-Input_Send-Failed',
        p,
        p.view(message: en.phoneSendFailed, button: ButtonUi.enabled),
      );
    });
    testWidgets('Blocked-Number', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(t, '02_Phone-Input_Blocked-Number', p, p.view(message: en.phoneBlocked));
    });
    testWidgets('Sending', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(t, '02_Phone-Input_Sending', p, p.view(button: ButtonUi.loading));
    });
    testWidgets('Offline', (t) async {
      final p = _Phone()..controller.text = _number;
      await _pumpPhone(t, '02_Phone-Input_Offline', p, p.view(offline: true));
    });
    testWidgets('Country-Picker', (t) async {
      final p = _Phone()..controller.text = _number;
      await pumpFrame(
        t,
        _scaffold(_withSheet(p.view(button: ButtonUi.enabled), CountrySheet(selected: _india, priority: _priority))),
      );
      // Declared deviations (test/parity/README.md): real flag artwork instead of the frame's
      // gray ISO plates, and the full country list instead of 8 sample rows, so a 9th row
      // shows below Canada.
      await expectParity(
        t,
        '02_Phone-Input_Country-Picker',
        masks: [
          for (var row = 0; row < 8; row++) Rect.fromLTWH(24, 374 + row * 56.0, 24, 16),
          const Rect.fromLTWH(0, 802, 390, 42),
        ],
      );
    });
    testWidgets('Keyboard-Open', (t) async {
      final p = _Phone(focused: true)..controller.text = '98765';
      await _pumpPhone(t, '02_Phone-Input_Keyboard-Open', p, p.view(), keyboard: 291);
    });
  });

  group('03 SMS OTP', () {
    testWidgets('Empty', (t) async {
      final o = _Otp('', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Empty', o, o.view());
    });
    testWidgets('Partly-Filled', (t) async {
      final o = _Otp('482', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Partly-Filled', o, o.view());
    });
    testWidgets('Complete', (t) async {
      final o = _Otp('482913');
      await _pumpOtp(t, '03_SMS-OTP_Complete', o, o.view(button: ButtonUi.enabled));
    });
    testWidgets('Verifying', (t) async {
      final o = _Otp('482913');
      await _pumpOtp(t, '03_SMS-OTP_Verifying', o, o.view(button: ButtonUi.loading));
    });
    testWidgets('Wrong-Code', (t) async {
      final o = _Otp('482193');
      await _pumpOtp(t, '03_SMS-OTP_Wrong-Code', o, o.view(state: OtpFieldState.error, message: en.otpWrong));
    });
    testWidgets('Lockout', (t) async {
      final o = _Otp('');
      await _pumpOtp(
        t,
        '03_SMS-OTP_Lockout',
        o,
        o.view(state: OtpFieldState.disabled, message: en.otpLocked('09:59'), resend: const ResendHidden()),
      );
    });
    testWidgets('Resend-Available', (t) async {
      final o = _Otp('', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Resend-Available', o, o.view(resend: const ResendAvailable()));
    });
    testWidgets('Resend-Sending', (t) async {
      final o = _Otp('', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Resend-Sending', o, o.view(resend: const ResendSending()));
    });
    testWidgets('Code-Sent-Toast', (t) async {
      final o = _Otp('', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Code-Sent-Toast', o, o.view(toast: en.otpCodeSent));
    });
    testWidgets('Code-Expired', (t) async {
      final o = _Otp('482913');
      await _pumpOtp(
        t,
        '03_SMS-OTP_Code-Expired',
        o,
        o.view(state: OtpFieldState.error, message: en.otpExpired, resend: const ResendAvailable()),
      );
    });
    testWidgets('Offline', (t) async {
      final o = _Otp('482', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Offline', o, o.view(offline: true));
    });
    testWidgets('Keyboard-Open', (t) async {
      final o = _Otp('48', focused: true);
      await _pumpOtp(t, '03_SMS-OTP_Keyboard-Open', o, o.view(), keyboard: 291);
    });
  });
}
