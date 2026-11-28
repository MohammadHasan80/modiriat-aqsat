import 'package:flutter/material.dart';

/// Palette: Luxury Emerald Green & Copper Dark UI (Design #3, green edition).
/// Deep matte obsidian black with a soft emerald ambient glow, charcoal-green
/// glass cards framed by 1px emerald metallic borders, emerald-green
/// primary accent and warm-copper due-date accent.
class AppColors {
  AppColors._();

  // Background gradient — deep matte obsidian black
  static const Color bgTop = Color(0xFF0A0A0C);
  static const Color bgBottom = Color(0xFF0F130F); // green-tinted obsidian

  // Primary accent — Emerald Green (#4ADE80, the app's toggle green).
  // NOTE: the legacy `gold*` names are intentionally kept to minimize churn;
  // every value below is green now.
  static const Color gold = Color(0xFF4ADE80);
  static const Color goldBright = Color(0xFF86EFAC);
  static const Color goldDim = Color(0xFF15803D);
  static const Color goldSoft = Color(0xFFBBF7D0);

  /// Soft emerald gradient for primary buttons, progress bars and rings.
  static const List<Color> goldGradient = [goldSoft, goldDim];

  // Secondary accent — Warm Copper (due dates, badges)
  static const Color copper = Color(0xFFF97316);
  static const Color copperDeep = Color(0xFFEA580C);

  /// Dark copper-tinted pill fill for due-date badges (rgba(234,88,12,0.16)).
  static const Color copperPill = Color(0x29EA580C);
  static const Color copperPillBorder = Color(0x59EA580C);

  // Glass surfaces: rgba(255,255,255,0.04) fill + 1px emerald border
  // rgba(74,222,128,0.22). GPU-friendly — no backdrop blur.
  static const Color glassFill = Color(0x0AFFFFFF);
  static const Color glassFillStrong = Color(0x14FFFFFF);
  static const Color glassBorder = Color(0x384ADE80);

  /// Top-edge specular highlight for cards (subtle luminous lip).
  static const Color specular = Color(0x1FFFFFFF);

  /// Soft ivory for thin-stroke icons (alternative to the green accent).
  static const Color ivory = Color(0xFFE5E5E0);

  // Solid surfaces (menus/dialogs — green-tinted charcoal, no blur needed)
  static const Color solidPanel = Color(0xFF121A13);

  // Text — crisp ivory white headings, warm muted gray labels
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA1A1AA);
  static const Color textFaint = Color(0xFF71717A);

  // Status
  static const Color green = Color(0xFF4ADE80);
  static const Color red = Color(0xFFEF4444);
}

/// Blur is reserved strictly for modal bottom sheets; scrollable surfaces use
/// the lightweight gradient glass above.
const double kGlassBlur = 20;
const double kGlassRadius = 22; // 20–24px rounded corners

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
    brightness: Brightness.dark,
    fontFamily: 'Vazirmatn',
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: Color(0xFF06180D),
      secondary: AppColors.copper,
      onSecondary: Color(0xFF2A1203),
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
      backgroundColor: AppColors.solidPanel.withOpacity(0.97),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.none,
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
        decoration: TextDecoration.none,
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
