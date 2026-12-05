import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:flutter/widgets.dart';

/// The banner under the top bar of 04 and 05 (`top_msg()` in the design generator).
enum TopNotice { error, offline }

class TopNoticeBanner extends StatelessWidget {
  const TopNoticeBanner(this.notice, {super.key, this.failure});

  final TopNotice notice;
  final AppFailure? failure;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return switch (notice) {
      TopNotice.error => PersistentBanner(
        message: FailureMessage.resolve(l, title: l.genericError, failure: failure).body,
        variant: BannerVariant.error,
      ),
      TopNotice.offline => PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
    };
  }
}
