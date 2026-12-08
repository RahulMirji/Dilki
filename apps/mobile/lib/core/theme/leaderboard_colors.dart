import 'package:flutter/painting.dart';

/// Palette sampled from the approved leaderboard raster, independent of the dashboard.
abstract final class LeaderboardColors {
  static const ink = Color(0xFF050426);
  static const slate = Color(0xFF4E528B);
  static const blue = Color(0xFF2823FF);
  static const blueLight = Color(0xFF8994FF);
  static const blueDeep = Color(0xFF2518FF);
  static const white = Color(0xFFFFFFFF);
  static const lavender = Color(0xFFEAE5FF);
  static const avatarRim = Color(0xFFB9A0EE);
  static const rim = Color(0xFF4C5BFF);
  static const rank = Color(0xFFCED4FF);
  static const gold = Color(0xFFFFD343);
  static const bronze = Color(0xFFFFAC24);
  static const bronzeInk = Color(0xFF6F1D08);
  static const navTop = Color(0xFF8E9AFF);
  static const navBottom = Color(0xFF3B26FF);
  static const glowPink = Color(0xFFFFC8F5);

  // Three columns, six rows. Vertex interpolation follows the reference's background.
  static const backdrop = [
    Color(0xFFEFEEFC),
    Color(0xFFCEDAFD),
    Color(0xFFAEBEF9),
    Color(0xFFEAE6FC),
    Color(0xFFE8E7FF),
    Color(0xFFC2CDFC),
    Color(0xFFE8E3FD),
    Color(0xFFE8DFFF),
    Color(0xFFDEE0FC),
    Color(0xFFEEE0FD),
    Color(0xFFD7D7FF),
    Color(0xFFDBDCFD),
    Color(0xFFF3D9FC),
    Color(0xFFDBDBFF),
    Color(0xFFE2E5FC),
    Color(0xFFF5D6FC),
    Color(0xFFF3EEFD),
    Color(0xFFEBECFD),
  ];
}
