import 'package:flutter/material.dart';

/// Palette: «Zarrin» light UI — bright white surfaces, deep-orange primary
/// accent, coin-amber due-date accent and blue-gray ink, matching the
/// reference file (light calendar illustration: white body, orange highlight
/// square, charcoal header, golden coins).
class AppColors {
  AppColors._();

  // Background gradient — airy off-white (the illustration's white canvas)
  static const Color bgTop = Color(0xFFF6F7F9);
  static const Color bgBottom = Color(0xFFFDFDFE);

  // Primary accent — Deep Orange (#FF5722, the reference orange).
  // NOTE: the legacy `gold*` names are intentionally kept to minimize churn;
  // every value below is the new light-theme palette.
  static const Color gold = Color(0xFFFF5722);
  static const Color goldBright = Color(0xFFFF7043);
  static const Color goldDim = Color(0xFFE64A19);
  static const Color goldSoft = Color(0xFFFFD180);

  /// Soft orange gradient for primary buttons, progress bars and rings.
  static const List<Color> goldGradient = [Color(0xFFFF8A50), Color(0xFFE64A19)];

  // Secondary accent — coin amber (due dates, badges, calendar highlights)
  static const Color copper = Color(0xFFF59E0B);
  static const Color copperDeep = Color(0xFFD97706);

  /// Amber pill fill for due-date badges + thin amber border.
  static const Color copperPill = Color(0x1FF59E0B);
  static const Color copperPillBorder = Color(0x52F59E0B);

  // Card surfaces: solid white fill + 1px light-gray hairline border.
  // GPU-friendly — no backdrop blur.
  static const Color glassFill = Color(0xFFFFFFFF);
  static const Color glassFillStrong = Color(0xFFFFFFFF);
  static const Color glassBorder = Color(0xFFE8EBF0);

  /// Top-edge highlight for cards (kept for compatibility).
  static const Color specular = Color(0x14FFFFFF);

  /// Charcoal ink accents (the illustration's dark header / check badge).
  static const Color charcoal = Color(0xFF37474F);

  // Solid surfaces (menus/dialogs — plain white cards)
  static const Color solidPanel = Color(0xFFFFFFFF);

  // Text — deep blue-gray charcoal headings, ZarrinQest blue-gray labels
  static const Color textPrimary = Color(0xFF263238);
  static const Color textSecondary = Color(0xFF607D8B);
  static const Color textFaint = Color(0xFF90A4AE);

  // Status
  static const Color green = Color(0xFF43A047);
  static const Color greenDeep = Color(0xFF2E7D32);
  static const Color red = Color(0xFFE53935);
}

/// Blur is reserved strictly for modal bottom sheets; scrollable surfaces use
/// lightweight cards above.
const double kGlassBlur = 20;
const double kGlassRadius = 22; // 20–24px rounded corners

ThemeData buildAppTheme() {
  final baseText = ThemeData(brightness: Brightness.light, useMaterial3: true)
      .textTheme
      .apply(
        fontFamily: 'Vazirmatn',
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      );

  final textTheme = baseText.copyWith(
    displaySmall: baseText.displaySmall?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: AppColors.textPrimary,
    ),
    headlineSmall: baseText.headlineSmall?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: baseText.titleLarge?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: baseText.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 15),
    bodyMedium: baseText.bodyMedium?.copyWith(
      fontSize: 14,
      color: AppColors.textSecondary,
      decoration: TextDecoration.none,
    ),
    bodySmall: baseText.bodySmall?.copyWith(
      fontSize: 12,
      color: AppColors.textSecondary,
      decoration: TextDecoration.none,
    ),
    labelLarge: baseText.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Vazirmatn',
    colorScheme: const ColorScheme.light(
      primary: AppColors.gold,
      onPrimary: Colors.white,
      secondary: AppColors.copper,
      onSecondary: Colors.white,
      surface: AppColors.bgBottom,
      onSurface: AppColors.textPrimary,
      error: AppColors.red,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: textTheme,
    iconTheme: const IconThemeData(color: AppColors.textSecondary),
    splashColor: AppColors.gold.withOpacity(0.08),
    highlightColor: AppColors.gold.withOpacity(0.05),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glassFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(
        color: AppColors.textFaint,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        decoration: TextDecoration.none,
      ),
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        decoration: TextDecoration.none,
      ),
      suffixStyle: const TextStyle(
        color: AppColors.gold,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.none,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.red, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.charcoal.withOpacity(0.97),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.none,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.charcoal),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.solidPanel,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      textStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        color: AppColors.textPrimary,
        fontSize: 14,
        decoration: TextDecoration.none,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.solidPanel.withOpacity(0.99),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        decoration: TextDecoration.none,
      ),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        height: 1.8,
        color: AppColors.textSecondary,
        decoration: TextDecoration.none,
      ),
    ),
    dividerColor: AppColors.glassBorder,
  );
}
