import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The frames wrap headings with an estimated width table that runs wide; 330 keeps their
/// line breaks with real glyphs (as on 06.1 and 03A).
const _headingWidth = 330.0;

Widget _centered(Widget child, {double width = 342}) => Center(
  child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width),
    child: child,
  ),
);

/// A screen whose scroll content runs to the bottom of the screen behind the [actions] (which
/// paint nothing behind themselves), ending 24 px above them: [actionsHeight] is the height of
/// the action area's children.
Widget _behindActions(
  BuildContext context, {
  required Widget content,
  required ActionArea actions,
  double actionsHeight = 56,
}) {
  final room = 24 + actionsHeight + ActionArea.bottomGap + MediaQuery.paddingOf(context).bottom;
  return Stack(
    fit: StackFit.expand,
    children: [
      SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, 0, 24, room),
        child: content,
      ),
      Positioned(left: 0, right: 0, bottom: 0, child: actions),
    ],
  );
}

/// 10 Verification Pending (`s10_body()`): clock, heading, the expected time, the
/// notification card and Explore App as Guest User. No back.
class PendingView extends StatelessWidget {
  const PendingView({super.key, required this.takingLonger, required this.offline, required this.onExplore});

  final bool takingLonger;
  final bool offline;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return DilkiBackground(
      child: _behindActions(
        context,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (offline) ...[
              SizedBox(height: top + 16),
              PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
              const SizedBox(height: 24),
            ] else
              SizedBox(height: top + 40),
            const HeroArt(ArtAssets.heroClock, height: 160),
            const SizedBox(height: 24),
            _centered(
              Semantics(
                header: true,
                child: FText(l.pendingTitle, style: AppText.h1, align: TextAlign.center),
              ),
              width: _headingWidth,
            ),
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
          ],
        ),
        actions: ActionArea(
          children: [DilkiButton(label: l.pendingExploreGuest, kind: DilkiButtonKind.secondary, onPressed: onExplore)],
        ),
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

/// 11 A-Approved (`s11_approved()`): girl and badge with confetti, Host Mode pill, heading,
/// welcome and the Coral Launch Host Dashboard. The art and confetti are centered on the
/// screen as on the 390 frame (x 195).
class ApprovedView extends StatelessWidget {
  const ApprovedView({super.key, required this.onLaunch});

  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dy = MediaQuery.paddingOf(context).top - 47;
    final art = ArtAssets.heroApproved;
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: dy,
            child: const IgnorePointer(child: CustomPaint(painter: _Confetti())),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 150 + dy,
            child: HeroArt(art, height: art.dy + art.height),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 354 + dy,
            child: Column(
              children: [
                Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(16)),
                  child: BaselineBox(
                    baseline: 21,
                    style: AppText.label,
                    child: FText(l.resultHostMode, style: AppText.label, color: AppColors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: FText(l.resultVerified, style: AppText.display, align: TextAlign.center),
                ),
                const SizedBox(height: 8),
                FText(l.resultWelcome, style: AppText.bodyLarge, align: TextAlign.center),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ActionArea(
              children: [
                DilkiButton(
                  label: l.resultLaunchDashboard,
                  kind: DilkiButtonKind.coral,
                  iconRight: LucideGlyph.arrowRight,
                  onPressed: onLaunch,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `confetti()`: still pieces (the frames draw one moment; nothing moves under reduced motion).
class _Confetti extends CustomPainter {
  const _Confetti();

  // (x, y, color, rotation) of the frame's 8 x 14 pieces.
  static const _pieces = [
    (84.0, 176.0, AppColors.blue, -20.0),
    (300.0, 166.0, AppColors.coral, 30.0),
    (66.0, 256.0, AppColors.coral, 40.0),
    (318.0, 250.0, AppColors.blue, -30.0),
    (120.0, 146.0, AppColors.coral, 10.0),
    (270.0, 138.0, AppColors.blue, 60.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // The pieces are placed around the frame's center line (x 195).
    final dx = (size.width - 390) / 2;
    for (final (x, y, c, rot) in _pieces) {
      canvas
        ..save()
        ..translate(dx + x + 4, y + 7)
        ..rotate(rot * math.pi / 180)
        ..drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -7, 8, 14), const Radius.circular(3)),
          Paint()..color = c,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => false;
}

/// 11 B (reason banner and Re-apply Now) and C (permanent: Contact Support only).
class RejectedView extends StatelessWidget {
  const RejectedView({super.key, required this.reason, required this.onReapply, required this.onContactSupport});

  /// Null: the permanent rejection (C).
  final RejectReason? reason;
  final VoidCallback? onReapply;

  /// Null hides Contact Support (no support link in the config).
  final VoidCallback? onContactSupport;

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
    final r = reason;
    return DilkiBackground(
      child: _behindActions(
        context,
        actionsHeight: r != null ? 56 : 44,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 40),
            const HeroArt(ArtAssets.heroRejected, height: 160),
            const SizedBox(height: 24),
            _centered(
              Semantics(
                header: true,
                child: FText(l.resultRejectedTitle, style: AppText.h1, align: TextAlign.center),
              ),
              width: _headingWidth,
            ),
            if (r != null) ...[
              const SizedBox(height: 24),
              PersistentBanner(message: reasonText(l, r), variant: BannerVariant.reason),
            ] else ...[
              const SizedBox(height: 12),
              FText(l.resultPermanentBody, style: AppText.body, align: TextAlign.center),
            ],
          ],
        ),
        actions: ActionArea(
          children: [
            if (r != null)
              DilkiButton(label: l.resultReapply, onPressed: onReapply)
            else if (onContactSupport != null)
              LinkRow(label: l.resultContactSupport, onTap: onContactSupport),
          ],
        ),
      ),
    );
  }
}
