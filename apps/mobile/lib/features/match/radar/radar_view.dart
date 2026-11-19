import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/match/data/match_repository.dart';
import 'package:frndu_mobile/features/match/radar/radar_controller.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/art/art_spec.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/action_area.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 15 Matching Radar, drawn from its inputs (`radar_body()` in `_gen/screens_e.py`).
class RadarView extends StatelessWidget {
  const RadarView({
    super.key,
    required this.mode,
    required this.phase,
    required this.offline,
    required this.photo,
    required this.initial,
    required this.orbitTurns,
    required this.onCancel,
    required this.onTryAgain,
    required this.onBackHome,
  });

  final MatchMode mode;
  final RadarPhase phase;
  final bool offline;

  /// The user's own photo in the centre (from the API), or null for the letter fallback.
  final ImageProvider? photo;
  final String? initial;

  /// Rotation of the decorative orbit (turns); null when motion is reduced (no orbit drawn).
  final Animation<double>? orbitTurns;
  final VoidCallback? onCancel;
  final VoidCallback onTryAgain;
  final VoidCallback onBackHome;

  /// The radar's center in the 390 x 844 frame. On screen it is centered horizontally, and the
  /// art and copy keep their offset from the middle of the space between the insets (frame 47
  /// to 810); the mode pill and the banner stay under the status bar, the buttons at the bottom.
  static const _cy = 340.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final top = pad.top;
    final cx = size.width / 2;
    final dy = top - 47;
    final mid = (top + size.height - pad.bottom - (47 + 810)) / 2;
    if (phase == RadarPhase.noHosts) {
      return FrnduBackground(
        child: Stack(
          children: [
            Positioned(
              left: cx + ArtAssets.heroClock.dx,
              top: 150 + mid + ArtAssets.heroClock.dy,
              child: ArtImage(ArtAssets.heroClock),
            ),
            Positioned(
              // The generator wraps at 300 px with estimated widths; real glyphs need 280 to
              // break after "available" as drawn.
              left: 24,
              right: 24,
              top: 350 + mid,
              child: Center(
                child: SizedBox(
                  width: 280,
                  child: Column(
                    children: [
                      FText(l.radarNoHostsTitle, style: AppText.h2, align: TextAlign.center),
                      const SizedBox(height: 8),
                      FText(l.radarNoHostsBody, style: AppText.body, color: AppColors.slate, align: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ActionArea(
                children: [
                  FrnduButton(label: l.radarTryAgain, onPressed: offline ? null : onTryAgain),
                  FrnduButton(label: l.radarBackHome, kind: FrnduButtonKind.ghost, onPressed: onBackHome),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final cancelled = phase == RadarPhase.cancelling || phase == RadarPhase.cancelled;
    final title = offline
        ? l.radarWaiting
        : switch (phase) {
            RadarPhase.stillLooking => l.radarStillLooking,
            RadarPhase.cancelling || RadarPhase.cancelled => l.radarCancelling,
            _ => l.radarSearching,
          };
    final body = phase == RadarPhase.stillLooking && !offline ? l.radarStillBody : l.radarUsually;
    final pillTop = (offline ? 111.0 : 63.0) + dy;
    final turns = orbitTurns;

    Widget at(ArtSpec spec, Widget child) =>
        Positioned(left: cx + spec.dx, top: _cy + mid + spec.dy, width: spec.width, height: spec.height, child: child);

    return FrnduBackground(
      child: Stack(
        children: [
          if (offline)
            Positioned(
              left: 24,
              right: 24,
              top: 63 + dy,
              child: PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: pillTop,
            child: Center(
              child: _ModePill(mode: mode, label: mode == MatchMode.video ? l.radarVideoMatch : l.radarVoiceMatch),
            ),
          ),
          at(ArtAssets.radarBase, ArtImage(ArtAssets.radarBase)),
          Positioned(
            left: cx - 52,
            top: _cy + mid - 52,
            child: _Photo(photo: photo, initial: initial, dim: cancelled),
          ),
          if (turns != null && !cancelled)
            at(
              ArtAssets.radarOrbit,
              RepaintBoundary(
                child: RotationTransition(
                  turns: turns,
                  alignment: Alignment(
                    -1 + 2 * -ArtAssets.radarOrbit.dx / ArtAssets.radarOrbit.width,
                    -1 + 2 * -ArtAssets.radarOrbit.dy / ArtAssets.radarOrbit.height,
                  ),
                  child: ArtImage(ArtAssets.radarOrbit),
                ),
              ),
            ),
          Positioned(
            left: 24,
            right: 24,
            top: _cy + 150 + 32 + mid,
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  FText(title, style: AppText.h3, align: TextAlign.center),
                  const SizedBox(height: 8),
                  FText(body, style: AppText.body, color: AppColors.slate, align: TextAlign.center),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ActionArea(
              children: [
                FrnduButton(
                  label: l.radarCancel,
                  kind: FrnduButtonKind.secondary,
                  onPressed: cancelled ? null : onCancel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({required this.mode, required this.label});

  final MatchMode mode;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: Stack(
        children: [
          const Positioned.fill(child: Glass(radius: 16)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LucideIcon(
                  mode == MatchMode.video ? LucideGlyph.video : LucideGlyph.phone,
                  size: 18,
                  color: AppColors.blue,
                ),
                const SizedBox(width: 6),
                BaselineBox(
                  baseline: 21,
                  style: AppText.label,
                  child: FText(label, style: AppText.label, color: AppColors.blue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.photo, required this.initial, required this.dim});

  final ImageProvider? photo;
  final String? initial;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    return ClipOval(
      child: SizedBox.square(
        dimension: 104,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.blueTint),
            if (image != null)
              Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true)
            else if (initial != null)
              Center(
                child: FText(initial!, style: AppText.h1, color: AppColors.blue),
              ),
            if (dim) ColoredBox(color: AppColors.cream.withValues(alpha: 0.45)),
          ],
        ),
      ),
    );
  }
}
