import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/features/account/restore/account_restore_screen.dart';
import 'package:frndu_mobile/features/account/restricted/account_restricted_screen.dart';
import 'package:frndu_mobile/features/account/strike/strike_notice_screen.dart';
import 'package:frndu_mobile/features/account/underage/underage_blocked_screen.dart';
import 'package:frndu_mobile/features/legal/legal_viewer_screen.dart';
import 'package:frndu_mobile/features/onboarding/gender/gender_screen.dart';
import 'package:frndu_mobile/features/onboarding/live_photo/live_photo_screen.dart';
import 'package:frndu_mobile/features/onboarding/permissions/permissions_primer_screen.dart';
import 'package:frndu_mobile/features/onboarding/profile/basic_profile_screen.dart';
import 'package:frndu_mobile/features/onboarding/role/role_screen.dart';
import 'package:frndu_mobile/features/system/system_state_screen.dart';

/// Builds a screen from the query parameters of its route (`/screen/<id>?reason=...`).
typedef ScreenBuilder = Widget Function(Map<String, String> params);

/// The screens reached by design ID (`AppRoutes.screen`). 01, 02 and 03 have their own
/// routes; an ID that is not here opens the development stub.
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
};
