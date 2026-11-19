import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/calls/widgets/call_frame.dart';

/// `video_scene()` of the design generator (`_gen/lib2.py`): the other person full-bleed
/// (a photo now, the remote video track later via [video]), the Navy shades at the top
/// (0 to 180) and bottom (380 to 602), Navy below 600, an optional blur and Navy veil.
///
/// The frame draws the picture 550 x 600 at x -80, top aligned ("xMidYMin slice"), over a
/// Coral Tint fill with a Navy band from y 560.
///
/// On the real screen the picture spans the width plus the frame's 80 px each side, and the
/// bottom shade and Navy keep their distance from the bottom ([CallFrame.bottom]), so the
/// bottom-anchored name and controls stay on Navy; the picture grows to fill the extra height.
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
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) => _build(CallFrame.of(context, c)));

  Widget _build(CallFrame f) {
    final image = photo;
    final surface = video;
    final w = f.size.width;
    final h = f.size.height;
    // The picture ends at y 600 on the frame, and moves down with the bottom-anchored content.
    final pictureBottom = 600 + f.bottom;
    // Laid out over the generator's whole group (x -80 to 470, y -40 to 884 on the frame) so the
    // blur pulls in the picture beyond the screen edges as the frame's filter does.
    Widget scene = SizedBox(
      width: w + 160,
      height: h + 80,
      child: Stack(
        children: [
          Positioned(
            left: 40,
            top: 0,
            width: w + 80,
            height: h + 80,
            child: const ColoredBox(color: AppColors.coralTint),
          ),
          Positioned(
            left: 40,
            top: pictureBottom,
            width: w + 80,
            height: h + 80 - pictureBottom,
            child: const ColoredBox(color: AppColors.navy),
          ),
          if (surface != null)
            Positioned(left: 80, top: 40, width: w, height: pictureBottom, child: surface)
          else if (image != null)
            Positioned(
              left: 0,
              top: 40,
              width: w + 160,
              height: pictureBottom,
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
            Positioned(left: -80, top: -40, width: w + 160, height: h + 80, child: scene),
            Positioned(left: 0, top: 0, right: 0, height: 180, child: _Shade(_top)),
            Positioned(left: 0, top: 380 + f.bottom, right: 0, height: 222, child: _Shade(_bottom)),
            Positioned(
              left: 0,
              top: pictureBottom,
              right: 0,
              bottom: 0,
              child: const ColoredBox(color: AppColors.navy),
            ),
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
