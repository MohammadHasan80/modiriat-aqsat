/// تم تیره شیشه‌ای (Dark Glassmorphism) به سبک iOS با زبان فارسی.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppColors {
  AppColors._();

  // پس‌زمینه
  static const Color bgTop = Color(0xFF080C17);
  static const Color bgBottom = Color(0xFF111827);

  // شیشه
  static const Color glassFill = Color(0x14FFFFFF);   // سفید ۸٪
  static const Color glassFillSoft = Color(0x0AFFFFFF); // سفید ۴٪
  static const Color glassBorder = Color(0x1FFFFFFF);  // سفید ۱۲٪

  // رنگ‌های تاکیدی
  static const Color cyan = Color(0xFF06B6D4);
  static const Color cyanSoft = Color(0xFF67E8F9);
  static const Color orange = Color(0xFFF97316);
  static const Color orangeSoft = Color(0xFFFDBA74);
  static const Color red = Color(0xFFEF4444);
  static const Color green = Color(0xFF22C55E);

  // متن
  static const Color textPrimary = Color(0xFFF9FAFB);
  static const Color textSecondary = Color(0x99FFFFFF);  // سفید ۶۰٪
  static const Color textTertiary = Color(0x61FFFFFF);   // سفید ۳۸٪
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.dark(
      primary: AppColors.cyan,
      onPrimary: Colors.white,
      secondary: AppColors.orange,
      onSecondary: Colors.white,
      surface: AppColors.bgBottom,
      onSurface: AppColors.textPrimary,
      error: AppColors.red,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bgTop,
      fontFamily: 'Vazirmatn',
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          color: AppColors.textSecondary,
          height: 1.9,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.textTertiary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassFillSoft,
        hintStyle: const TextStyle(color: AppColors.textTertiary),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: const Color(0xFF0E1526),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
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
          height: 1.9,
          color: AppColors.textSecondary,
        ),
      ),
      dividerTheme:
          const DividerThemeData(color: AppColors.glassBorder, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF0E1526),
        contentTextStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          color: AppColors.textPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

/// پوسته MaterialApp با جهت راست‌به‌چپ و بومی‌سازی فارسی
class AqsatAppBuilder extends StatelessWidget {
  final Widget home;
  final GlobalKey<NavigatorState>? navigatorKey;

  const AqsatAppBuilder({
    super.key,
    required this.home,
    this.navigatorKey,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مدیریت اقساط',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.dark(),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: home,
    );
  }
}
