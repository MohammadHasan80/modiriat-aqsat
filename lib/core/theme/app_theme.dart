import 'package:flutter/material.dart';

import '../../data/local/db.dart';

/// ---------------------------------------------------------------------------
/// Dual-theme system (v1.7.0)
///
/// • DarkPalette  — Luxury Champagne Gold & Copper on matte obsidian (DEFAULT,
///   matching the زرین‌قسط obsidian/gold glass design language).
/// • LightPalette — Warm light theme: cream background, bright orange primary,
///   charcoal text (matching the sent reference artwork).
///
/// The active palette is exposed through the legacy [AppColors] static
/// accessors so every existing call-site keeps compiling unchanged; the
/// palette itself is swapped at runtime by [ThemeController] and persisted in
/// the local SQLite settings table (fully offline, no new dependency).
/// ---------------------------------------------------------------------------

/// Immutable color contract shared by both themes.
abstract class AppPalette {
  Brightness get brightness;

  // Background gradient
  Color get bgTop;
  Color get bgBottom;

  // Primary accent (champagne gold in dark / bright orange in light)
  Color get gold;
  Color get goldDim;
  Color get goldBright;
  List<Color> get goldGradient;

  // Secondary accent (burnished copper)
  Color get copper;
  Color get copperDim;
  Color get copperPill;

  // Glass surfaces
  Color get glassFill;
  Color get goldGlassBorder;
  Color get glassFillStrong;
  Color get glassBorder; // legacy alias
  Color get solidPanel;

  // Text
  Color get headingIvory;
  Color get labelGray;
  Color get iconIvory;
  Color get textPrimary; // legacy alias of headingIvory
  Color get textSecondary; // legacy alias of labelGray
  Color get textFaint;

  // Status
  Color get green;
  Color get red;

  // «اقساط دیگران» accent (installments managed for another person)
  Color get othersAccent;
}

/// DEFAULT theme — Luxury Champagne Gold & Copper on matte obsidian dark.
/// Deep obsidian black → warm charcoal gradient, champagne-gold borders,
/// gold primary accent and copper secondary accent.
class DarkPalette implements AppPalette {
  const DarkPalette();

  @override
  Brightness get brightness => Brightness.dark;

  // Background gradient — matte obsidian → warm dark charcoal
  @override
  Color get bgTop => const Color(0xFF0A0A0C);
  @override
  Color get bgBottom => const Color(0xFF12110E);

  // Primary accent — champagne gold
  @override
  Color get gold => const Color(0xFFEAB308);
  @override
  Color get goldDim => const Color(0xFFCA8A04);
  @override
  Color get goldBright => const Color(0xFFFACC15);

  /// Specular gold gradient: light champagne → deep antique gold.
  @override
  List<Color> get goldGradient => const [Color(0xFFFDE047), Color(0xFFCA8A04)];

  // Secondary accent — burnished copper
  @override
  Color get copper => const Color(0xFFEA580C);
  @override
  Color get copperDim => const Color(0xFFC2410C);

  /// Copper pill fill: rgba(234,88,12,0.16).
  @override
  Color get copperPill => const Color(0x29EA580C);

  // Glass surfaces: rgba(255,255,255,0.04) fill + 1px champagne-gold
  // border rgba(234,179,8,0.22) on every panel.
  @override
  Color get glassFill => const Color(0x0AFFFFFF);
  @override
  Color get goldGlassBorder => const Color(0x38EAB308);
  @override
  Color get glassFillStrong => const Color(0x14FFFFFF);

  @override
  Color get glassBorder => goldGlassBorder;

  // Solid surfaces (menus/dialogs — no blur needed): warm dark panel
  @override
  Color get solidPanel => const Color(0xFF1A1611);

  // Text — ivory headings, warm gray labels
  @override
  Color get headingIvory => const Color(0xFFF8FAFC);
  @override
  Color get labelGray => const Color(0xFFA1A1AA);
  @override
  Color get iconIvory => const Color(0xFFE5E5E0);

  @override
  Color get textPrimary => headingIvory;
  @override
  Color get textSecondary => labelGray;
  @override
  Color get textFaint => const Color(0xFF71717A);

  // Status
  @override
  Color get green => const Color(0xFF22C55E);
  @override
  Color get red => const Color(0xFFEF4444);

  @override
  Color get othersAccent => const Color(0xFFC9A0DC);
}

/// Light theme — warm cream background, bright orange primary, charcoal text.
/// Visual language of the sent reference artwork: soft light background,
/// vivid orange accent, charcoal surfaces, golden coins.
class LightPalette implements AppPalette {
  const LightPalette();

  @override
  Brightness get brightness => Brightness.light;

  // Background gradient — warm near-white → soft cream
  @override
  Color get bgTop => const Color(0xFFFFFBF3);
  @override
  Color get bgBottom => const Color(0xFFFFF1DC);

  // Primary accent — vivid orange
  @override
  Color get gold => const Color(0xFFF97316);
  @override
  Color get goldDim => const Color(0xFFEA580C);
  @override
  Color get goldBright => const Color(0xFFFB923C);

  /// Orange gradient: bright → deep.
  @override
  List<Color> get goldGradient => const [Color(0xFFFB923C), Color(0xFFEA580C)];

  // Secondary accent — warm amber-brown (reads well on cream)
  @override
  Color get copper => const Color(0xFFB45309);
  @override
  Color get copperDim => const Color(0xFF92400E);

  @override
  Color get copperPill => const Color(0x1AB45309);

  // Glass surfaces: white cards with a soft warm border on cream background.
  @override
  Color get glassFill => const Color(0xE6FFFFFF);
  @override
  Color get goldGlassBorder => const Color(0x2EF97316);
  @override
  Color get glassFillStrong => const Color(0xFFFFFFFF);

  @override
  Color get glassBorder => goldGlassBorder;

  // Solid surfaces — pure white dialogs/menus.
  @override
  Color get solidPanel => const Color(0xFFFFFFFF);

  // Text — warm charcoal headings, stone gray labels
  @override
  Color get headingIvory => const Color(0xFF292524);
  @override
  Color get labelGray => const Color(0xFF78716C);
  @override
  Color get iconIvory => const Color(0xFF44403C);

  @override
  Color get textPrimary => headingIvory;
  @override
  Color get textSecondary => labelGray;
  @override
  Color get textFaint => const Color(0xFFA8A29E);

  // Status (darker shades for light backgrounds)
  @override
  Color get green => const Color(0xFF16A34A);
  @override
  Color get red => const Color(0xFFDC2626);

  @override
  Color get othersAccent => const Color(0xFF7C3AED);
}

/// Holds the active [AppPalette]. Modes are persisted in the SQLite settings
/// table (key `theme_mode`) — same offline storage as the security lock.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const String _kSettingKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.dark; // DEFAULT: dark
  bool _loaded = false;

  ThemeMode get mode => _mode;
  bool get loaded => _loaded;

  AppPalette get palette =>
      _mode == ThemeMode.light ? const LightPalette() : const DarkPalette();

  /// Reads the persisted choice. Missing / unknown value → dark (default).
  Future<void> load() async {
    try {
      final raw = await AppDatabase.instance.getSetting(_kSettingKey);
      _mode = raw == 'light' ? ThemeMode.light : ThemeMode.dark;
    } catch (_) {
      _mode = ThemeMode.dark;
    }
    _loaded = true;
    notifyListeners();
  }

  /// Switches the theme and persists it immediately (offline SQLite).
  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await AppDatabase.instance.setSetting(
        _kSettingKey,
        mode == ThemeMode.light ? 'light' : 'dark',
      );
    } catch (_) {
      // Persistence failed — the in-memory choice still applies this session.
    }
  }
}

/// Legacy static facade — every existing call-site keeps using
/// `AppColors.xxx`; the getters forward to the ACTIVE palette so the whole
/// app re-colors when the user switches themes in settings.
class AppColors {
  AppColors._();

  static AppPalette get _p => ThemeController.instance.palette;

  static Brightness get brightness => _p.brightness;
  static bool get isLight => _p.brightness == Brightness.light;

  // Background gradient
  static Color get bgTop => _p.bgTop;
  static Color get bgBottom => _p.bgBottom;

  // Primary accent
  static Color get gold => _p.gold;
  static Color get goldDim => _p.goldDim;
  static Color get goldBright => _p.goldBright;
  static List<Color> get goldGradient => _p.goldGradient;

  // Secondary accent
  static Color get copper => _p.copper;
  static Color get copperDim => _p.copperDim;
  static Color get copperPill => _p.copperPill;

  // Glass surfaces
  static Color get glassFill => _p.glassFill;
  static Color get goldGlassBorder => _p.goldGlassBorder;
  static Color get glassFillStrong => _p.glassFillStrong;
  static Color get glassBorder => _p.glassBorder;
  static Color get solidPanel => _p.solidPanel;

  // Text
  static Color get headingIvory => _p.headingIvory;
  static Color get labelGray => _p.labelGray;
  static Color get iconIvory => _p.iconIvory;
  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get textFaint => _p.textFaint;

  // Status
  static Color get green => _p.green;
  static Color get red => _p.red;

  // Others' installments accent
  static Color get othersAccent => _p.othersAccent;
}

const double kGlassRadius = 24; // large luxury rounded corners

ThemeData buildAppTheme(AppPalette palette) {
  final isLight = palette.brightness == Brightness.light;
  final baseText = ThemeData(brightness: palette.brightness, useMaterial3: true)
      .textTheme
      .apply(
        fontFamily: 'Vazirmatn',
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      );

  final textTheme = baseText.copyWith(
    displaySmall: baseText.displaySmall?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: palette.textPrimary,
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
      color: palette.textSecondary,
    ),
    bodySmall: baseText.bodySmall?.copyWith(
      fontSize: 12,
      color: palette.textSecondary,
    ),
    labelLarge: baseText.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );

  final colorScheme = isLight
      ? ColorScheme.light(
          primary: palette.gold,
          onPrimary: Colors.white,
          secondary: palette.copper,
          onSecondary: Colors.white,
          surface: palette.bgBottom,
          onSurface: palette.textPrimary,
          error: palette.red,
        )
      : ColorScheme.dark(
          primary: palette.gold,
          onPrimary: const Color(0xFF241A02), // deep espresso on gold fills
          secondary: palette.copper,
          onSecondary: const Color(0xFF2A1503),
          surface: palette.bgBottom,
          onSurface: palette.textPrimary,
          error: palette.red,
        );

  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    fontFamily: 'Vazirmatn',
    colorScheme: colorScheme,
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: textTheme,
    iconTheme: IconThemeData(color: palette.iconIvory),
    splashColor: isLight ? palette.gold.withOpacity(0.10) : Colors.white10,
    highlightColor: isLight
        ? palette.gold.withOpacity(0.06)
        : Colors.white.withOpacity(0.05),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.glassFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(
        color: palette.textFaint,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      labelStyle: TextStyle(
        color: palette.textSecondary,
        fontSize: 13,
      ),
      suffixStyle: TextStyle(
        color: palette.gold,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.goldGlassBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.goldGlassBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.gold, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.red, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isLight
          ? palette.solidPanel
          : palette.solidPanel.withOpacity(0.97),
      contentTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        color: palette.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.goldGlassBorder),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.solidPanel,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.goldGlassBorder),
      ),
      textStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        color: palette.textPrimary,
        fontSize: 14,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: isLight
          ? palette.solidPanel
          : palette.solidPanel.withOpacity(0.98),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: palette.goldGlassBorder),
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: palette.textPrimary,
      ),
      contentTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        height: 1.8,
        color: palette.textSecondary,
      ),
    ),
    dividerColor: palette.goldGlassBorder,
  );
}
