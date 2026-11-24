import 'package:dilki_mobile/core/routing/routes.dart';

/// What 02 hands to 03 after the server accepted the number. It travels in the query of
/// the `/otp` location (review M-11), so a restored route after process death (the user
/// switched to the SMS app on a low-memory phone) still knows the number and the timer.
class OtpArgs {
  const OtpArgs({required this.e164, required this.display, required this.resendAt});

  /// The arguments in [query] (from [location]), or null when one is missing or malformed.
  static OtpArgs? fromQuery(Map<String, String> query) {
    final e164 = query[_phone];
    final display = query[_display];
    final rawResendAt = query[_resendAt];
    final resendAt = rawResendAt == null ? null : DateTime.tryParse(rawResendAt);
    if (e164 == null || e164.isEmpty || display == null || display.isEmpty || resendAt == null) return null;
    return OtpArgs(e164: e164, display: display, resendAt: resendAt);
  }

  static const _phone = 'phone';
  static const _display = 'display';
  static const _resendAt = 'resend_at';

  /// `+919876543210`, sent to the API.
  final String e164;

  /// `+91 98765 43210`, shown in "Code sent to".
  final String display;

  /// When Resend becomes available (server `resend_after` from the send response).
  final DateTime resendAt;

  /// The `/otp` location that carries these arguments.
  String get location => Uri(
    path: AppRoutes.otp,
    queryParameters: {_phone: e164, _display: display, _resendAt: resendAt.toUtc().toIso8601String()},
  ).toString();

  @override
  bool operator ==(Object other) => other is OtpArgs && other.e164 == e164 && other.resendAt == resendAt;

  @override
  int get hashCode => Object.hash(e164, resendAt);
}
