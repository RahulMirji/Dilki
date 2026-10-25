import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';

/// The banner under the top bar of 04 and 05 (`top_msg()` in the design generator).
enum TopNotice { error, offline }

class TopNoticeBanner extends StatelessWidget {
  const TopNoticeBanner(this.notice, {super.key});

  final TopNotice notice;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return switch (notice) {
      TopNotice.error => PersistentBanner(message: l.genericError, variant: BannerVariant.error),
      TopNotice.offline => PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
    };
  }
}
