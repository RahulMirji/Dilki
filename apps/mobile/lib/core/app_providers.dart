import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/data/auth_api.dart';
import '../features/auth/data/auth_models.dart';
import '../l10n/app_localizations.dart';
import 'env/app_environment.dart';
import 'network/api_client.dart';
import 'storage/secure_store.dart';

/// Overridden in `main.dart` (and in tests).
final appEnvironmentProvider = Provider<AppEnvironment>((ref) => AppEnvironment.fromDefines);

/// The app version sent as `X-App-Version`. Overridden in `main.dart` with the platform value.
final appVersionProvider = Provider<String>((ref) => throw UnimplementedError('appVersionProvider is set in main()'));

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

final dioProvider = Provider<Dio>((ref) {
  return buildApiClient(
    env: ref.watch(appEnvironmentProvider),
    store: ref.watch(secureStoreProvider),
    appVersion: ref.watch(appVersionProvider),
    languageCode: () => ref.read(localeControllerProvider).languageCode,
  );
});

final authApiProvider = Provider<AuthApi>((ref) => AuthApi(ref.watch(dioProvider)));

/// `GET /config`, fetched once per app start (re-fetched on `ref.invalidate`).
final remoteConfigProvider = FutureProvider<RemoteConfig>((ref) => ref.watch(authApiProvider).getConfig());

// ------------------------------------------------------------------ language

/// The UI languages, in the order the language sheet (01.1) lists them.
const kLanguageOrder = [Locale('hi'), Locale('en')];

/// The app language: the saved choice, else the device language when the app has it, else
/// the template language of the ARB files.
class LocaleController extends Notifier<Locale> {
  static const _key = 'frndu.locale';

  @override
  Locale build() {
    _restore();
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    return _supported(device.languageCode) ?? const Locale('en');
  }

  Locale? _supported(String code) {
    for (final l in AppLocalizations.supportedLocales) {
      if (l.languageCode == code) return l;
    }
    return null;
  }

  Future<void> _restore() async {
    final saved = await SharedPreferencesAsync().getString(_key);
    final locale = saved == null ? null : _supported(saved);
    if (locale != null && locale != state) state = locale;
  }

  Future<void> set(Locale locale) async {
    state = locale;
    await SharedPreferencesAsync().setString(_key, locale.languageCode);
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

// ------------------------------------------------------------------ connectivity

/// False while the device has no network at all (the offline banner of 64 and the forms).
final onlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  bool online(List<ConnectivityResult> r) => r.any((c) => c != ConnectivityResult.none);
  yield online(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(online);
});

/// Convenience read: treats "not known yet" as online so nothing flashes on start.
bool isOnline(WidgetRef ref) => ref.watch(onlineProvider).value ?? true;
