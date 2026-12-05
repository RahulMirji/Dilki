import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/status/verification_success_mark.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Keep headings balanced while cards and actions follow the screen's full content width.
Widget _statusHeading(String text, {bool announce = false}) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 342),
    child: Semantics(
      header: true,
      liveRegion: announce,
      child: FText(text, style: AppText.h1, align: TextAlign.center),
    ),
  ),
);

/// Centers status content in the available safe area and scrolls when text needs more room.
Widget _statusLayout({required Widget content, Widget? banner}) => DilkiBackground(
  child: SafeArea(
    child: Column(
      children: [
        if (banner != null) Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 0), child: banner),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => NavigationScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: SizedBox(width: double.infinity, child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

/// A failed status request does not change the application's eligibility or decision.
class UnavailableStatusView extends StatelessWidget {
  const UnavailableStatusView({
    super.key,
    this.failure,
    this.retrying = false,
    required this.online,
    required this.onRetry,
    this.onSignOut,
    this.onContactSupport,
  });

  final AppFailure? failure;
  final bool retrying;
  final bool online;
  final VoidCallback onRetry;
  final VoidCallback? onSignOut;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _statusLayout(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FailureStateCard(
            title: l.verificationStatusUnavailableTitle,
            failure: failure,
            online: online,
            busy: retrying,
            onRetry: onRetry,
          ),
          if (onContactSupport != null) ...[
            const SizedBox(height: 12),
            LinkRow(label: l.resultContactSupport, onTap: onContactSupport),
          ],
          if (onSignOut != null) ...[const SizedBox(height: 12), LinkRow(label: l.settingsLogOut, onTap: onSignOut)],
        ],
      ),
    );
  }
}

/// 10 Verification Pending: clock, centered review status and expected time. No guest exit.
class PendingView extends StatelessWidget {
  const PendingView({super.key, required this.takingLonger, required this.offline, this.onSignOut});

  final bool takingLonger;
  final bool offline;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _statusLayout(
      banner: offline ? PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline) : null,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HeroArt(ArtAssets.heroClock, height: 160),
          const SizedBox(height: 24),
          _statusHeading(l.pendingTitle),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: FText(
              takingLonger ? l.pendingTakingLonger : l.pendingUsually,
              style: AppText.bodyLarge,
              align: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          _NotifyCard(text: l.pendingNotify),
          if (onSignOut != null) ...[const SizedBox(height: 12), LinkRow(label: l.settingsLogOut, onTap: onSignOut)],
        ],
      ),
    );
  }
}

class _NotifyCard extends StatelessWidget {
  const _NotifyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: Glass(radius: 20)),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
            child: Row(
              children: [
                const LucideIcon(LucideGlyph.bell, color: AppColors.blue),
                const SizedBox(width: 12),
                Expanded(child: FText(text, style: AppText.body)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The pending banner (10 Persistent-Banner-Component): placed under the top bar of 13
/// while a host application is in review.
class PendingBanner extends StatelessWidget {
  const PendingBanner({super.key});

  @override
  Widget build(BuildContext context) =>
      PersistentBanner(message: AppLocalizations.of(context).pendingBanner, variant: BannerVariant.clock);
}

/// 11 Approved: original artwork, one-shot confirmation and the next setup step.
class ApprovedView extends StatelessWidget {
  const ApprovedView({super.key, required this.onLaunch});

  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _statusLayout(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VerificationSuccessMark(
            child: Image.asset(
              'assets/verification/host_verification_success.webp',
              height: 200,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 20),
          _statusHeading(l.resultVerified, announce: true),
          const SizedBox(height: 8),
          FText(l.resultWelcome, style: AppText.bodyLarge, align: TextAlign.center),
          const SizedBox(height: 16),
          DilkiButton(
            label: l.resultContinueSetup,
            kind: DilkiButtonKind.coral,
            iconRight: LucideGlyph.arrowRight,
            onPressed: onLaunch,
          ),
        ],
      ),
    );
  }
}

/// 11 B and C share the compact status layout and retain the admin's selected reason.
class RejectedView extends StatelessWidget {
  const RejectedView({
    super.key,
    required this.reason,
    required this.onReapply,
    required this.onContactSupport,
    this.permanent = false,
    this.retryAt,
  });

  final RejectReason reason;
  final bool permanent;
  final DateTime? retryAt;
  final VoidCallback? onReapply;

  /// Null hides Contact Support (no support link in the config).
  final VoidCallback? onContactSupport;

  static String reasonTitle(AppLocalizations l, RejectReason r) => switch (r) {
    RejectReason.poorLighting => l.resultReasonPoorLightingTitle,
    RejectReason.scriptMismatch => l.resultReasonScriptMismatchTitle,
    RejectReason.livenessFailed => l.resultReasonLivenessFailedTitle,
    RejectReason.faceNotVisible => l.resultReasonFaceNotVisibleTitle,
    RejectReason.suspectedMinor => l.resultReasonSuspectedMinorTitle,
    RejectReason.duplicateAccount => l.resultReasonDuplicateAccountTitle,
  };

  static String reasonText(AppLocalizations l, RejectReason r) => switch (r) {
    RejectReason.poorLighting => l.resultReasonPoorLighting,
    RejectReason.scriptMismatch => l.resultReasonScriptMismatch,
    RejectReason.livenessFailed => l.resultReasonLivenessFailed,
    RejectReason.faceNotVisible => l.resultReasonFaceNotVisible,
    RejectReason.suspectedMinor => l.resultReasonSuspectedMinor,
    RejectReason.duplicateAccount => l.resultReasonDuplicateAccount,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final retry = retryAt;
    return _statusLayout(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset('assets/verification/host_verification_retry.webp', height: 200, excludeFromSemantics: true),
          const SizedBox(height: 20),
          _statusHeading(permanent ? l.resultPermanentTitle : l.resultRejectedTitle, announce: true),
          if (permanent) ...[
            const SizedBox(height: 8),
            FText(l.resultPermanentBody, style: AppText.bodyLarge, align: TextAlign.center),
          ],
          const SizedBox(height: 16),
          Semantics(
            key: const ValueKey('verification-rejection-reason'),
            liveRegion: true,
            child: CustomPaint(
              painter: const GlassPainter(radius: 20, shadow: false),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.coralTint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FText(l.resultReasonLabel, style: AppText.caption),
                      const SizedBox(height: 4),
                      FText(reasonTitle(l, reason), style: AppText.bodyMedium),
                      if (!permanent) ...[const SizedBox(height: 8), FText(reasonText(l, reason), style: AppText.body)],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!permanent && onReapply == null) ...[
            const SizedBox(height: 12),
            FText(
              retry == null
                  ? l.resultRetryUnavailable
                  : l.resultRetryAfter(DateFormat.yMMMd(l.localeName).add_jm().format(retry.toLocal())),
              style: AppText.body,
              align: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          if (!permanent)
            DilkiButton(
              label: l.resultReapply,
              kind: DilkiButtonKind.coral,
              iconRight: LucideGlyph.refreshCw,
              onPressed: onReapply,
            )
          else if (onContactSupport != null)
            LinkRow(label: l.resultContactSupport, onTap: onContactSupport),
        ],
      ),
    );
  }
}
