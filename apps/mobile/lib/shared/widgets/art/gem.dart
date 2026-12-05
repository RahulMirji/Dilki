import 'package:dilki_mobile/shared/widgets/icons/diamond_icon.dart';
import 'package:flutter/widgets.dart';

/// Decorative currency artwork for offer piles and banners, matching the shared jewel.
class GemArt extends StatelessWidget {
  const GemArt({super.key, required this.size, this.alpha = 1});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: alpha,
    child: DiamondIcon(size: size),
  );
}
