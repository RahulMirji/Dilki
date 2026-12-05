import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:flutter/painting.dart';

/// Colors sampled from the host dashboard reference approved on 28 Nov 2026.
/// The host dashboard and both owner Profile tabs share this palette.
abstract final class HostDashboardColors {
  static const cream = Color(0xFFFFF5E2);
  static const ink = Color(0xFF080F2D);
  static const slate = Color(0xFF506582);
  static const blue = Color(0xFF2442FF);
  static const blueLight = Color(0xFF7B92FF);
  static const heroBlue = Color(0xFF4565EB);
  static const heroDeep = Color(0xFF2849D6);
  static const lavender = Color(0xFFE9E9FF);
  static const voiceLight = Color(0xFF5798FF);
  static const voiceBlue = Color(0xFF1250FF);
  static const videoLight = Color(0xFFC496FF);
  static const videoPurple = Color(0xFF7838F5);
  static const iconTile = Color(0xFFEEEFF7);
  static const divider = Color(0xFFEBE7E0);
  static const onlineLight = Color(0xFFE2F9D9);
  static const onlineGreen = Color(0xFFBAECB4);
  static const onlineInk = Color(0xFF215D38);
  static const mutedDot = Color(0xFF95B9B4);
  static const missed = Color(0xFFEA4E55);
  static const coral = Color(0xFFFFB6BA);
  static const blueCloud = Color(0xFF8EA7FF);
  static const white = AppColors.white;
}

abstract final class HostDashboardText {
  static const greeting = FStyle(size: 19, weight: FontWeight.w700, lineHeight: 26, color: HostDashboardColors.ink);
  static const welcome = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 20, color: HostDashboardColors.slate);
  static const eyebrow = FStyle(size: 11.5, weight: FontWeight.w600, lineHeight: 18, color: HostDashboardColors.white);
  static const availability = FStyle(
    size: 25.2,
    weight: FontWeight.w700,
    lineHeight: 32.4,
    letterSpacing: -0.63,
    color: HostDashboardColors.white,
  );
  static const availabilityBody = FStyle(
    size: 11.7,
    weight: FontWeight.w400,
    lineHeight: 18,
    color: HostDashboardColors.white,
  );
  static const action = FStyle(size: 16.2, weight: FontWeight.w700, lineHeight: 23.4, color: HostDashboardColors.blue);
  static const preferences = FStyle(
    size: 18,
    weight: FontWeight.w700,
    lineHeight: 26,
    letterSpacing: -0.3,
    color: HostDashboardColors.ink,
  );
  static const preferenceTitle = FStyle(
    size: 16,
    weight: FontWeight.w700,
    lineHeight: 22,
    letterSpacing: -0.2,
    color: HostDashboardColors.ink,
  );
  static const preferenceBody = FStyle(
    size: 11.5,
    weight: FontWeight.w500,
    lineHeight: 17,
    color: HostDashboardColors.slate,
  );
  static const today = FStyle(
    size: 20,
    weight: FontWeight.w700,
    lineHeight: 28,
    letterSpacing: -0.4,
    color: HostDashboardColors.ink,
  );
  static const date = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18, color: HostDashboardColors.ink);
  static const value = FStyle(
    size: 24,
    weight: FontWeight.w700,
    lineHeight: 32,
    letterSpacing: -0.6,
    color: HostDashboardColors.ink,
  );
  static const metric = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18, color: HostDashboardColors.slate);
}
