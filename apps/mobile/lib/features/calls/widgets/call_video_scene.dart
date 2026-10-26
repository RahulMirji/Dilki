import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';

/// `video_scene()` of the design generator (`_gen/lib2.py`): the other person full-bleed
/// (a photo now, the remote video track later via [video]), the Navy shades at the top
/// (0 to 180) and bottom (380 to 602), Navy below 600, an optional blur and Navy veil.
///
/// The frame draws the picture 550 x 600 at x -80, top aligned ("xMidYMin slice"), over a
/// Coral Tint fill with a Navy band from y 560.
class CallVideoScene extends StatelessWidget {
  const CallVideoScene({super.key, this.photo, this.video, this.blur = false, this.dim = 0});

  /// The other person's photo (from the API) while there is no video; null for the fill alone.
  final ImageProvider? photo;

  /// The remote video surface, once media is up (takes the place of [photo]).
  final Widget? video;

  /// Blurred (18 Auto-Declined, 38 moderation).
  final bool blur;

  /// Navy veil opacity over everything (0 for none).
  final double dim;

  /// The generator's `blr` filter: feGaussianBlur stdDeviation 18.
  static const double blurSigma = 21;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final surface = video;
    // Laid out over the generator's whole group (x -80 to 470, y -40 to 884) so the blur
    // pulls in the picture beyond the screen edges as the frame's filter does.
    Widget scene = SizedBox(
      width: 550,
      height: 924,
      child: Stack(
        children: [
          const Positioned(left: 40, top: 0, width: 470, height: 924, child: ColoredBox(color: AppColors.coralTint)),
          const Positioned(left: 40, top: 600, width: 470, height: 324, child: ColoredBox(color: AppColors.navy)),
          if (surface != null)
            Positioned(left: 80, top: 40, width: 390, height: 600, child: surface)
          else if (image != null)
            Positioned(
              left: 0,
              top: 40,
              width: 550,
              height: 600,
              child: Image(
                image: image,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                excludeFromSemantics: true,
                gaplessPlayback: true,
              ),
            ),
        ],
      ),
    );
    if (blur) {
      scene = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma, tileMode: TileMode.decal),
        child: scene,
      );
    }
    return ExcludeSemantics(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(left: -80, top: -40, width: 550, height: 924, child: scene),
            Positioned(left: 0, top: 0, right: 0, height: 180, child: _Shade(_top)),
            Positioned(left: 0, top: 380, right: 0, height: 222, child: _Shade(_bottom)),
            const Positioned(left: 0, top: 600, right: 0, bottom: 0, child: ColoredBox(color: AppColors.navy)),
            if (dim > 0) ColoredBox(color: AppColors.navy.withValues(alpha: dim)),
          ],
        ),
      ),
    );
  }

  static final _top = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.navy.withValues(alpha: 0.55), AppColors.navy.withValues(alpha: 0)],
  );

  static final _bottom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.navy.withValues(alpha: 0), AppColors.navy.withValues(alpha: 0.9), AppColors.navy],
    stops: const [0, 0.75, 1],
  );
}

class _Shade extends StatelessWidget {
  const _Shade(this.gradient);

  final Gradient gradient;

  @override
  Widget build(BuildContext context) => DecoratedBox(decoration: BoxDecoration(gradient: gradient));
}
