import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app.dart';
import 'core/app_providers.dart';
import 'core/env/app_environment.dart';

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
  assert(env.isConfigured, 'No API base URL. Run with --dart-define-from-file=env/dev.json (see apps/mobile/README.md).');
  final info = await PackageInfo.fromPlatform();

  runApp(
    ProviderScope(
      // Retries are explicit in the screens (Try again); no silent automatic retries.
      retry: (retryCount, error) => null,
      overrides: [appEnvironmentProvider.overrideWithValue(env), appVersionProvider.overrideWithValue(info.version)],
      child: const FrnduApp(),
    ),
  );
}
