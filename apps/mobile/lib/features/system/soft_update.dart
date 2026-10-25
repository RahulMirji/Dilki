import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/startup/startup.dart';
import 'package:frndu_mobile/features/system/external_links.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When the Soft-Update-Sheet was last offered, and for which recommended version.
class SoftUpdateOffer {
  const SoftUpdateOffer({required this.version, required this.at});

  final String version;
  final DateTime at;
}

/// The soft update is offered when the app is older than the recommended version and it was
/// not offered for that version within the server's reminder interval.
bool softUpdateDue({
  required SoftUpdatePolicy policy,
  required String appVersion,
  required DateTime now,
  SoftUpdateOffer? last,
}) {
  if (compareVersions(appVersion, policy.recommendedVersion) >= 0) return false;
  if (last == null || last.version != policy.recommendedVersion) return true;
  return !now.isBefore(last.at.add(policy.remindAfter));
}

/// Remembers the last offer on the device (shared_preferences).
class SoftUpdateReminder {
  SoftUpdateReminder(this._prefs);

  final Future<SharedPreferences> Function() _prefs;

  static const _key = 'frndu.soft_update.last_offer';

  Future<SoftUpdateOffer?> lastOffer() async {
    final saved = (await _prefs()).getString(_key);
    if (saved == null) return null;
    try {
      final j = jsonDecode(saved) as Map<String, Object?>;
      return SoftUpdateOffer(version: j['version']! as String, at: DateTime.parse(j['at']! as String));
    } on Object {
      return null; // Unreadable (an older format): offer again.
    }
  }

  Future<void> remember(SoftUpdateOffer offer) async {
    await (await _prefs()).setString(
      _key,
      jsonEncode({'version': offer.version, 'at': offer.at.toUtc().toIso8601String()}),
    );
  }
}

final softUpdateReminderProvider = Provider<SoftUpdateReminder>(
  (ref) => SoftUpdateReminder(SharedPreferences.getInstance),
);

/// 64 Soft-Update-Sheet: after the launch checks, opens the dismissible update sheet over the
/// screen the app shows next, when `GET /config` recommends a newer version and it is due.
/// Never after a 64 state (those block the app or could not load the config). Needs the
/// store link of this platform; without it there is nothing to offer.
Future<void> offerSoftUpdate(BuildContext context, StartupDecision decision) async {
  if (decision is OpenScreen && decision.screenId == '64') return;
  final navigator = Navigator.of(context, rootNavigator: true);
  final container = ProviderScope.containerOf(context, listen: false);
  final config = container.read(remoteConfigProvider).value;
  final policy = config?.softUpdate;
  final store = storeLink(config);
  if (policy == null || store == null) return;
  final reminder = container.read(softUpdateReminderProvider);
  final now = container.read(clockProvider)();
  final due = softUpdateDue(
    policy: policy,
    appVersion: container.read(appVersionProvider),
    now: now,
    last: await reminder.lastOffer(),
  );
  if (!due) return;
  // Let the route the decision opened replace the old one first, so the sheet sits on it.
  await WidgetsBinding.instance.endOfFrame;
  if (!navigator.mounted) return;
  await reminder.remember(SoftUpdateOffer(version: policy.recommendedVersion, at: now));
  if (!navigator.mounted) return;
  unawaited(
    showFrnduSheet<void>(
      navigator.context,
      builder: (sheet) => SoftUpdateSheetView(
        onUpdate: () {
          Navigator.of(sheet).pop();
          unawaited(openExternalLink(store));
        },
        onNotNow: () => Navigator.of(sheet).pop(),
      ),
    ),
  );
}

/// The sheet (`sheet(844 - 300, ...)` of `gen_64`): H3 title 24 px from the sheet top, Body
/// 8 px under it, Update (primary) and Not now (ghost) ending at the home indicator inset.
class SoftUpdateSheetView extends StatelessWidget {
  const SoftUpdateSheetView({super.key, required this.onUpdate, required this.onNotNow});

  final VoidCallback onUpdate;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FrnduSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.systemSoftUpdateTitle, style: AppText.h3)),
            const SizedBox(height: 8),
            FText(l.systemSoftUpdateBody, style: AppText.body),
            const SizedBox(height: 58),
            FrnduButton(label: l.systemSoftUpdateUpdate, onPressed: onUpdate),
            const SizedBox(height: 12),
            FrnduButton(label: l.systemSoftUpdateNotNow, onPressed: onNotNow, kind: FrnduButtonKind.ghost),
          ],
        ),
      ),
    );
  }
}
