import 'package:frndu_mobile/core/network/json.dart';

/// The access and refresh tokens of a signed-in device.
class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken});

  factory TokenPair.fromJson(Json j) =>
      TokenPair(accessToken: j.str('access_token'), refreshToken: j.str('refresh_token'));

  final String accessToken;
  final String refreshToken;

  /// Never prints the tokens, so a log line or an error message cannot leak them.
  @override
  String toString() => 'TokenPair(<redacted>)';
}
