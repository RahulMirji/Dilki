import 'package:flutter/material.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_fonts.dart';

/// Material theme. Screens draw with the Frndu components; this only sets the defaults that
/// Material widgets (text fields, sheets, selection) would otherwise color on their own.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.blue,
    onPrimary: AppColors.white,
    secondary: AppColors.coral,
    onSecondary: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.navy,
    error: AppColors.error,
    onError: AppColors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    fontFamily: AppFonts.jakarta,
    fontFamilyFallback: const [AppFonts.devanagari],
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.blue,
      selectionColor: AppColors.blueTint,
      selectionHandleColor: AppColors.blue,
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.transparent, elevation: 0),
  );
}
