import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/app/screen_registry.dart';
import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_routes.dart';
import 'package:frndu_mobile/features/auth/otp/otp_args.dart';
import 'package:frndu_mobile/features/auth/otp/otp_screen.dart';
import 'package:frndu_mobile/features/auth/phone/phone_screen.dart';
import 'package:frndu_mobile/features/system/not_built_yet_screen.dart';
import 'package:frndu_mobile/features/welcome/splash_screen.dart';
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
        redirect: (context, state) {
          // Release builds have no development stub: an unbuilt screen is a build error
          // (`assertAllScreensBuilt` in main), so this only guards against a typo'd ID.
          final id = state.pathParameters['id'];
          return kReleaseMode && !screenBuilders.containsKey(id) ? AppRoutes.splash : null;
        },
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final params = state.uri.queryParameters;
          final build = screenBuilders[id];
          return build != null ? build(params) : NotBuiltYetScreen(screenId: id, reason: params['reason']);
        },
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});
