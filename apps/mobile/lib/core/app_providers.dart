import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dilki_mobile/core/config/config_repository.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/env/app_environment.dart';
import 'package:dilki_mobile/core/network/api_client.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main.dart` (and in tests).
final appEnvironmentProvider = Provider<AppEnvironment>((ref) => AppEnvironment.fromDefines);

/// The app version sent as `X-App-Version`. Overridden in `main.dart` with the platform value.
final appVersionProvider = Provider<String>((ref) => throw UnimplementedError('appVersionProvider is set in main()'));

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

/// Override after App Check is initialized for the selected environment.
final appCheckTokenProvider = Provider<Future<String?> Function()?>((ref) => null);

final dioProvider = Provider<Dio>((ref) {
  final dio = buildApiClient(
    env: ref.watch(appEnvironmentProvider),
    store: ref.watch(secureStoreProvider),
    appCheckToken: ref.watch(appCheckTokenProvider),
    appVersion: ref.watch(appVersionProvider),
    languageCode: () => ref.read(localeControllerProvider).languageCode,
    // A rejected refresh token ends the session; the router guard then opens 01 (M-10).
    onSessionExpired: () => ref.read(sessionProvider.notifier).expired(),
  );
  var refreshingStrike = false;
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        final failure = AppFailure.from(error);
        if (!refreshingStrike && failure is ApiFailure && failure.code == 'STRIKE_ACK_REQUIRED') {
          final account = ref.read(sessionProvider)?.raw['account_id'];
          if (account is! String || account.isEmpty) {
            handler.next(error);
            return;
          }
          refreshingStrike = true;
          unawaited(() async {
            try {
              final response = await dio.get<Object?>(
                '/auth/session',
                options: Options(extra: {'expectedAccountId': account}),
              );
              if (ref.mounted && account == ref.read(sessionProvider)?.raw['account_id']) {
                ref.read(sessionProvider.notifier).set(SessionInfo.fromJson(Json.of(response.data).obj('session')));
              }
            } on Object {
              // Preserve the original failure; a later launch/session refresh can recover the notice.
            } finally {
              refreshingStrike = false;
            }
          }());
        }
        handler.next(error);
      },
    ),
  );
  return dio;
});

final configRepositoryProvider = Provider<ConfigRepository>((ref) => ConfigRemote(ref.watch(dioProvider)));

/// `GET /config`, fetched once per app start (re-fetched on `ref.invalidate`).
final remoteConfigProvider = FutureProvider<RemoteConfig>((ref) => ref.watch(configRepositoryProvider).getConfig());

// ------------------------------------------------------------------ language

/// The UI languages, in the order the language sheet (01.1) lists them. Each has an ARB file
/// in lib/l10n (so the list matches `AppLocalizations.supportedLocales`, which a test checks),
/// and the whole app reads the chosen one from [localeControllerProvider].
const kLanguageOrder = [Locale('hi'), Locale('en'), Locale('kn'), Locale('ta'), Locale('te')];

/// The language code the language sheet (01.1) saved, read once in `main()` before the first
/// frame (review M-13: no async work in a provider's `build`). Null when nothing is saved.
final savedLocaleCodeProvider = Provider<String?>((ref) => null);

/// The app language: the saved choice, else the device language when the app has it, else
/// the template language of the ARB files.
class LocaleController extends Notifier<Locale> {
  /// The shared_preferences key of the saved choice.
  static const prefsKey = 'dilki.locale';

  /// Reads the saved choice for [savedLocaleCodeProvider]. A storage error counts as "nothing
  /// saved": the app then follows the device language.
  static Future<String?> readSaved() async {
    try {
      return await SharedPreferencesAsync().getString(prefsKey);
    } on Exception {
      return null;
    }
  }

  @override
  Locale build() {
    final saved = _supported(ref.read(savedLocaleCodeProvider));
    if (saved != null) return saved;
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    return _supported(device.languageCode) ?? const Locale('en');
  }

  Locale? _supported(String? code) {
    for (final l in AppLocalizations.supportedLocales) {
      if (l.languageCode == code) return l;
    }
    return null;
  }

  Future<void> set(Locale locale) async {
    state = locale;
    await SharedPreferencesAsync().setString(prefsKey, locale.languageCode);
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
