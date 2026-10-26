import 'package:frndu_mobile/l10n/app_localizations.dart';

/// A host call length or talk time as the frames show it: "12m 30s" under an hour, "1h 20m" from
/// one hour on.
String hostDuration(AppLocalizations l, int seconds) {
  if (seconds >= 3600) return l.callHistoryDurationHm(seconds ~/ 3600, seconds % 3600 ~/ 60);
  return l.callHistoryDurationMs(seconds ~/ 60, (seconds % 60).toString().padLeft(2, '0'));
}
