import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/auth/phone/phone_screen.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/features/system/soft_update.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/features/welcome/splash_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 01 Splash & Welcome: runs the launch checks; shows Loading for at most 2 s, then Ready
/// (phone login) unless the checks send the user somewhere else.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const _maxLoading = Duration(seconds: 2);
  Timer? _timer;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<StartupDecision>>(startupProvider, (_, next) {
      final decision = next.value;
      if (decision != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _route(decision);
        });
      }
    }, fireImmediately: true);
    _timer = Timer(_maxLoading, () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _route(StartupDecision decision) {
    if (decision is OpenScreen) {
      context.go(AppRoutes.screen(decision.screenId, reason: decision.reason, params: decision.params));
    }
    // 64 Soft-Update-Sheet over wherever the app lands, when GET /config recommends it.
    unawaited(offerSoftUpdate(context, decision));
  }

  @override
  Widget build(BuildContext context) {
    final startup = ref.watch(startupProvider);
    final showWelcome = startup.value is ShowWelcome || (_timedOut && startup.value is! OpenScreen);
    final locale = ref.watch(localeControllerProvider);

    // The signed-out entry is the phone form itself; launch/account gates still route first.
    if (showWelcome) return const PhoneScreen(showBack: false);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SplashView(
          phase: SplashPhase.loading,
          languageLabel: lookupAppLocalizations(locale).languageNativeName,
          onGetStarted: () {
            final decision = ref.read(startupProvider).value;
            if (decision is OpenScreen) {
              _route(decision);
              return;
            }
            context.go(AppRoutes.phone);
          },
          onLanguage: () => showLanguageSheet(context),
          onTerms: () => context.push(AppRoutes.screen('68', reason: 'Default')),
          onPrivacy: () => context.push(AppRoutes.screen('68', reason: 'Privacy-Policy')),
        ),
      ),
    );
  }
}
