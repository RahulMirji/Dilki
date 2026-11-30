/// Build-time environment from `--dart-define-from-file=env/<flavor>.json`.
///
/// Nothing here has a default: a build without the defines has no API to talk to, and the
/// app says so instead of silently pointing somewhere.
class AppEnvironment {
  const AppEnvironment({required this.flavor, required this.apiBaseUrl, this.voiceCalls = false});

  static const fromDefines = AppEnvironment(
    flavor: String.fromEnvironment('DILKI_FLAVOR'),
    apiBaseUrl: String.fromEnvironment('DILKI_API_BASE_URL'),
    voiceCalls: bool.fromEnvironment('DILKI_VOICE_CALLS'),
  );

  final String flavor;
  final String apiBaseUrl;
  final bool voiceCalls;

  bool get isConfigured => apiBaseUrl.isNotEmpty;
}
