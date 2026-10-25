import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/app.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/env/app_environment.dart';
import 'package:package_info_plus/package_info_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

  const env = AppEnvironment.fromDefines;
  assert(
    env.isConfigured,
    'No API base URL. Run with --dart-define-from-file=env/dev.json (see apps/mobile/README.md).',
  );
  final info = await PackageInfo.fromPlatform();
  final savedLocale = await LocaleController.readSaved();

  runApp(
    ProviderScope(
      // Retries are explicit in the screens (Try again); no silent automatic retries.
      retry: (retryCount, error) => null,
      overrides: [
        appEnvironmentProvider.overrideWithValue(env),
        appVersionProvider.overrideWithValue(info.version),
        savedLocaleCodeProvider.overrideWithValue(savedLocale),
      ],
      child: const FrnduApp(),
    ),
  );
}
