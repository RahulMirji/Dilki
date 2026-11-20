import 'package:dilki_mobile/app/screen_registry.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/otp/otp_screen.dart';
import 'package:dilki_mobile/features/auth/phone/phone_screen.dart';
import 'package:dilki_mobile/features/welcome/splash_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The app router. One guard decides where an account may be ([sessionRedirect]); it runs
/// on every navigation and again whenever [sessionProvider] changes (review M-10), so a
/// sign-out or an expired refresh token lands on 01 from any screen.
final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanged = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => sessionChanged.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    restorationScopeId: 'router',
    refreshListenable: sessionChanged,
    redirect: (context, state) => sessionRedirect(ref.read(sessionProvider), state.uri),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.phone, builder: (context, state) => const PhoneScreen()),
      GoRoute(
        path: AppRoutes.otp,
        redirect: (context, state) => OtpArgs.fromQuery(state.uri.queryParameters) == null ? AppRoutes.phone : null,
        builder: (context, state) => OtpScreen(args: OtpArgs.fromQuery(state.uri.queryParameters)!),
      ),
      GoRoute(
        path: '/screen/:id',
        // Every screen of the design set has a builder (test/unit/navigation_test.dart), so an
        // unknown ID is only a typo'd or stale link: it goes to the splash, which routes on.
        redirect: (context, state) => screenBuilders.containsKey(state.pathParameters['id']) ? null : AppRoutes.splash,
        builder: (context, state) => screenBuilders[state.pathParameters['id']]!(state.uri.queryParameters),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});
