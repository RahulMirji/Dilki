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
  static const offerTreasure = 'assets/art/offer-treasure-v1.webp';
  static const bundles = [gem, pair, trio, crystals, popularCrystals, chest, smallChest, mediumChest, largeChest];
  static const assets = [...bundles, balanceCrystals, offerTreasure];

  static const _knownCodes = [
    'basic',
    'starter',
    'mini',
    'bronze',
    'silver',
    'gold',
    'platinum',
    'diamond',
    'pro',
    'premium',
    'ultimate',
    'mega',
  ];

  /// Picks the matching card illustration for a selected package without inventing new assets.
  static String bundleAsset({int? index, String? bundleId, String? bundleName, int? diamonds, int denomination = 1}) {
    if (index != null && index >= 0) return bundles[index.clamp(0, bundles.length - 1)];
    for (final candidate in [bundleName, bundleId]) {
      if (candidate != null) {
        final codeIndex = _knownCodes.indexOf(candidate.trim().toLowerCase());
        if (codeIndex >= 0) return bundles[codeIndex.clamp(0, bundles.length - 1)];
      }
    }
    if (diamonds != null && denomination > 0) {
      final whole = diamonds / denomination;
      if (whole < 400) return gem;
      if (whole < 700) return pair;
      if (whole < 1000) return trio;
      if (whole < 1400) return crystals;
      if (whole < 1800) return popularCrystals;
      if (whole < 2300) return chest;
      if (whole < 4000) return smallChest;
      if (whole < 6000) return mediumChest;
      return largeChest;
    }
    return gem;
  }
}
