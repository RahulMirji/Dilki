/// What 02 hands to 03 after the server accepted the number.
class OtpArgs {
  const OtpArgs({required this.e164, required this.display, required this.resendAt});

  /// `+919876543210`, sent to the API.
  final String e164;

  /// `+91 98765 43210`, shown in "Code sent to".
  final String display;

  /// When Resend becomes available (server `resend_after` from the send response).
  final DateTime resendAt;

  @override
  bool operator ==(Object other) => other is OtpArgs && other.e164 == e164 && other.resendAt == resendAt;

  @override
  int get hashCode => Object.hash(e164, resendAt);
}
