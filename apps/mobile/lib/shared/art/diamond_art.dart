/// Shared currency artwork. See docs/engineering/diamond-wallet-art.md for provenance.
abstract final class DiamondArt {
  static const gem = 'assets/art/diamond-gem.webp';
  static const crystals = 'assets/art/diamond-crystals.webp';
  static const chest = 'assets/art/diamond-chest.webp';
  static const pair = 'assets/art/diamond-pair.webp';
  static const trio = 'assets/art/diamond-trio.webp';
  static const popularCrystals = 'assets/art/diamond-crystals-popular.webp';
  static const smallChest = 'assets/art/diamond-chest-small.webp';
  static const mediumChest = 'assets/art/diamond-chest-medium.webp';
  static const largeChest = 'assets/art/diamond-chest-large.webp';
  static const balanceCrystals = 'assets/art/diamond-balance-crystals.webp';
  static const bundles = [gem, pair, trio, crystals, popularCrystals, chest, smallChest, mediumChest, largeChest];
  static const assets = [...bundles, balanceCrystals];
}
