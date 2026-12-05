import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:flutter/widgets.dart';

/// The app's faceted currency jewel, shared by balances, prices and reward artwork.
class DiamondIcon extends StatelessWidget {
  const DiamondIcon({super.key, this.size = 24, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final jewel = Image.asset(
      DiamondArt.gem,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return semanticLabel == null ? ExcludeSemantics(child: jewel) : Semantics(label: semanticLabel, child: jewel);
  }
}
