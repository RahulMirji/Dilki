import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/app_router.dart';
import 'package:frndu_mobile/features/startup/startup.dart';
import 'package:frndu_mobile/features/system/soft_update.dart';
import 'package:frndu_mobile/features/welcome/language_sheet.dart';
import 'package:frndu_mobile/features/welcome/splash_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

/// 01 Splash & Welcome: runs the launch checks; shows Loading for at most 2 s, then Ready
/// (Get Started) unless the checks send the user somewhere else.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const _maxLoading = Duration(seconds: 2);
  Timer? _timer;
  bool _timedOut = false;
  bool _leftWelcome = false;

  @override
  void initState() {
    super.initState();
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
    if (decision is OpenScreen && !_leftWelcome) {
      context.go(AppRoutes.screen(decision.screenId, reason: decision.reason, params: decision.params));
    }
    // 64 Soft-Update-Sheet over wherever the app lands, when GET /config recommends it.
    unawaited(offerSoftUpdate(context, decision));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<StartupDecision>>(startupProvider, (_, next) {
      final decision = next.value;
      if (decision != null) _route(decision);
    });
    final startup = ref.watch(startupProvider);
    final showWelcome = startup.value is ShowWelcome || _timedOut;
    final locale = ref.watch(localeControllerProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SplashView(
          phase: showWelcome ? SplashPhase.ready : SplashPhase.loading,
          languageLabel: lookupAppLocalizations(locale).languageNativeName,
          onGetStarted: () {
            _leftWelcome = true;
            unawaited(context.push(AppRoutes.phone).whenComplete(() => _leftWelcome = false));
          },
          onLanguage: () => showLanguageSheet(context),
          onTerms: () => context.push(AppRoutes.screen('68', reason: 'Default')),
          onPrivacy: () => context.push(AppRoutes.screen('68', reason: 'Privacy-Policy')),
        ),
      ),
    );
  }
}
