import 'dart:ui';

/// The colors of the design set.
///
/// The 512 frames use 27 hex values in total (`tool/design/audit_tokens.mjs`). These are the
/// 19 `design.md` tokens plus the pressed Blue. The other 7 are illustration and flag colors;
/// they live inside the art assets and the flag package, never in UI code.
///
/// Transparency is applied to these tokens (`withValues(alpha: ...)`), exactly as the frames
/// do; no other hue may be introduced. `tool/design/audit_tokens.mjs --check` enforces it.
/// The later owner-approved loginLavender blend applies only to phone entry;
/// it does not replace any original frame token.
abstract final class AppColors {
  static const blue = Color(0xFF5B7CFA);
  static const coral = Color(0xFFE94B4B);
  static const cream = Color(0xFFFFF4D6);
  static const navy = Color(0xFF10233F);
  static const slate = Color(0xFF66758A);
  static const white = Color(0xFFFFFFFF);
  static const blueTint = Color(0xFFEAF0FF);
  static const coralTint = Color(0xFFFDE8E8);
  static const creamSurface = Color(0xFFFFF9EA);

  /// Owner-approved phone-entry panel, blending the illustration's existing blue/coral tints.
  static final loginLavender = Color.lerp(Color.lerp(blueTint, coralTint, 0.3), blue, 0.08)!;
  static const tertiary = Color(0xFF8794A5);
  static const disabledText = Color(0xFFB8C0CB);
  static const placeholder = Color(0xFF9AA6B5);
  static const border = Color(0xFFE2E7EF);
  static const cardBorder = Color(0xFFEEF1F5);
  static const skeleton = Color(0xFFE9EDF3);
  static const disabledButton = Color(0xFFD8DDE5);
  static const success = Color(0xFF21A366);
  static const warning = Color(0xFFE6A21A);

  /// Success at 12% on White (status pills).
  static const successTint = Color(0xFFE6F5EE);

  /// Warning at 14% on White (status pills).
  static const warningTint = Color(0xFFFCF1DC);
  static const error = Color(0xFFD9363E);

  /// Blue darkened about 10% for the pressed state (`design.md` §6: darken 8 to 12%).
  static const bluePressed = Color(0xFF5270E1);

  /// Scrim behind sheets and dialogs: Navy at 32% (the frames draw 0.4 x 0.8).
  static final scrim = navy.withValues(alpha: 0.32);

  /// Lighter scrim over a running call (`scrim(0.3)`: Navy at 24%), so the video stays visible.
  static final scrimLight = navy.withValues(alpha: 0.24);
}
