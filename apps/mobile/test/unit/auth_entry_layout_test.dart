import 'dart:io';

import 'package:dilki_mobile/features/auth/otp/otp_view.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/login_art.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(390, 844), const Size(448, 997)]) {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('phone and OTP actions align at $size in ${locale.languageCode}', (tester) async {
        final phone = TextEditingController();
        final code = TextEditingController();
        final focus = FocusNode();
        final scroll = ScrollController();
        addTearDown(phone.dispose);
        addTearDown(code.dispose);
        addTearDown(focus.dispose);
        addTearDown(scroll.dispose);
        final l = lookupAppLocalizations(locale);

        Future<void> render(Widget view, {double keyboard = 0}) => pumpFrame(
          tester,
          Scaffold(resizeToAvoidBottomInset: false, body: view),
          size: size,
          locale: locale,
          keyboard: keyboard,
        );
        final phoneView = PhoneView(
          isoCode: 'IN',
          dialCode: '91',
          controller: phone,
          focusNode: focus,
          fieldKey: GlobalKey(),
          message: null,
          fieldError: false,
          offline: false,
          button: ButtonUi.enabled,
          onBack: () {},
          onChanged: (_) {},
          onSend: () {},
          onTerms: () {},
          onPrivacy: () {},
        );
        OtpView otpView() => OtpView(
          phoneDisplay: '+91 98765 43210',
          length: 6,
          controller: code,
          focusNode: focus,
          titleKey: GlobalKey(),
          scrollController: scroll,
          fieldState: OtpFieldState.normal,
          message: null,
          resend: const ResendCountdown('00:42'),
          offline: false,
          button: ButtonUi.enabled,
          toast: null,
          onBack: () {},
          onChangeNumber: () {},
          onChanged: (_) {},
          onResend: () {},
          onVerify: () {},
        );
        await render(phoneView);
        final closedAction = tester.getRect(find.byType(DilkiButton));
        await tester.pumpWidget(const SizedBox());
        await render(otpView());
        expect(tester.getRect(find.byType(DilkiButton)), closedAction);
        expect(
          find.byWidgetPredicate(
            (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == LoginArt.hero,
          ),
          findsOneWidget,
        );
        expect(find.text(l.changeNumber), findsOneWidget);
        expect(find.text(l.otpResendIn('00:42')), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (size.width == 390 && locale.languageCode == 'en') {
          final image = await captureFrame(tester);
          File('build/login-preview/otp-expanded.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(img.encodePng(image));
        }
        await tester.pumpWidget(const SizedBox());

        await render(phoneView, keyboard: 280);
        final openAction = tester.getRect(find.byType(DilkiButton));
        await tester.pumpWidget(const SizedBox());
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await render(otpView(), keyboard: 280);
        focus.requestFocus();
        await tester.pump();
        await tester.ensureVisible(find.byType(OtpField));
        await tester.pumpAndSettle();
        final action = tester.getRect(find.byType(DilkiButton));
        final field = tester.getRect(find.byType(OtpField));
        expect(action, openAction);
        expect(action.bottom, closeTo(size.height - 280 - 5, 0.01));
        expect(field.top, greaterThanOrEqualTo(0));
        expect(field.bottom, lessThanOrEqualTo(action.top));
        expect(focus.hasFocus, isTrue);
        expect(tester.takeException(), isNull);
        if (size.width == 390 && locale.languageCode == 'en') {
          final image = await captureFrame(tester);
          File('build/login-preview/otp-keyboard.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(img.encodePng(image));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('OTP actions keep countdown, lockout and loading guards', (tester) async {
    final code = TextEditingController();
    final focus = FocusNode();
    final scroll = ScrollController();
    addTearDown(code.dispose);
    addTearDown(focus.dispose);
    addTearDown(scroll.dispose);
    final l = lookupAppLocalizations(const Locale('en'));
    var verifies = 0, resends = 0, changes = 0, languages = 0;
    Future<void> render({
      ButtonUi button = ButtonUi.disabled,
      ResendUi resend = const ResendCountdown('00:42'),
      OtpFieldState state = OtpFieldState.normal,
      int? length = 6,
      String? message,
    }) => pumpFrame(
      tester,
      Scaffold(
        resizeToAvoidBottomInset: false,
        body: OtpView(
          phoneDisplay: '+91 98765 43210',
          length: length,
          controller: code,
          focusNode: focus,
          titleKey: GlobalKey(),
          scrollController: scroll,
          fieldState: state,
          message: message,
          resend: resend,
          offline: false,
          button: button,
          toast: null,
          onBack: () {},
          onChangeNumber: () => changes++,
          onChanged: (_) {},
          onResend: () => resends++,
          onVerify: () => verifies++,
          onLanguage: () => languages++,
        ),
      ),
    );
    await render();
    final action = find.byType(DilkiButton);
    final initialRect = tester.getRect(action);
    await tester.tap(action);
    expect(verifies, 0);
    expect(find.text(l.otpResend), findsNothing);
    await tester.tap(find.text(l.changeNumber));
    expect(changes, 1);
    await tester.tap(find.text('English'));
    expect(languages, 1);

    await render(button: ButtonUi.enabled, resend: const ResendAvailable());
    expect(tester.getRect(action), initialRect);
    await tester.tap(find.text(l.otpResend));
    expect(resends, 1);
    await tester.tap(action);
    expect(verifies, 1);
    await render(button: ButtonUi.loading, resend: const ResendSending());
    await tester.tap(action);
    expect(verifies, 1);

    await render(resend: const ResendHidden(), state: OtpFieldState.disabled, message: l.otpLocked('00:30'));
    expect(find.text(l.otpResend), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    await tester.tap(action);
    expect(verifies, 1);
    await render(length: null, resend: const ResendHidden(), state: OtpFieldState.disabled, message: l.genericError);
    expect(find.byType(OtpField), findsNothing);
    await tester.tap(action);
    expect(verifies, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('OTP code and focused input survive keyboard layout changes', (tester) async {
    final code = TextEditingController(text: '482');
    final focus = FocusNode();
    final scroll = ScrollController();
    addTearDown(code.dispose);
    addTearDown(focus.dispose);
    addTearDown(scroll.dispose);
    final view = OtpView(
      phoneDisplay: '+91 98765 43210',
      length: 6,
      controller: code,
      focusNode: focus,
      titleKey: GlobalKey(),
      scrollController: scroll,
      fieldState: OtpFieldState.normal,
      message: null,
      resend: const ResendCountdown('00:42'),
      offline: false,
      button: ButtonUi.disabled,
      toast: null,
      onBack: () {},
      onChangeNumber: () {},
      onChanged: (_) {},
      onResend: () {},
      onVerify: () {},
    );
    await pumpFrame(tester, Scaffold(resizeToAvoidBottomInset: false, body: view));
    focus.requestFocus();
    await tester.pump();
    final inputState = tester.state(find.byType(EditableText));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280 * frameScale);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.state(find.byType(EditableText)), same(inputState));
    expect(code.text, '482');
    expect(focus.hasFocus, isTrue);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(tester.state(find.byType(EditableText)), same(inputState));
    expect(code.text, '482');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
