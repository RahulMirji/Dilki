/// Font families bundled in `pubspec.yaml`.
abstract final class AppFonts {
  static const jakarta = 'PlusJakartaSans';
  static const devanagari = 'NotoSansDevanagari';

  /// Plus Jakarta Sans vertical metrics per em (hhea and OS/2 typo agree: 1038 / -222 of 1000).
  static const jakartaAscent = 1.038;
  static const jakartaDescent = 0.222;
}

/// True when [text] contains Devanagari. The frames set such text in Noto Sans Devanagari
/// (Plus Jakarta Sans has no Devanagari glyphs), so the app does the same.
bool containsDevanagari(String text) {
  for (final rune in text.runes) {
    if (rune >= 0x0900 && rune <= 0x097F) return true;
  }
  return false;
}
