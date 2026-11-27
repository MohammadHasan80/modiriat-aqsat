/// نقطه ورود اپ: مقداردهی اولیه ذخیره‌سازی و یادآوری‌ها، سپس اجرای MaterialApp.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'screens/loan_detail_screen.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'state/loan_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // نوار وضعیت تیره‌پسند
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // لایه‌های محلی (کاملاً آفلاین)
  await StorageService.instance.init();
  await NotificationService.instance.init();
  await LoanStore.instance.load();

  // باز کردن صفحه جزئیات با ضربه روی یادآوری
  AppNavigator.setOpenHandler((loanId) {
    final context = AppNavigator.navigatorKey.currentContext;
    final loan = LoanStore.instance.byId(loanId);
    if (context == null || loan == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LoanDetailScreen(loanId: loanId)),
    );
  });

  runApp(
    AqsatAppBuilder(
      navigatorKey: AppNavigator.navigatorKey,
      home: const HomeScreen(),
    ),
  );
}
