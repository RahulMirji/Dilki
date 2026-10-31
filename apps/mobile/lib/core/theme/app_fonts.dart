/// Font families bundled in `pubspec.yaml`.
abstract final class AppFonts {
  static const jakarta = 'PlusJakartaSans';
  static const devanagari = 'NotoSansDevanagari';
  static const kannada = 'NotoSansKannada';
  static const tamil = 'NotoSansTamil';
  static const telugu = 'NotoSansTelugu';

  /// The Indian scripts of the app languages. Plus Jakarta Sans has none of their glyphs, so
  /// these follow it (or the script's own family) as fallbacks.
  static const indic = [devanagari, kannada, tamil, telugu];

  /// Plus Jakarta Sans vertical metrics per em (hhea and OS/2 typo agree: 1038 / -222 of 1000).
  static const jakartaAscent = 1.038;
  static const jakartaDescent = 0.222;
}

/// The bundled family that draws [text]: the Noto family of the first Indian script in it,
/// else Plus Jakarta Sans. The frames set Devanagari in Noto Sans Devanagari, so the app does
/// the same for every Indian script.
String fontFamilyFor(String text) {
  for (final rune in text.runes) {
    if (rune >= 0x0900 && rune <= 0x097F) return AppFonts.devanagari;
    if (rune >= 0x0B80 && rune <= 0x0BFF) return AppFonts.tamil;
    if (rune >= 0x0C00 && rune <= 0x0C7F) return AppFonts.telugu;
    if (rune >= 0x0C80 && rune <= 0x0CFF) return AppFonts.kannada;
  }
  return AppFonts.jakarta;
}

/// True when [text] contains an Indian script (Hindi, Kannada, Tamil or Telugu).
bool containsIndic(String text) => fontFamilyFor(text) != AppFonts.jakarta;
