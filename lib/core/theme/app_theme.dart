import 'package:flutter/material.dart';

/// Palette: iOS-inspired dark mode + glassmorphism.
/// Deep midnight navy → charcoal gradient with cyan/orange neon accents.
class AppColors {
  AppColors._();

  // Background gradient
  static const Color bgTop = Color(0xFF080C17);
  static const Color bgBottom = Color(0xFF111827);

  // Accents
  static const Color cyan = Color(0xFF06B6D4);
  static const Color cyanDim = Color(0xFF0891B2);
  static const Color orange = Color(0xFFF97316);
  static const Color orangeDim = Color(0xFFEA580C);

  // Glass surfaces: rgba(255,255,255,0.06) fill + 1px rgba(255,255,255,0.12) border
  static const Color glassFill = Color(0x0FFFFFFF);
  static const Color glassBorder = Color(0x1FFFFFFF);
  static const Color glassFillStrong = Color(0x1AFFFFFF);

  // Solid surfaces (menus/dialogs — no blur needed)
  static const Color solidPanel = Color(0xFF172033);

  // Text
  static const Color textPrimary = Color(0xFFF3F6FB);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textFaint = Color(0xFF6B7280);

  // Status
  static const Color green = Color(0xFF22C55E);
  static const Color red = Color(0xFFEF4444);
}

const double kGlassBlur = 20; // blur radius 20, iOS style
const double kGlassRadius = 24; // large iOS-style rounded corners

ThemeData buildAppTheme() {
  final baseText = ThemeData(brightness: Brightness.dark, useMaterial3: true)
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
    ),
    bodySmall: baseText.bodySmall?.copyWith(
      fontSize: 12,
      color: AppColors.textSecondary,
    ),
    labelLarge: baseText.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Vazirmatn',
    colorScheme: const ColorScheme.dark(
      primary: AppColors.cyan,
      onPrimary: Color(0xFF04202A),
      secondary: AppColors.orange,
      onSecondary: Color(0xFF2A1503),
      surface: AppColors.bgBottom,
      onSurface: AppColors.textPrimary,
      error: AppColors.red,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: textTheme,
    iconTheme: const IconThemeData(color: AppColors.textSecondary),
    splashColor: Colors.white10,
    highlightColor: Colors.white.withOpacity(0.05),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glassFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(
        color: AppColors.textFaint,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
      ),
      suffixStyle: const TextStyle(
        color: AppColors.cyan,
        fontSize: 13,
        fontWeight: FontWeight.w600,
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
        borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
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
      backgroundColor: AppColors.solidPanel.withOpacity(0.97),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.glassBorder),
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
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.solidPanel.withOpacity(0.98),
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
      ),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        height: 1.8,
        color: AppColors.textSecondary,
      ),
    ),
    dividerColor: AppColors.glassBorder,
  );
}
