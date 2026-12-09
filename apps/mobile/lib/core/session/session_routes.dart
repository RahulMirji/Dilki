import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_info.dart';

/// The screen a signed-in account belongs on: account gates first, then the open onboarding
/// step, then home by role (`architecture.md` §5.3).
String screenForSession(SessionInfo s, {bool deferWarning = false}) {
  switch (s.status) {
    case AccountStatus.banned:
    case AccountStatus.suspended:
      return '56';
    case AccountStatus.deleting:
      return '03A';
    case AccountStatus.underageBlocked:
      return '06.1';
    case AccountStatus.active:
      break;
  }
  if (s.legalAcceptanceRequired) return '68';
  if (s.strikePending && !deferWarning) return '57';
  if (s.hostStage != null) {
    return switch (s.hostStage!) {
      HostOnboardingStage.method => '07',
      HostOnboardingStage.languages => '09A',
      HostOnboardingStage.pending => '10',
      HostOnboardingStage.approved || HostOnboardingStage.rejected => '11',
      HostOnboardingStage.terms => '11A',
      HostOnboardingStage.active => '24',
    };
  }
  switch (s.onboardingStep) {
    case OnboardingStep.gender:
      return '04';
    case OnboardingStep.role:
      return '05';
    case OnboardingStep.profile:
      return '06';
    case OnboardingStep.permissions:
      return '12';
    case OnboardingStep.hostVerification:
      return '07';
    case OnboardingStep.done:
      return s.role == UserRole.host ? '24' : '13';
  }
}

/// The account gates: while one applies, the account can open nothing else.
const gateScreens = {'56', '03A', '06.1', '68', '57'};

/// Screens anyone may open, signed in or not, gated or not: the system states and the
/// legal documents (the gates link to the policies they enforce).
const publicScreens = {'64', '68'};

/// The onboarding steps. While onboarding is open the user moves between them (06 goes back
/// to 04 or 05), and nowhere past them.
const onboardingScreens = {'04', '05', '06', '12', '07', '08', '09A', '10', '11', '11A'};

/// The host app (dashboard, call history, leaderboard, host profile, earnings and payouts). Only an approved
/// host opens it: a user, or a host whose video is still under review, goes to its home.
const hostScreens = {'24', '25', '26', '69', '32', '33', '34', '34.1', '35', '51'};

/// True when [s] is a host whose verification is approved (onboarding done as a host).
bool isApprovedHost(SessionInfo s) =>
    s.role == UserRole.host &&
    s.onboardingStep == OnboardingStep.done &&
    (s.hostStage == null || s.hostStage == HostOnboardingStage.active);

/// [isApprovedHost], false while signed out.
bool isApprovedHostOrNull(SessionInfo? s) => s != null && isApprovedHost(s);

/// The route guard of `GoRouter.redirect` (review M-10). Returns the location [location] must
/// be replaced with for [session] (null: the account is signed out), or null to stay.
///
/// - Signed out: the welcome, sign-in and [publicScreens] only; anything else goes to 01.
/// - Signed in: never the welcome or sign-in; a gate allows only itself and [publicScreens];
///   open onboarding allows the onboarding steps; pending hosts stay on review, legal or
///   system screens. [hostScreens] need [isApprovedHost].
String? sessionRedirect(SessionInfo? session, Uri location, {Uri? ongoingCall}) {
  final path = location.path;
  final screen = AppRoutes.screenIdOf(location);

  if (session == null) {
    if (screen == null || publicScreens.contains(screen)) return null;
    return AppRoutes.splash;
  }

  final home = screenForSession(session);
  if (screen == null) {
    // `/`, `/phone`, `/otp`: a signed-in account goes where it belongs.
    return path == AppRoutes.splash || path == AppRoutes.phone || path == AppRoutes.otp ? AppRoutes.screen(home) : null;
  }
  if (gateScreens.contains(home)) {
    // A warning has no call penalty. Keep only the established call and its Safety handoff
    // available until its terminal snapshot; status and legal gates still take precedence.
    if (home == '57' && ongoingCall != null) {
      if (publicScreens.contains(screen)) return null;
      final callId = ongoingCall.queryParameters['call'];
      if (const {'19', '20', '39'}.contains(screen) && location.queryParameters['call'] == callId) return null;
      return ongoingCall.toString();
    }
    return screen == home || publicScreens.contains(screen) ? null : AppRoutes.screen(home);
  }
  if (session.hostStage == HostOnboardingStage.pending && screen != '10' && !publicScreens.contains(screen)) {
    return AppRoutes.screen(home);
  }
  if (hostScreens.contains(screen) && !isApprovedHost(session)) return AppRoutes.screen(home);
  const verificationScreens = {'07', '08', '09A', '10', '11', '11A'};
  if (verificationScreens.contains(screen) && session.hostStage != null) {
    final allowed = switch (session.hostStage!) {
      HostOnboardingStage.method => {'07', '08'},
      HostOnboardingStage.languages => {'09A'},
      HostOnboardingStage.pending => {'10'},
      HostOnboardingStage.approved => {'11', '11A'},
      HostOnboardingStage.rejected => {'11', '07', '08'},
      HostOnboardingStage.terms => {'11A'},
      HostOnboardingStage.active => {'09A', '11A'},
    };
    if (!allowed.contains(screen)) return AppRoutes.screen(home);
  }
  final hostIntent =
      session.role == UserRole.host ||
      session.raw['intended_role'] == 'HOST' ||
      session.onboardingStep == OnboardingStep.hostVerification;
  if (verificationScreens.contains(screen) && !hostIntent) return AppRoutes.screen(home);
  switch (session.onboardingStep) {
    case OnboardingStep.done:
    case OnboardingStep.hostVerification:
      return null;
    case OnboardingStep.gender:
    case OnboardingStep.role:
    case OnboardingStep.profile:
    case OnboardingStep.permissions:
      return onboardingScreens.contains(screen) || publicScreens.contains(screen) ? null : AppRoutes.screen(home);
  }
}
