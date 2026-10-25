import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/shared/art/art_spec.dart';

/// An exported illustration at its exact logical size (decorative, excluded from semantics).
class ArtImage extends StatelessWidget {
  const ArtImage(this.spec, {super.key});

  final ArtSpec spec;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      spec.asset,
      width: spec.width,
      height: spec.height,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
  }
}

/// A box of [height] (centered on the screen width, like the frames' heroes) with [spec]
/// placed at its offset from the box's top center.
class HeroArt extends StatelessWidget {
  const HeroArt(this.spec, {super.key, required this.height});

  final ArtSpec spec;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          clipBehavior: Clip.none,
          children: [Positioned(left: c.maxWidth / 2 + spec.dx, top: spec.dy, child: ArtImage(spec))],
        ),
      ),
    );
  }
}
