import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';

/// 64 Offline-Banner: the non-blocking banner of a transient connection loss. While the device
/// has no network the offline [PersistentBanner] floats over [child] 12 px under the top bar
/// (24 px side margins, as the frame draws it on 13 Home); it goes away by itself when the
/// connection is back. Wrap any screen with it: `OfflineOverlay(child: screen)`.
///
/// [message] is the screen's own offline copy (13 Home: saved hosts are shown); without it
/// the banner says `offlineBanner`.
class OfflineOverlay extends ConsumerWidget {
  const OfflineOverlay({super.key, required this.child, this.message});

  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = !isOnline(ref);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (offline)
          Positioned(
            left: 24,
            right: 24,
            top: MediaQuery.paddingOf(context).top + FrnduTopBar.height + 12,
            child: PersistentBanner(
              message: message ?? AppLocalizations.of(context).offlineBanner,
              variant: BannerVariant.offline,
            ),
          ),
      ],
    );
  }
}
