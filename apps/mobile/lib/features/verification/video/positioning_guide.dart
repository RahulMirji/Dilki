import 'package:flutter/widgets.dart';

/// Examples teach framing only; they never represent a live face-detection result.
enum PositioningExample { correct, incorrect }

abstract final class PositioningGuideArt {
  static const correct = 'assets/verification/position_correct.webp';
  static const incorrect = 'assets/verification/position_incorrect.webp';
}

class PositioningGuideImage extends StatelessWidget {
  const PositioningGuideImage({super.key, required this.example});
  final PositioningExample example;

  @override
  Widget build(BuildContext context) => Image.asset(
    example == PositioningExample.correct ? PositioningGuideArt.correct : PositioningGuideArt.incorrect,
    fit: BoxFit.cover,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
    excludeFromSemantics: true,
  );
}
