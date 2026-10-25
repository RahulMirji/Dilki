import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';

/// Where the app goes after the launch checks (01 Splash, `architecture.md` §5.3).
sealed class StartupDecision {
  const StartupDecision();
}

/// No valid session: show the Ready state of 01 (Get Started).
class ShowWelcome extends StartupDecision {
  const ShowWelcome();
}

/// Open screen [screenId]; [reason] names the frame state it should show (for 64 and 68).
/// [params] are more route parameters for the screen (64 Server-Error: the API error `code`).
class OpenScreen extends StartupDecision {
  const OpenScreen(this.screenId, {this.reason, this.params = const {}});

  final String screenId;
  final String? reason;
  final Map<String, String> params;

  @override
  bool operator ==(Object other) =>
      other is OpenScreen && other.screenId == screenId && other.reason == reason && mapEquals(other.params, params);

  @override
  int get hashCode =>
      Object.hash(screenId, reason, Object.hashAllUnordered(params.entries.map((e) => Object.hash(e.key, e.value))));

  @override
  String toString() => 'OpenScreen($screenId, $reason${params.isEmpty ? '' : ', $params'})';
}

/// The screen a signed-in account belongs on (account gates first, then onboarding).
String screenForSession(SessionInfo s) {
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
  if (s.strikePending) return '57';
  switch (s.onboardingStep) {
    case OnboardingStep.gender:
      return '04';
    case OnboardingStep.role:
      return '05';
    case OnboardingStep.profile:
      return '06';
    case OnboardingStep.livePhoto:
      return '06A';
    case OnboardingStep.permissions:
      return '12';
    case OnboardingStep.hostVerification:
      return '07';
    case OnboardingStep.done:
      return s.role == UserRole.host ? '24' : '13';
  }
}

/// Compares dotted versions ("1.0.10" > "1.0.9"). Non-numeric parts count as 0.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v.split('+').first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < (x.length > y.length ? x.length : y.length); i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}

/// Runs the launch checks once: config (region, maintenance, minimum version), then the saved
/// session. Network or server problems go to 64 System States.
final startupProvider = FutureProvider<StartupDecision>((ref) async {
  final api = ref.watch(authApiProvider);
  final store = ref.watch(secureStoreProvider);
  try {
    final config = await ref.watch(remoteConfigProvider.future);
    if (config.regionAvailable == false) return const OpenScreen('64', reason: 'Region-Unavailable');
    if (config.maintenance.active) return const OpenScreen('64', reason: 'Maintenance');
    if (compareVersions(ref.watch(appVersionProvider), config.minSupportedVersion) < 0) {
      return const OpenScreen('64', reason: 'Force-Update');
    }
    if (await store.readTokens() == null) return const ShowWelcome();
    final session = await api.getSession();
    ref.read(sessionProvider.notifier).set(session);
    return OpenScreen(screenForSession(session));
  } on ApiFailure catch (f) {
    if (f.status == 401) {
      await store.clearTokens();
      return const ShowWelcome();
    }
    return OpenScreen('64', reason: 'Server-Error', params: {'code': f.code});
  } on NetworkFailure {
    return const OpenScreen('64', reason: 'No-Internet');
  } on AppFailure {
    return const OpenScreen('64', reason: 'Server-Error');
  }
});
