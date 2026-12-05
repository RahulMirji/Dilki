import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/storage/account_caches.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/calls/foreground_calls.dart';
import 'package:dilki_mobile/features/calls/platform/call_push.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/chat/data/chat_sync.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/layout/app_viewport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Built once: the theme does not depend on the locale or anything else that rebuilds the app.
final ThemeData _appTheme = buildAppTheme();

class DilkiApp extends ConsumerWidget {
  const DilkiApp({super.key});

  static const localizationsDelegates = appLocalizationsDelegates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The per-account offline copies go with the session (see the provider).
    ref.watch(accountCachesGuardProvider);
    ref.watch(chatStorageGuardProvider);
    ref.watch(chatSyncProvider);
    return CallPushRegistration(
      child: ForegroundCalls(
        child: MaterialApp.router(
          onGenerateTitle: (context) => AppLocalizations.of(context).brandName,
          debugShowCheckedModeBanner: false,
          // Restores the location (with the 03 arguments in its query) after process death.
          restorationScopeId: 'dilki',
          theme: _appTheme,
          locale: ref.watch(localeControllerProvider),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: localizationsDelegates,
          routerConfig: ref.watch(routerProvider),
          // Product decision recorded in the README (review M-16): text scales up to 1.3x, the
          // largest size the fixed frame layouts were checked at.
          builder: (context, child) =>
              MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: AppViewport(child: child!)),
        ),
      ),
    );
  }
}
