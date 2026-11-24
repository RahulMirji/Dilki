import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/account/restore/account_restore_screen.dart';
import 'package:dilki_mobile/features/account/restricted/account_restricted_screen.dart';
import 'package:dilki_mobile/features/account/strike/strike_notice_screen.dart';
import 'package:dilki_mobile/features/account/underage/underage_blocked_screen.dart';
import 'package:dilki_mobile/features/calls/calls_routes.dart';
import 'package:dilki_mobile/features/chat/chat_routes.dart';
import 'package:dilki_mobile/features/home/home_routes.dart';
import 'package:dilki_mobile/features/host_onboarding/host_onboarding_routes.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_routes.dart';
import 'package:dilki_mobile/features/hosts/hosts_routes.dart';
import 'package:dilki_mobile/features/legal/legal_viewer_screen.dart';
import 'package:dilki_mobile/features/match/match_routes.dart';
import 'package:dilki_mobile/features/onboarding/gender/gender_screen.dart';
import 'package:dilki_mobile/features/onboarding/live_photo/live_photo_screen.dart';
import 'package:dilki_mobile/features/onboarding/permissions/permissions_primer_screen.dart';
import 'package:dilki_mobile/features/onboarding/profile/basic_profile_screen.dart';
import 'package:dilki_mobile/features/onboarding/role/role_screen.dart';
import 'package:dilki_mobile/features/payouts/payouts_routes.dart';
import 'package:dilki_mobile/features/safety/safety_routes.dart';
import 'package:dilki_mobile/features/settings/settings_routes.dart';
import 'package:dilki_mobile/features/system/system_state_screen.dart';
import 'package:dilki_mobile/features/verification/verification_routes.dart';
import 'package:dilki_mobile/features/wallet/wallet_routes.dart';

/// Design IDs that are not `/screen/<id>` routes: screens with their own path (01, 02, 03), the
/// shell that wraps the tab screens (00), and sheets, drawers and overlays opened over another
/// screen (01.1, 00.1 side drawer, 13.1 Quick Match sheet, 22 Low Balance and 38 Moderation in a call).
const nonRouteScreens = {'00', '00.1', '01', '01.1', '02', '03', '13.1', '22', '38'};

/// The screens reached by design ID (`AppRoutes.screen`). 01, 02 and 03 have their own routes.
/// Every other screen of the design set (`ScreenIds.all`) is here; test/unit/navigation_test.dart
/// checks it.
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
