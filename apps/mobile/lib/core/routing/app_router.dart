import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/otp/otp_args.dart';
import '../../features/auth/otp/otp_screen.dart';
import '../../features/auth/phone/phone_screen.dart';
import '../../features/system/not_built_yet_screen.dart';
import '../../features/welcome/splash_screen.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const phone = '/phone';
  static const otp = '/otp';

  /// A screen that is not built yet: opens the development stub (§6.0 of the UI plan).
  static String screen(String id, {String? reason}) =>
      Uri(path: '/screen/$id', queryParameters: reason == null ? null : {'reason': reason}).toString();
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.phone, builder: (context, state) => const PhoneScreen()),
      GoRoute(
        path: AppRoutes.otp,
        redirect: (context, state) => state.extra is OtpArgs ? null : AppRoutes.phone,
        builder: (context, state) => OtpScreen(args: state.extra! as OtpArgs),
      ),
      GoRoute(
        path: '/screen/:id',
        builder: (context, state) =>
            NotBuiltYetScreen(screenId: state.pathParameters['id']!, reason: state.uri.queryParameters['reason']),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
