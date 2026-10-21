/// An exported illustration: a PNG asset (1x to 4x variants) plus where its top-left
/// sits relative to the anchor point the screen positions it by.
///
/// The values come from `tool/design/export_art.py`; see `art_assets.g.dart`.
class ArtSpec {
  const ArtSpec(this.asset, {required this.dx, required this.dy, required this.width, required this.height});

  final String asset;

  /// Offset of the asset's top-left from the anchor, in logical pixels.
  final double dx;
  final double dy;

  /// Logical size of the asset (the 1x PNG size).
  final double width;
  final double height;
}
