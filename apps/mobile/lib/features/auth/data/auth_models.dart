import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/core/storage/token_pair.dart';

/// `POST /auth/otp/send` success.
class OtpSent {
  const OtpSent({required this.resendAfter, required this.expiresIn});

  factory OtpSent.fromJson(Object? body) {
    final j = Json.of(body);
    return OtpSent(
      resendAfter: Duration(seconds: j.integer('resend_after')),
      expiresIn: Duration(seconds: j.integer('expires_in')),
    );
  }

  final Duration resendAfter;
  final Duration expiresIn;
}

/// `POST /auth/otp/verify` success.
class OtpVerified {
  const OtpVerified({required this.tokens, required this.isNewUser, required this.session});

  factory OtpVerified.fromJson(Object? body) {
    final j = Json.of(body);
    return OtpVerified(
      tokens: TokenPair.fromJson(j),
      isNewUser: j.boolean('is_new_user'),
      session: SessionInfo.fromJson(j.obj('session')),
    );
  }

  final TokenPair tokens;
  final bool isNewUser;
  final SessionInfo session;
}
