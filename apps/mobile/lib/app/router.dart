import 'dart:async';

import 'package:dilki_mobile/app/screen_registry.dart';
import 'package:dilki_mobile/core/routing/navigation_history.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/auth/otp/otp_args.dart';
import 'package:dilki_mobile/features/auth/otp/otp_screen.dart';
import 'package:dilki_mobile/features/auth/phone/phone_screen.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/features/welcome/splash_screen.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The app router. One guard decides where an account may be ([sessionRedirect]); it runs
/// on every navigation and again whenever [sessionProvider] changes (review M-10), so a
/// sign-out or an expired refresh token lands on 01 from any screen.
final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanged = ValueNotifier<int>(0);
  final history = NavigationHistory();
  ref.listen(sessionProvider, (previous, next) {
    if (previous != null && next == null) history.clear();
    sessionChanged.value++;
  });

  ref.listen(startupProvider, (_, _) => sessionChanged.value++);
  Uri? ongoingCall() {
    final call = ref.read(callSessionTrackerProvider);
    if (call == null || !const {CallStatus.connecting, CallStatus.active}.contains(call.status)) return null;
    return Uri.parse(AppRoutes.screen(call.kind == CallKind.video ? '19' : '20', params: {'call': call.id}));
  }

  ref.listen(
    callSessionTrackerProvider.select(
      (call) => call != null && const {CallStatus.connecting, CallStatus.active}.contains(call.status)
          ? '${call.id}:${call.kind}'
          : null,
    ),
    (_, _) => sessionChanged.value++,
  );

  late final GoRouter router;
  void navigateBack(String? fallback) {
    if (AppRoutes.screenIdOf(router.routerDelegate.currentConfiguration.uri) == '64') return;
    if (router.canPop()) {
      router.pop();
      return;
    }
    final session = ref.read(sessionProvider);
    final previous = history.previous(session);
    if (previous != null) {
      router.go(previous.toString());
    } else if (fallback != null) {
      history.clear();
      router.go(AppRoutes.screen(fallback));
    } else if (session == null) {
      history.clear();
      router.go(AppRoutes.splash);
    }
  }

  bool backing = false;
  Future<void> back(BuildContext context) async {
    if (backing) return;
    backing = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      final session = ref.read(sessionProvider);
      if (session != null && gateScreens.contains(screenForSession(session)) && history.previous(session) == null) {
        final l = AppLocalizations.of(context);
        final leave = await showDilkiDialog<bool>(
          context,
          builder: (dialogContext) => DilkiDialog(
            title: l.settingsLogOutTitle,
            body: l.settingsLogOutBody,
            actions: [
              DilkiButton(label: l.settingsLogOut, onPressed: () => Navigator.of(dialogContext).pop(true)),
              DilkiButton(
                label: l.settingsCancel,
                kind: DilkiButtonKind.ghost,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ],
          ),
        );
        if (leave == true) {
          await ref.read(signOutProvider)();
          router.go(AppRoutes.phone);
        }
        return;
      }
      if (await Navigator.of(context).maybePop()) return;
      navigateBack(null);
    } finally {
      backing = false;
    }
  }

  Widget page(BuildContext context, Widget child, {bool isHome = false}) => PageBackFrame(
    navigation: history,
    navigateBack: navigateBack,
    onBack: () {
      final session = ref.read(sessionProvider);
      final location = router.routerDelegate.currentConfiguration.uri;
      // Home owns its full-screen header and canvas, even after visiting another route.
      // The leaderboard owns its canvas too, including the area behind the status bar.
      if (isHome || AppRoutes.screenIdOf(location) == '64') return null;
      final enabled =
          router.canPop() ||
          history.previous(session) != null ||
          (session == null && location.path != AppRoutes.splash) ||
          (session != null && gateScreens.contains(screenForSession(session)));
      return enabled ? () => unawaited(back(context)) : null;
    },
    child: child,
  );

  router = GoRouter(
    initialLocation: AppRoutes.splash,
    restorationScopeId: 'router',
    refreshListenable: sessionChanged,
    redirect: (context, state) =>
        startupRedirect(ref.read(startupProvider).value, state.uri) ??
        sessionRedirect(ref.read(sessionProvider), state.uri, ongoingCall: ongoingCall()),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => page(context, const SplashScreen())),
      GoRoute(path: AppRoutes.phone, builder: (context, state) => page(context, const PhoneScreen())),
      GoRoute(
        path: AppRoutes.otp,
        redirect: (context, state) => OtpArgs.fromQuery(state.uri.queryParameters) == null ? AppRoutes.phone : null,
        builder: (context, state) => page(context, OtpScreen(args: OtpArgs.fromQuery(state.uri.queryParameters)!)),
      ),
      GoRoute(
        path: '/screen/14',
        // Filters cover the current feed; a normal page would hide Home and add a back header.
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          restorationId: state.pageKey.value,
          opaque: false,
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          child: screenBuilders['14']!(state.uri.queryParameters),
          transitionsBuilder: (context, animation, secondaryAnimation, child) => SlideTransition(
            position: Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
            child: child,
          ),
        ),
      ),
      GoRoute(
        path: '/screen/:id',
        // Every screen of the design set has a builder (test/unit/navigation_test.dart), so an
        // unknown ID is only a typo'd or stale link: it goes to the splash, which routes on.
        redirect: (context, state) => screenBuilders.containsKey(state.pathParameters['id']) ? null : AppRoutes.splash,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          final child = screenBuilders[id]!(state.uri.queryParameters);
          // Calls own their safe areas, controls and back behavior. A generic page header
          // would shrink the video surface and duplicate the call's navigation controls.
          if (const {'17', '18', '19', '20', '23'}.contains(id)) return child;
          return page(context, child, isHome: id == '13' || id == '24' || id == '69');
        },
      ),
    ],
  );
  void recordLocation() {
    final configuration = router.routerDelegate.currentConfiguration;
    if (configuration.isNotEmpty) history.record(configuration.uri);
  }

  router.routerDelegate.addListener(recordLocation);
  ref.onDispose(() {
    router.routerDelegate.removeListener(recordLocation);
    history.dispose();
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});
