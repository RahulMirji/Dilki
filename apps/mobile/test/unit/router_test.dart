import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Review M-10: the route guard for every session outcome.
void main() {
  SessionInfo s({
    AccountStatus status = AccountStatus.active,
    UserRole role = UserRole.user,
    OnboardingStep step = OnboardingStep.done,
    bool legal = false,
    bool strike = false,
  }) => SessionInfo(
    status: status,
    role: role,
    onboardingStep: step,
    legalAcceptanceRequired: legal,
    strikePending: strike,
  );

  String? go(SessionInfo? session, String location) => sessionRedirect(session, Uri.parse(location));

  test('signed out: welcome, sign-in, 64 and 68 only', () {
    for (final ok in ['/', '/phone', '/otp?phone=x', '/screen/64', '/screen/68?reason=Default']) {
      expect(go(null, ok), isNull, reason: ok);
    }
    expect(go(null, '/screen/13'), '/');
    expect(go(null, '/screen/56'), '/');
  });

  test('signed in never sees welcome or sign-in', () {
    expect(go(s(), '/'), '/screen/13');
    expect(go(s(role: UserRole.host), '/phone'), '/screen/24');
    expect(go(s(step: OnboardingStep.gender), '/otp'), '/screen/04');
  });

  test('each gate allows only itself plus 64 and 68', () {
    final gates = {
      s(status: AccountStatus.banned): '56',
      s(status: AccountStatus.suspended): '56',
      s(status: AccountStatus.deleting): '03A',
      s(status: AccountStatus.underageBlocked): '06.1',
      s(legal: true): '68',
      s(strike: true): '57',
    };
    gates.forEach((session, gate) {
      expect(go(session, '/screen/$gate'), isNull);
      expect(go(session, '/screen/64'), isNull);
      expect(go(session, '/screen/68'), isNull);
      expect(go(session, '/screen/13'), '/screen/$gate');
    });
  });

  test('open onboarding stays in onboarding; host verification may explore', () {
    final profile = s(step: OnboardingStep.profile);
    expect(go(profile, '/screen/04'), isNull);
    expect(go(profile, '/screen/13'), '/screen/06');
    expect(go(s(step: OnboardingStep.hostVerification, role: UserRole.host), '/screen/13'), isNull);
    // The host app is for approved hosts only: a host under review stays a guest, a user never gets in.
    for (final id in ['24', '25', '26', '32', '35']) {
      expect(go(s(step: OnboardingStep.hostVerification, role: UserRole.host), '/screen/$id'), '/screen/07');
      expect(go(s(), '/screen/$id'), '/screen/13');
      expect(go(s(role: UserRole.host), '/screen/$id'), isNull);
    }
    expect(go(s(), '/screen/40'), isNull);
  });

  test('warning waits for an established call while status and legal gates still win', () {
    final call = Uri.parse('/screen/20?call=owned-call');
    expect(sessionRedirect(s(strike: true), call, ongoingCall: call), isNull);
    expect(sessionRedirect(s(strike: true), Uri.parse('/screen/39?call=owned-call'), ongoingCall: call), isNull);
    for (final path in ['/screen/13', '/screen/17?call=new-call', '/screen/20?call=other-call']) {
      expect(sessionRedirect(s(strike: true), Uri.parse(path), ongoingCall: call), call.toString());
    }
    expect(sessionRedirect(s(strike: true), call), '/screen/57');
    expect(sessionRedirect(s(strike: true, legal: true), call, ongoingCall: call), '/screen/68');
    expect(sessionRedirect(s(strike: true, status: AccountStatus.banned), call, ongoingCall: call), '/screen/56');
    expect(sessionRedirect(s(strike: true, status: AccountStatus.deleting), call, ongoingCall: call), '/screen/03A');
  });
}
