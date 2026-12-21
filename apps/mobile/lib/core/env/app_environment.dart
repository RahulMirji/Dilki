/// Build-time environment from `--dart-define-from-file=env/<flavor>.json`.
///
/// Nothing here has a default: a build without the defines has no API to talk to, and the
/// app says so instead of silently pointing somewhere.
class AppEnvironment {
  const AppEnvironment({
    required this.flavor,
    required this.apiBaseUrl,
    this.voiceCalls = false,
    this.backgroundCalls = false,
    this.callPush = false,
  });

  static const fromDefines = AppEnvironment(
    flavor: String.fromEnvironment('DILKI_FLAVOR'),
    apiBaseUrl: String.fromEnvironment('DILKI_API_BASE_URL'),
    voiceCalls: bool.fromEnvironment('DILKI_VOICE_CALLS'),
    backgroundCalls: bool.fromEnvironment('DILKI_BACKGROUND_CALLS'),
    callPush: bool.fromEnvironment('DILKI_CALL_PUSH', defaultValue: true),
  );

  final String flavor;
  final String apiBaseUrl;
  final bool voiceCalls;
  final bool backgroundCalls;
  final bool callPush;

  /// Real calling is available only in explicitly enabled test environments.
  bool get testCallingEnabled =>
      voiceCalls && (flavor == 'dev' || flavor == 'staging');

  bool get isConfigured => apiBaseUrl.isNotEmpty;
}
