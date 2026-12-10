import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/otp/otp_screen.dart';
import 'package:dilki_mobile/features/auth/otp/otp_view.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/features/welcome/splash_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('signed-out startup opens phone login directly without Get Started', (tester) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const SplashScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupProvider.overrideWith((ref) async => const ShowWelcome()),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          savedLocaleCodeProvider.overrideWithValue('en'),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: const [Locale('en')],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PhoneView), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
    expect(find.text('Get OTP'), findsOneWidget);
    expect(find.byType(TopBarButton), findsNothing);
    final button = find.byType(DilkiButton);
    final l = AppLocalizations.of(tester.element(find.byType(PhoneView)));
    for (final digits in ['', '12345', '2015550123']) {
      await tester.enterText(find.byType(TextField), digits);
      await tester.pump();
      expect(tester.widget<DilkiButton>(button).onPressed, isNotNull);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(find.text(l.phoneInvalid), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
      expect(find.byType(PhoneView), findsOneWidget);
      expect(tester.widget<DilkiButton>(button).onPressed, isNotNull);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final reason in ['Force-Update', 'Maintenance', 'Region-Unavailable']) {
    testWidgets('cached $reason blocks phone navigation and supplies no Back control', (tester) async {
      final container = ProviderContainer(
        overrides: [
          startupProvider.overrideWith((ref) async => OpenScreen('64', reason: reason)),
          remoteConfigProvider.overrideWith(
            (ref) async => const RemoteConfig(
              minSupportedVersion: '1.0.0',
              maintenance: Maintenance(active: false),
              features: {},
              otpLength: 6,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(startupProvider.future);
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: const [Locale('en')],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      router.go(AppRoutes.phone);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(router.routerDelegate.currentConfiguration.uri.queryParameters['reason'], reason);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/screen/64');
      expect(find.byType(TopBarButton), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a splash mounted with an already cached decision routes immediately', (tester) async {
    final container = ProviderContainer(
      overrides: [
        startupProvider.overrideWith((ref) async => const OpenScreen('64', reason: 'Force-Update')),
        savedLocaleCodeProvider.overrideWithValue('en'),
      ],
    );
    addTearDown(container.dispose);
    await container.read(startupProvider.future);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
        GoRoute(
          path: '/screen/:id',
          builder: (_, _) => const Scaffold(body: Text('blocked')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: const [Locale('en')],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/screen/64');
    expect(find.text('blocked'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('startup redirect allows legal access while keeping the startup gate', () {
    const decision = OpenScreen('64', reason: 'Maintenance');
    expect(startupRedirect(decision, Uri.parse('/screen/68?reason=Privacy-Policy')), isNull);
    expect(startupRedirect(decision, Uri.parse('/screen/64?reason=Maintenance')), isNull);
    expect(startupRedirect(decision, Uri.parse('/phone')), '/screen/64?reason=Maintenance');
  });

  testWidgets('Change Number on a standalone OTP route uses the safe fallback', (tester) async {
    final router = GoRouter(
      initialLocation: '/otp',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('welcome')),
        ),
        GoRoute(
          path: '/otp',
          builder: (_, _) => OtpScreen(
            args: OtpArgs(e164: '+919876543210', display: '+91 98765 43210', resendAt: DateTime(2100)),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          remoteConfigProvider.overrideWith(
            (ref) async => const RemoteConfig(
              minSupportedVersion: '1.0.0',
              maintenance: Maintenance(active: false),
              features: {},
              otpLength: 6,
            ),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: const [Locale('en')],
        ),
      ),
    );
    await tester.pump();
    tester.widget<OtpView>(find.byType(OtpView)).onChangeNumber();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('welcome'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
