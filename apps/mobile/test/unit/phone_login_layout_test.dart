import 'dart:io';

import 'package:dilki_mobile/features/auth/phone/phone_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
import 'package:dilki_mobile/shared/widgets/legal_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

void main() {
  testWidgets('small-window keyboard transition retains artwork and a 5 px action gap', (tester) async {
    final text = TextEditingController(text: '98765 43210');
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await pumpFrame(
      tester,
      Scaffold(resizeToAvoidBottomInset: false, body: _view(text, focus)),
      size: const Size(320, 568),
      reduceMotion: false,
    );
    focus.requestFocus();
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280 * frameScale);
    for (var frame = 0; frame < 16; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(find.byType(DilkiButton)).bottom, closeTo(283, 0.01));
      expect(tester.takeException(), isNull);
    }
    expect(focus.hasFocus, isTrue);
    expect(text.text, '98765 43210');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('art stays visible and phone focus survives keyboard opening and closing', (tester) async {
    final text = TextEditingController(text: '98765 43210');
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    var languages = 0;
    await pumpFrame(
      tester,
      Scaffold(resizeToAvoidBottomInset: false, body: _view(text, focus, onLanguage: () => languages++)),
      reduceMotion: false,
    );
    final art = find.byKey(const ValueKey('phone-login-art'));
    final title = find.text(lookupAppLocalizations(const Locale('en')).phoneTitle);
    expect(title, findsOneWidget);
    final fieldState = tester.state(find.byType(EditableText));
    final closedArtHeight = tester.getSize(art).height;
    expect(tester.getSize(art).height, greaterThan(200));
    expect(tester.getRect(art).top, 0);
    expect(tester.getSize(art).height, lessThanOrEqualTo(844 * 0.40 + 32));
    expect(tester.widget(find.byKey(const ValueKey('phone-login-image-clip'))), isA<ClipRect>());
    final panel = find.byKey(const ValueKey('phone-login-panel'));
    expect(tester.widget<ClipRRect>(panel).borderRadius, const BorderRadius.vertical(top: Radius.circular(32)));
    expect(tester.getRect(art).bottom - tester.getRect(panel).top, closeTo(32, 0.01));
    expect(tester.getRect(title).bottom, lessThan(tester.getRect(find.byType(PhoneField)).top));
    expect(tester.getRect(find.byType(PhoneField)).bottom, lessThan(tester.getRect(find.byType(DilkiButton)).top));
    expect(find.byType(LegalLine), findsOneWidget);
    final image = await captureFrame(tester);
    File('build/login-preview/expanded.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(img.encodePng(image));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getSize(art).height, greaterThan(200));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280 * frameScale);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getSize(art).height, greaterThan(150));
    expect(tester.getSize(art).height, lessThan(closedArtHeight));
    expect(tester.getRect(find.byType(DilkiButton)).bottom, closeTo(559, 0.01));
    expect(tester.state(find.byType(EditableText)), same(fieldState));
    expect(text.text, '98765 43210');
    expect(focus.hasFocus, isTrue);
    expect(title, findsOneWidget);
    expect(find.text(lookupAppLocalizations(const Locale('en')).phoneDescription), findsOneWidget);
    focus.unfocus();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getSize(art).height, greaterThan(200));
    expect(title, findsOneWidget);
    await tester.tap(find.byType(LanguagePill));
    expect(languages, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [const Size(320, 568), const Size(390, 844), const Size(448, 997)]) {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('Get OTP stays tappable above keyboard at $size in ${locale.languageCode}', (tester) async {
        final text = TextEditingController(text: '98765 43210');
        final focus = FocusNode();
        final scroll = ScrollController();
        addTearDown(text.dispose);
        addTearDown(focus.dispose);
        addTearDown(scroll.dispose);
        var sends = 0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final l = lookupAppLocalizations(locale);
        await pumpFrame(
          tester,
          Scaffold(
            resizeToAvoidBottomInset: false,
            body: _view(text, focus, message: l.phoneInvalid, onSend: () => sends++, scrollController: scroll),
          ),
          size: size,
          locale: locale,
        );
        expect(find.text(l.phoneTitle), findsOneWidget);
        await tester.ensureVisible(find.byType(PhoneField));
        await tester.tap(find.byType(TextField));
        await tester.pump();
        tester.view.viewInsets = const FakeViewPadding(bottom: 280 * frameScale);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(l.phoneTitle), findsOneWidget);
        expect(find.text(l.phoneDescription), findsOneWidget);
        expect(focus.hasFocus, isTrue);
        expect(text.text, '98765 43210');
        final button = find.byType(DilkiButton);
        final rect = tester.getRect(button);
        final field = tester.getRect(find.byType(PhoneField));
        expect(field.top, greaterThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('phone-login-panel'))).top));
        expect(field.bottom, lessThanOrEqualTo(rect.top - 16));
        expect(rect.bottom, closeTo(size.height - 280 - 5, 0.01));
        expect(tester.getSize(find.byKey(const ValueKey('phone-login-art'))).height, greaterThan(0));
        expect(rect.top, greaterThanOrEqualTo(47));
        await tester.tap(button);
        expect(sends, 1);
        expect(tester.takeException(), isNull);
        if (size.width == 390 && locale.languageCode == 'en') {
          final image = await captureFrame(tester);
          File('build/login-preview/keyboard.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(img.encodePng(image));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('button disabled/loading states keep OTP sends single and guarded', (tester) async {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    var sends = 0;
    for (final state in [ButtonUi.disabled, ButtonUi.loading]) {
      await pumpFrame(
        tester,
        Material(
          child: _view(text, focus, button: state, onSend: () => sends++),
        ),
      );
      await tester.tap(find.byType(DilkiButton));
      await tester.pump();
      expect(sends, 0);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}

Widget _view(
  TextEditingController text,
  FocusNode focus, {
  String? message,
  VoidCallback? onSend,
  VoidCallback? onLanguage,
  ScrollController? scrollController,
  ButtonUi button = ButtonUi.enabled,
}) => PhoneView(
  isoCode: 'IN',
  dialCode: '91',
  controller: text,
  focusNode: focus,
  scrollController: scrollController,
  fieldKey: GlobalKey(),
  message: message,
  fieldError: message != null,
  offline: false,
  button: button,
  showBack: false,
  onBack: () {},
  onChanged: (_) {},
  onSend: onSend ?? () {},
  onLanguage: onLanguage ?? () {},
  onTerms: () {},
  onPrivacy: () {},
);
