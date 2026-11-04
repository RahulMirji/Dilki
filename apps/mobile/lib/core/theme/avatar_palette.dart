import 'dart:ui';

/// A preset avatar theme definition with an emoji glyph and background gradient colors.
class PresetAvatarTheme {
  const PresetAvatarTheme({
    required this.id,
    required this.emoji,
    required this.gradientTop,
    required this.gradientBottom,
  });

  final String id;
  final String emoji;
  final Color gradientTop;
  final Color gradientBottom;
}

/// 20 pre-generated avatar color sets across animal, lifestyle, and fantasy themes.
abstract final class AvatarPalette {
  static const presets = <PresetAvatarTheme>[
    PresetAvatarTheme(id: 'lion', emoji: '🦁', gradientTop: Color(0xFFFFB300), gradientBottom: Color(0xFFFF6F00)),
    PresetAvatarTheme(id: 'fox', emoji: '🦊', gradientTop: Color(0xFFFF8A65), gradientBottom: Color(0xFFE64A19)),
    PresetAvatarTheme(id: 'panda', emoji: '🐼', gradientTop: Color(0xFFA7F3D0), gradientBottom: Color(0xFF059669)),
    PresetAvatarTheme(id: 'unicorn', emoji: '🦄', gradientTop: Color(0xFFE9D5FF), gradientBottom: Color(0xFF9333EA)),
    PresetAvatarTheme(id: 'tiger', emoji: '🐯', gradientTop: Color(0xFFFCD34D), gradientBottom: Color(0xFFD97706)),
    PresetAvatarTheme(id: 'koala', emoji: '🐨', gradientTop: Color(0xFFBAE6FD), gradientBottom: Color(0xFF0284C7)),
    PresetAvatarTheme(id: 'cat', emoji: '🐱', gradientTop: Color(0xFFFBCFE8), gradientBottom: Color(0xFFDB2777)),
    PresetAvatarTheme(id: 'dog', emoji: '🐶', gradientTop: Color(0xFFFED7AA), gradientBottom: Color(0xFFEA580C)),
    PresetAvatarTheme(id: 'flower', emoji: '🌸', gradientTop: Color(0xFFF472B6), gradientBottom: Color(0xFFBE185D)),
    PresetAvatarTheme(id: 'lightning', emoji: '⚡', gradientTop: Color(0xFF67E8F9), gradientBottom: Color(0xFF2563EB)),
    PresetAvatarTheme(id: 'crown', emoji: '👑', gradientTop: Color(0xFFFDE047), gradientBottom: Color(0xFFB45309)),
    PresetAvatarTheme(id: 'rocket', emoji: '🚀', gradientTop: Color(0xFF818CF8), gradientBottom: Color(0xFF4338CA)),
    PresetAvatarTheme(id: 'mask', emoji: '🎭', gradientTop: Color(0xFFC084FC), gradientBottom: Color(0xFF6B21A8)),
    PresetAvatarTheme(id: 'palette', emoji: '🎨', gradientTop: Color(0xFF6EE7B7), gradientBottom: Color(0xFF0D9488)),
    PresetAvatarTheme(id: 'headphones', emoji: '🎧', gradientTop: Color(0xFFA3E635), gradientBottom: Color(0xFF15803D)),
    PresetAvatarTheme(id: 'star', emoji: '🌟', gradientTop: Color(0xFFFACC15), gradientBottom: Color(0xFFF97316)),
    PresetAvatarTheme(id: 'butterfly', emoji: '🦋', gradientTop: Color(0xFF38BDF8), gradientBottom: Color(0xFF1D4ED8)),
    PresetAvatarTheme(id: 'chick', emoji: '🐥', gradientTop: Color(0xFFFEF08A), gradientBottom: Color(0xFFEAB308)),
    PresetAvatarTheme(id: 'octopus', emoji: '🐙', gradientTop: Color(0xFFF43F5E), gradientBottom: Color(0xFF7C3AED)),
    PresetAvatarTheme(id: 'dolphin', emoji: '🐬', gradientTop: Color(0xFF22D3EE), gradientBottom: Color(0xFF0369A1)),
  ];
}

