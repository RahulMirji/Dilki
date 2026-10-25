/// Build-time environment from `--dart-define-from-file=env/<flavor>.json`.
///
/// Nothing here has a default: a build without the defines has no API to talk to, and the
/// app says so instead of silently pointing somewhere.
class AppEnvironment {
  const AppEnvironment({required this.flavor, required this.apiBaseUrl});

  static const fromDefines = AppEnvironment(
    flavor: String.fromEnvironment('FRNDU_FLAVOR'),
    apiBaseUrl: String.fromEnvironment('FRNDU_API_BASE_URL'),
  );

  final String flavor;
  final String apiBaseUrl;

  bool get isConfigured => apiBaseUrl.isNotEmpty;
}
