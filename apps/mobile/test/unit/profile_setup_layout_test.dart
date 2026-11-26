import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_view.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_controls.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

class _Form {
  final nickname = TextEditingController();
  final nicknameFocus = FocusNode();
  final nicknameKey = GlobalKey();
  final referral = TextEditingController();
  final referralFocus = FocusNode();
  final referralKey = GlobalKey();
  final scroll = ScrollController();
  int saves = 0, photos = 0, dates = 0, states = 0, backs = 0, referrals = 0;
  String lastNickname = '', lastReferral = '';

  void dispose() {
    nickname.dispose();
    nicknameFocus.dispose();
    referral.dispose();
    referralFocus.dispose();
    scroll.dispose();
  }

  Widget view({
    ButtonUi button = ButtonUi.enabled,
    ProfileBanner? banner,
    bool photoAvailable = true,
    bool referralOpen = false,
    bool filled = false,
    bool errors = false,
    bool optionsReady = true,
  }) => BasicProfileView(
    host: false,
    banner: banner,
    avatar: ProfileAvatarUi(rejected: errors),
    onPhoto: photoAvailable && optionsReady ? () => photos++ : null,
    nicknameEnabled: optionsReady,
    actionLabel: optionsReady ? null : lookupAppLocalizations(const Locale('en')).systemRetry,
    nicknameController: nickname,
    nicknameFocus: nicknameFocus,
    nicknameKey: nicknameKey,
    nicknameMax: optionsReady ? 20 : null,
    nicknameFormatters: [LengthLimitingTextInputFormatter(20)],
    nicknameError: errors ? 'Choose another nickname.' : null,
    dateOfBirth: filled ? '12 / 03 / 1998' : null,
    age: filled ? 28 : null,
    minAge: optionsReady ? 18 : null,
    stateName: filled ? 'Dadra and Nagar Haveli and Daman and Diu' : null,
    referralAvailable: referralOpen,
    referralOpen: referralOpen,
    referralController: referral,
    referralFocus: referralFocus,
    referralKey: referralKey,
    referralInvalid: errors,
    scrollController: scroll,
    button: button,
    onBack: () => backs++,
    onSave: () {
      nicknameFocus.unfocus();
      saves++;
    },
    onNicknameChanged: (value) => lastNickname = value,
    onDateOfBirth: () => dates++,
    onState: () {
      nicknameFocus.unfocus();
      states++;
    },
    onReferralToggle: () => referrals++,
    onReferralChanged: (value) => lastReferral = value,
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget view, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
  double keyboard = 0,
}) => pumpFrame(
  tester,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(resizeToAvoidBottomInset: false, body: view),
    ),
  ),
  size: size,
  locale: locale,
  keyboard: keyboard,
);

void main() {
  testWidgets('reference error state keeps the avatar centered and the entire form reachable', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    await _pump(tester, form.view(banner: ProfileBanner.error, optionsReady: false), size: const Size(420, 936));
    // The supplied 840 x 1872 reference is reviewed at 420 x 936 logical pixels.
    // Brand fonts and 56 dp controls stay shared with the app.
    final nickname = tester.getRect(find.byType(ProfileTextInput));
    expect(nickname.top, closeTo(416.5, 2));
    expect(nickname.left, 24);
    expect(tester.getRect(find.byType(ProfileStatusBanner)).height, 40);
    expect(tester.getRect(find.byType(ProfileSubmitButton)).top, closeTo(762.5, 8));
    expect(tester.getCenter(find.byType(DilkiAvatar)).dx, 210);
    expect(tester.getRect(find.byType(ProfileSubmitButton)).bottom, lessThan(902));
    final output = File('build/profile-review/reference-error.png')..parent.createSync(recursive: true);
    output.writeAsBytesSync(img.encodePng(await captureFrame(tester)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reference fields use consistent geometry and the rounded action follows the form', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    await _pump(tester, form.view(filled: true));
    for (final finder in [
      find.byType(ProfileTextInput),
      ...find.byType(ProfilePickerField).evaluate().map((e) => find.byWidget(e.widget)),
    ]) {
      expect(tester.getSize(finder).height, inInclusiveRange(56, 60));
    }
    expect(tester.getSize(find.byType(DilkiAvatar)), const Size(98, 98));
    expect(tester.getCenter(find.byType(DilkiAvatar)).dx, closeTo(390 / 2, 0.5));
    final label = lookupAppLocalizations(const Locale('en'));
    final action = tester.getRect(find.byType(ProfileSubmitButton));
    expect(action.height, 56);
    expect(action.top - tester.getRect(find.text(label.profileStateHelper)).bottom, closeTo(40, 1));
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.style!.backgroundColor!.resolve({}), Colors.transparent);
    expect(button.style!.elevation!.resolve({}), 0);
    expect(button.style!.shape!.resolve({}), isA<RoundedRectangleBorder>());
    expect(find.byType(DilkiTopBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo, picker, text and back interactions keep their existing callbacks', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    await _pump(tester, form.view());
    final label = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.bySemanticsLabel(label.profileAddPhoto));
    expect(form.photos, 1);
    expect(
      find.byWidgetPredicate((widget) => widget is LucideIcon && widget.glyph == LucideGlyph.pencil),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Aarav_22');
    expect(form.lastNickname, 'Aarav_22');
    await tester.enterText(find.byType(TextField), 'a' * 24);
    expect(form.lastNickname.length, 20);
    form.nicknameFocus.unfocus();
    await tester.pump();
    final pickers = find.byType(ProfilePickerField);
    await tester.ensureVisible(pickers.first);
    await tester.tap(pickers.first);
    await tester.ensureVisible(pickers.last);
    await tester.tap(pickers.last);
    expect([form.dates, form.states], [1, 1]);
    await tester.tap(find.byType(TopBarButton));
    expect(form.backs, 1);
  });

  testWidgets('photo editing stays unavailable without server rules', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    await _pump(tester, form.view(photoAvailable: false));
    final label = lookupAppLocalizations(const Locale('en')).profileAddPhoto;
    expect(find.bySemanticsLabel(label), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is LucideIcon && widget.glyph == LucideGlyph.pencil),
      findsOneWidget,
    );
    final control = tester.widget<Semantics>(
      find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == label),
    );
    expect(control.properties.enabled, isFalse);
    await tester.tap(find.byType(DilkiAvatar));
    expect(form.photos, 0);
  });

  for (final banner in ProfileBanner.values) {
    testWidgets('$banner sits between navigation and the introduction', (tester) async {
      final form = _Form();
      addTearDown(form.dispose);
      await _pump(tester, form.view(banner: banner));
      final label = lookupAppLocalizations(const Locale('en'));
      final feedback = tester.getRect(find.byType(ProfileStatusBanner));
      expect(feedback.top, greaterThanOrEqualTo(tester.getRect(find.byType(DilkiTopBar)).bottom));
      expect(feedback.bottom, lessThan(tester.getRect(find.text(label.profileTitle)).top));
      expect(feedback.height, lessThanOrEqualTo(56));
      final semantics = tester.widget<Semantics>(
        find.descendant(of: find.byType(ProfileStatusBanner), matching: find.byType(Semantics)).first,
      );
      expect(semantics.properties.liveRegion, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('disabled and saving actions block duplicate submissions', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    for (final button in [ButtonUi.disabled, ButtonUi.loading]) {
      await _pump(tester, form.view(button: button));
      await tester.ensureVisible(find.byType(ProfileSubmitButton));
      await tester.tap(find.byType(ProfileSubmitButton));
      expect(form.saves, 0);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    }
    expect(find.byType(DilkiSpinner), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets('form and save stay reachable at $size with text scale $scale', (tester) async {
      final form = _Form();
      addTearDown(form.dispose);
      await _pump(
        tester,
        form.view(filled: true, referralOpen: true, errors: true, banner: ProfileBanner.error),
        size: size,
        textScale: scale,
      );
      expect(tester.getCenter(find.byType(DilkiAvatar)).dx, closeTo(size.width / 2, 0.5));
      final action = find.byType(ProfileSubmitButton);
      await tester.ensureVisible(action);
      await tester.pump();
      final rect = tester.getRect(action);
      expect(rect.left, greaterThanOrEqualTo(24));
      expect(rect.right, lessThanOrEqualTo(size.width - 24));
      expect(rect.bottom, lessThanOrEqualTo(size.height - 34));
      expect(rect.width, lessThanOrEqualTo(472));
      await tester.tap(action);
      expect(form.saves, 1);
      expect(tester.takeException(), isNull);
    });
  }

  for (final code in ['en', 'hi', 'kn', 'ta', 'te']) {
    testWidgets('$code keeps large translated text within the form', (tester) async {
      final form = _Form();
      addTearDown(form.dispose);
      final locale = Locale(code);
      await _pump(
        tester,
        form.view(referralOpen: true, banner: ProfileBanner.error),
        size: const Size(320, 640),
        locale: locale,
        textScale: 1.5,
      );
      await tester.ensureVisible(find.byType(ProfileSubmitButton));
      await tester.tap(find.byType(ProfileSubmitButton));
      expect(form.saves, 1);
      expect(find.text(lookupAppLocalizations(locale).profileTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('referral entry and action remain above the keyboard in a short viewport', (tester) async {
    final form = _Form();
    addTearDown(form.dispose);
    const size = Size(360, 640);
    const keyboard = 280.0;
    await _pump(tester, form.view(referralOpen: true), size: size, keyboard: keyboard);
    final referral = find.byType(TextField).last;
    await tester.ensureVisible(referral);
    await tester.enterText(referral, 'FRN123');
    expect(form.lastReferral, 'FRN123');
    expect(tester.getRect(referral).bottom, lessThanOrEqualTo(size.height - keyboard));
    final action = find.byType(ProfileSubmitButton);
    await tester.ensureVisible(action);
    await tester.pump();
    expect(tester.getRect(action).bottom, lessThanOrEqualTo(size.height - keyboard));
    await tester.tap(action);
    expect(form.saves, 1);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['picker', 'submit']) {
    testWidgets('a focused nickname does not move the $action before pointer-up', (tester) async {
      final form = _Form();
      addTearDown(form.dispose);
      await _pump(
        tester,
        ListenableBuilder(
          listenable: form.nicknameFocus,
          builder: (context, _) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(viewInsets: EdgeInsets.only(bottom: form.nicknameFocus.hasFocus ? 280 : 0)),
            child: form.view(),
          ),
        ),
        size: const Size(360, 640),
      );
      await tester.showKeyboard(find.byType(TextField).first);
      await tester.pump();
      final target = action == 'picker' ? find.byType(ProfilePickerField).last : find.byType(ProfileSubmitButton);
      await tester.ensureVisible(target);
      final before = tester.getRect(target);
      final gesture = await tester.startGesture(before.center);
      await tester.pump();
      expect(form.nicknameFocus.hasFocus, isTrue);
      expect(tester.getRect(target), before);
      await gesture.up();
      await tester.pump();
      expect(action == 'picker' ? form.states : form.saves, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('saving exposes one labeled disabled button to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    final form = _Form();
    addTearDown(form.dispose);
    await _pump(tester, form.view(button: ButtonUi.loading));
    await tester.ensureVisible(find.byType(ProfileSubmitButton));
    await tester.pump();
    try {
      final node = tester.getSemantics(find.byType(ProfileSubmitButton));
      expect(node.label, lookupAppLocalizations(const Locale('en')).profileCompleteSetup);
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      expect(node.flagsCollection.isLiveRegion, isTrue);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    } finally {
      semantics.dispose();
    }
  });
}
