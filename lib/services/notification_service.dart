/// سرویس یادآوری محلی (بدون سرور):
/// - زمان‌بندی دقیق (Exact Alarm) با منطقه زمانی تهران
/// - بازسازی خودکار یادآوری‌ها پس از ری‌استارت گوشی (RECEIVE_BOOT_COMPLETED)
/// - لغو خودکار اعلان قسطی که پرداخت شده است
library;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/loan.dart';
import '../utils/format.dart';

/// ناوبری سراسری برای باز کردن صفحه جزئیات با ضربه روی اعلان.
/// handler در main ثبت می‌شود تا وابستگی مستقیم به صفحه‌ها نداشته باشد.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static void Function(String loanId)? _openHandler;

  static void setOpenHandler(void Function(String loanId)? handler) {
    _openHandler = handler;
  }

  static void openLoan(String loanId) {
    _openHandler?.call(loanId);
  }
}

/// هندلر پس‌زمینه (الزامی top-level برای اندروید)
@pragma('vm:entry-point')
void notificationBackgroundTap(NotificationResponse response) {
  // در این اپ پردازش پس‌زمینه‌ای لازم نیست؛
  // یادآوری‌ها در هر بار اجرای اپ از نو زمان‌بندی می‌شوند.
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'installment_reminders';
  static const String channelName = 'یادآوری اقساط';
  static const String channelDescription =
      'یادآوری موعد پرداخت اقساط وام';

  static const int maxScheduledPerLoan = 30;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tehran'));

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_launcher'),
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _handleTap,
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundTap,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    try {
      await android?.requestNotificationsPermission();
    } catch (_) {}

    try {
      final canExact = await android?.canScheduleExactNotifications() ?? true;
      if (!canExact) {
        await android?.requestExactAlarmsPermission();
      }
    } catch (_) {}

    _ready = true;
  }

  static void _handleTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      AppNavigator.openLoan(payload);
    }
  }

  /// زمان‌بندی همه اقساط پرداخت‌نشده یک وام
  Future<void> scheduleForLoan(Loan loan) async {
    await cancelForLoan(loan);
    if (loan.isCompleted || !loan.hasReminder) return;

    var scheduled = 0;
    for (var i = loan.paidInstallments;
        i < loan.totalInstallments && scheduled < maxScheduledPerLoan;
        i++) {
      final when = loan.reminderTimeFor(i);
      if (when == null) continue;
      if (when.isBefore(DateTime.now())) continue;
      await _scheduleExact(
        loan.notifIdFor(i),
        'یادآوری قسط',
        _bodyFor(loan, i),
        when,
        loan.id,
      );
      scheduled++;
    }
  }

  /// لغو همه اعلان‌های یک وام
  Future<void> cancelForLoan(Loan loan) async {
    for (var i = 0; i < loan.totalInstallments; i++) {
      try {
        await _plugin.cancel(loan.notifIdFor(i));
      } catch (_) {}
    }
  }

  /// بازسازی کامل همه یادآوری‌ها (پس از اجرای اپ / بازیابی پشتیبان)
  Future<void> rescheduleAll(List<Loan> loans) async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    for (final loan in loans) {
      if (loan.isCompleted) continue;
      await scheduleForLoan(loan);
    }
  }

  Future<void> _scheduleExact(
    int id,
    String title,
    String body,
    DateTime when,
    String payload,
  ) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(body),
        color: const Color(0xFF06B6D4),
        enableVibration: true,
        playSound: true,
      ),
    );

    final scheduledDate = tz.TZDateTime.from(when, tz.local);

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    } catch (_) {
      // اگر یادآوری دقیق در دسترس نبود، با دقت معمولی زمان‌بندی می‌شود
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload,
        );
      } catch (_) {}
    }
  }

  /// متن اعلان یادآوری
  String _bodyFor(Loan loan, int index) {
    final due = loan.dueJalaliFor(index);
    final amount = toman(loan.amount);
    final daysBefore = loan.reminderDaysBefore;
    if (daysBefore == 0) {
      return 'امروز موعد پرداخت قسط «${loan.title}» به مبلغ $amount است.';
    }
    if (daysBefore == 1) {
      return 'فردا (${jalaliNumeric(due)}) موعد پرداخت قسط «${loan.title}» به مبلغ $amount است.';
    }
    return 'تا $daysBefore روز دیگر (${jalaliNumeric(due)}) باید قسط «${loan.title}» به مبلغ $amount پرداخت شود.';
  }
}
