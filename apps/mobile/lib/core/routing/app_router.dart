import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/screen_registry.dart';
import 'package:frndu_mobile/features/auth/otp/otp_args.dart';
import 'package:frndu_mobile/features/auth/otp/otp_screen.dart';
import 'package:frndu_mobile/features/auth/phone/phone_screen.dart';
import 'package:frndu_mobile/features/system/not_built_yet_screen.dart';
import 'package:frndu_mobile/features/welcome/splash_screen.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const phone = '/phone';
  static const otp = '/otp';

  /// Screen [id] of the design set (`/screen/04`, `/screen/64?reason=Maintenance`). Built
  /// screens come from [screenBuilders]; any other ID opens the development stub (§6.0 of the
  /// UI plan).
  static String screen(String id, {String? reason, Map<String, String>? params}) {
    final query = {...?params, 'reason': ?reason};
    return Uri(path: '/screen/$id', queryParameters: query.isEmpty ? null : query).toString();
  }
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
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final params = state.uri.queryParameters;
          final build = screenBuilders[id];
          return build != null ? build(params) : NotBuiltYetScreen(screenId: id, reason: params['reason']);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
