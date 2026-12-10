import 'package:dilki_mobile/core/routing/navigation_history.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/otp/otp_view.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/otp_field.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart';
import 'package:dilki_mobile/shared/widgets/layout/onboarding_form.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const _session = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
);

class _MountCounter extends StatefulWidget {
  const _MountCounter(this.onMount);
  final VoidCallback onMount;
  @override
  State<_MountCounter> createState() => _MountCounterState();
}

class _MountCounterState extends State<_MountCounter> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  test('back history includes go transitions and truncates a return without a loop', () {
    final history = NavigationHistory();
    addTearDown(history.dispose);
    for (final path in ['/screen/13', '/screen/40', '/screen/40.1']) {
      history.record(Uri.parse(path));
    }
    expect(history.previous(_session), Uri.parse('/screen/40'));
    history.record(Uri.parse('/screen/40'));
    expect(history.previous(_session), Uri.parse('/screen/13'));
    history.record(Uri.parse('/screen/13'));
    expect(history.previous(_session), isNull);
  });

  test('back history filters old account routes after sign-out and required gates', () {
    final history = NavigationHistory();
    addTearDown(history.dispose);
    for (final path in ['/phone', '/screen/13', '/screen/40']) {
      history.record(Uri.parse(path));
    }
    expect(history.previous(null), Uri.parse('/phone'));
    const gated = SessionInfo(
      status: AccountStatus.active,
      role: UserRole.user,
      onboardingStep: OnboardingStep.gender,
      legalAcceptanceRequired: true,
      strikePending: false,
    );
    expect(history.previous(gated), isNull);
    history.clear();
    expect(history.previous(_session), isNull);
  });

  testWidgets('phone action sits 16 px after the input, before the privacy note', (tester) async {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await pumpFrame(
      tester,
      Material(
        child: PhoneView(
          isoCode: 'IN',
          dialCode: '91',
          controller: text,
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
        ),
      ),
    );
    final field = tester.getRect(find.byType(PhoneField));
    final action = tester.getRect(find.byType(DilkiButton));
    expect(action.top - field.bottom, 16);
    expect(action.bottom, lessThan(760));
  });

  testWidgets('OTP code and resend stay above the aligned verify action', (tester) async {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await pumpFrame(
      tester,
      Material(
        child: OtpView(
          phoneDisplay: '+91 98765 43210',
          length: 6,
          controller: text,
          focusNode: focus,
          titleKey: GlobalKey(),
          fieldState: OtpFieldState.normal,
          message: null,
          resend: const ResendAvailable(),
          offline: false,
          button: ButtonUi.enabled,
          toast: null,
          onBack: () {},
          onChangeNumber: () {},
          onChanged: (_) {},
          onResend: () {},
          onVerify: () {},
        ),
      ),
    );
    final resend = find.text(lookupAppLocalizations(const Locale('en')).otpResend);
    expect(tester.getRect(resend).top, greaterThan(tester.getRect(find.byType(OtpField)).bottom));
    expect(tester.getRect(resend).bottom, lessThan(tester.getRect(find.byType(DilkiButton)).top));
  });

  testWidgets('long forms keep the action scrollable with the keyboard open', (tester) async {
    var presses = 0;
    await pumpFrame(
      tester,
      OnboardingForm(
        topBar: const DilkiTopBar(),
        action: DilkiButton(label: 'Submit', onPressed: () => presses++),
        children: const [SizedBox(height: 700)],
      ),
      keyboard: 280,
      size: const Size(360, 640),
    );
    final button = find.byType(DilkiButton);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(360));
    await tester.tap(button);
    expect(presses, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pages reuse an existing back button without adding another header', (tester) async {
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      tester,
      PageBackFrame(
        navigation: navigation,
        onBack: () => () {},
        navigateBack: (_) {},
        child: const Column(
          children: [
            DilkiTopBar(),
            Expanded(child: SizedBox()),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TopBarButton), findsOneWidget);
    expect(find.byType(DilkiTopBar), findsOneWidget);
  });

  testWidgets('pages without a back button get one without remounting their form', (tester) async {
    var mounts = 0, backs = 0;
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      tester,
      PageBackFrame(
        navigation: navigation,
        onBack: () =>
            () => backs++,
        navigateBack: (_) {},
        child: _MountCounter(() => mounts++),
      ),
    );
    await tester.pumpAndSettle();
    expect(mounts, 1);
    expect(find.byType(TopBarButton), findsOneWidget);
    expect(tester.widget<TopBarButton>(find.byType(TopBarButton)).glyph, LucideGlyph.arrowLeft);
    await tester.tap(find.byType(TopBarButton));
    expect(backs, 1);
    expect(tester.takeException(), isNull);
  });
}
