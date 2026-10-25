import 'package:frndu_mobile/shared/art/art_spec.dart';

/// Art of the verification screens, exported from the design generator the way
/// `tool/design/export_art.py` does (`illus.hero_verify(111)`, anchor (195, 111)).
// TODO(p2d): move into export_art.py / art_assets.g.dart (shared file, not owned here).
abstract final class VerificationArt {
  /// Girl holding a phone with a face-scan bubble (07). Anchor: centre x, the y passed to hero_verify.
  static const heroVerify = ArtSpec('assets/art/hero_verify.png', dx: -127, dy: -14, width: 288, height: 187);
}
