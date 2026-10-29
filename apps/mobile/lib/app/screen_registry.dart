import 'package:flutter/foundation.dart';
import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/core/routing/screens.dart';
import 'package:frndu_mobile/features/account/restore/account_restore_screen.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_screen.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_screen.dart';
import 'package:frndu_mobile/features/account/underage/underage_blocked_screen.dart';
import 'package:frndu_mobile/features/calls/calls_routes.dart';
import 'package:frndu_mobile/features/chat/chat_routes.dart';
import 'package:frndu_mobile/features/home/home_routes.dart';
import 'package:frndu_mobile/features/host_onboarding/host_onboarding_routes.dart';
import 'package:frndu_mobile/features/host_ops/host_ops_routes.dart';
import 'package:frndu_mobile/features/hosts/hosts_routes.dart';
import 'package:frndu_mobile/features/legal/legal_viewer_screen.dart';
import 'package:frndu_mobile/features/match/match_routes.dart';
import 'package:frndu_mobile/features/onboarding/gender/gender_screen.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/live_photo_screen.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_primer_screen.dart';
import 'package:frndu_mobile/features/onboarding/profile/basic_profile_screen.dart';
import 'package:frndu_mobile/features/onboarding/role/role_screen.dart';
import 'package:frndu_mobile/features/payouts/payouts_routes.dart';
import 'package:frndu_mobile/features/safety/safety_routes.dart';
import 'package:frndu_mobile/features/settings/settings_routes.dart';
import 'package:frndu_mobile/features/system/system_state_screen.dart';
import 'package:frndu_mobile/features/verification/verification_routes.dart';
import 'package:frndu_mobile/features/wallet/wallet_routes.dart';

/// Design IDs that are not `/screen/<id>` routes: screens with their own path (01, 02, 03),
/// and sheets, drawers and overlays opened over another screen.
const nonRouteScreens = {'01', '01.1', '02', '03', '38'};

/// Release builds must not reach a development stub (review M-20). Throws in release when a
/// screen of the design set ([ScreenIds.phaseOf]) has no builder yet; a no-op in debug and
/// profile builds, where the stub shows instead.
void assertAllScreensBuilt() {
  if (!kReleaseMode) return;
  final missing = [
    for (final id in ScreenIds.phaseOf.keys)
      if (!screenBuilders.containsKey(id) && !nonRouteScreens.contains(id)) id,
  ];
  if (missing.isNotEmpty) {
    throw StateError('Release build with unbuilt screens: ${missing.join(', ')}. Build debug or profile.');
  }
}

/// The screens reached by design ID (`AppRoutes.screen`). 01, 02 and 03 have their own
/// routes; an ID that is not here opens the development stub (debug and profile builds).
final Map<String, ScreenBuilder> screenBuilders = {
  '03A': (p) => AccountRestoreScreen(params: p),
  '04': (p) => GenderScreen(params: p),
  '05': (p) => RoleScreen(params: p),
  '06': (p) => BasicProfileScreen(params: p),
  '06A': (p) => LivePhotoScreen(params: p),
  '06.1': (p) => UnderageBlockedScreen(params: p),
  '12': (p) => PermissionsPrimerScreen(params: p),
  '56': (p) => AccountRestrictedScreen(params: p),
  '57': (p) => StrikeNoticeScreen(params: p),
  '64': (p) => SystemStateScreen(params: p),
  '68': (p) => LegalViewerScreen(params: p),
  ...homeScreens,
  ...matchScreens,
  ...hostsScreens,
  ...verificationScreens,
  ...hostOnboardingScreens,
  ...callsScreens,
  ...walletScreens,
  ...hostOpsScreens,
  ...chatScreens,
  ...safetyScreens,
  ...payoutsScreens,
  ...settingsScreens,
};
