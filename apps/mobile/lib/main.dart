import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/app/app.dart';
import 'package:frndu_mobile/app/screen_registry.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/env/app_environment.dart';
import 'package:frndu_mobile/core/storage/secure_store.dart';
import 'package:frndu_mobile/core/telemetry/error_reporter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const reporter = ConsoleErrorReporter();
  installErrorHooks(reporter);

  // Configuration problems stop the app in every build mode (review M-20).
  const env = AppEnvironment.fromDefines;
  if (!env.isConfigured) {
    throw StateError('No API base URL. Run with --dart-define-from-file=env/dev.json (see apps/mobile/README.md).');
  }
  assertAllScreensBuilt();

  // Portrait only, on phones and tablets (decision in the README, review M-22).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Async start-up work happens here, never in a provider's build (review M-13).
  final info = await PackageInfo.fromPlatform();
  final savedLocale = await LocaleController.readSaved();
  final store = SecureStore();
  await store.clearIfNewInstall(SharedPreferencesAsync());

  runApp(
    ProviderScope(
      // Retries are explicit in the screens (Try again); no silent automatic retries.
      retry: (retryCount, error) => null,
      observers: const [ReportingProviderObserver(reporter)],
      overrides: [
        appEnvironmentProvider.overrideWithValue(env),
        appVersionProvider.overrideWithValue(info.version),
        savedLocaleCodeProvider.overrideWithValue(savedLocale),
        secureStoreProvider.overrideWithValue(store),
        errorReporterProvider.overrideWithValue(reporter),
      ],
      child: const FrnduApp(),
    ),
  );
}
