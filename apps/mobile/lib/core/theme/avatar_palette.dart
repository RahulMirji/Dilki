/// A versioned, reviewed character portrait from the shared avatar catalogue.
class PresetAvatarTheme {
  const PresetAvatarTheme({required this.id, required this.gender});
  final String id;
  final String gender;
  String get assetPath => 'assets/avatars/$id.webp';
}

/// Ten male and ten female portraits. IDs match the backend catalogue and never change in place.
abstract final class AvatarPalette {
  static const presets = <PresetAvatarTheme>[
    PresetAvatarTheme(id: 'v1-male-01', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-02', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-03', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-04', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-05', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-06', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-07', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-08', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-09', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-male-10', gender: 'MALE'),
    PresetAvatarTheme(id: 'v1-female-01', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-02', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-03', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-04', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-05', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-06', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-07', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-08', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-09', gender: 'FEMALE'),
    PresetAvatarTheme(id: 'v1-female-10', gender: 'FEMALE'),
  ];
}
