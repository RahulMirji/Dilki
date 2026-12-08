import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:flutter/painting.dart';

/// Versioned public presets are identical to the bundled catalogue. Resolving them
/// locally also handles historical emulator-only media origins on physical phones.
AssetImage? presetAvatarImage(String? url) {
  final uri = url == null ? null : Uri.tryParse(url);
  if (uri == null || uri.pathSegments.isEmpty) return null;
  for (final preset in AvatarPalette.presets) {
    if (uri.path.endsWith('/presets/${preset.id}.webp')) return AssetImage(preset.assetPath);
  }
  return null;
}
