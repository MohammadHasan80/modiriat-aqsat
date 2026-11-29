import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/navigation.dart';
import '../core/utils/format.dart';
import '../data/models/models.dart';
import 'payment_service.dart';

final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
bool _coreInitialized = false;
NotificationAppLaunchDetails? _launchDetails;

/// Handles notification taps AND the in-notification «پرداخت شد» action.
/// Runs in a background isolate when the app is fully closed.
@pragma('vm:entry-point')
Future<void> notificationResponseHandler(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureCoreInitialized();
  final payload = response.payload;
  if (payload == null || payload.isEmpty) return;
  Map<String, dynamic> data;
  try {
    data = jsonDecode(payload) as Map<String, dynamic>;
  } catch (_) {
    return;
  }
  final installmentId = data['installmentId'] as int?;
  final loanId = data['loanId'] as int?;
  if (installmentId == null) return;

  if (response.actionId == 'mark_paid') {
    // One-tap pay directly from the Android notification.
    await PaymentService.setPaid(installmentId, true);
    return;
  }
  if (loanId != null) {
    AppNavigator.openLoan(loanId);
  }
}

/// Initializes timezone database + the notification plugin (idempotent,
/// safe to call from both the main isolate and background isolates).
Future<void> ensureCoreInitialized() async {
  if (_coreInitialized) return;
  _coreInitialized = true;
  tzdata.initializeTimeZones();
  try {
    final name = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(name));
  } catch (_) {
    // Iran Standard Time (UTC+3:30) is the sensible offline fallback.
    tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
  }
  const androidInit = AndroidInitializationSettings('@drawable/ic_notification');
  await _plugin.initialize(
    const InitializationSettings(android: androidInit),
    onDidReceiveNotificationResponse: notificationResponseHandler,
    onDidReceiveBackgroundNotificationResponse: notificationResponseHandler,
  );
}

/// Native Android reminder service.
/// - Schedules EXACT alarms (SCHEDULE_EXACT_ALARM / USE_EXACT_ALARM).
/// - Survives device reboot: the flutter_local_notifications plugin bundles a
///   boot receiver (RECEIVE_BOOT_COMPLETED) that re-arms all alarms, and the
///   app additionally re-syncs every launch.
/// - Works when the app is completely closed (AlarmManager + BroadcastReceiver).
class NotificationService {
  NotificationService._();

  static const String channelId = 'aghsat_reminders';

  /// Call once at app startup (foreground). Requests POST_NOTIFICATIONS.
  static Future<void> init() async {
    await ensureCoreInitialized();
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      _launchDetails = details;
    } catch (_) {}
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      await android?.requestNotificationsPermission();
    } catch (_) {}
  }

  /// Loan id to open if the app was cold-started by a notification tap.
  static int? consumeLaunchLoanId() {
    final details = _launchDetails;
    _launchDetails = null;
    if (details == null || details.didNotificationLaunchApp == false) {
      return null;
    }
    final payload = details.notificationResponse?.payload;
    if (payload == null) return null;
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      return data['loanId'] as int?;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> areNotificationsEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestNotificationPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      await android?.requestNotificationsPermission();
    } catch (_) {}
  }

  /// Android 12+: exact alarms need the user's «Alarms & reminders» grant.
  static Future<bool> canScheduleExact() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      return await android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Opens the system «Alarms & reminders» page when permission is missing.
  static Future<void> requestExactAlarmPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      await android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  /// Deterministic notification id: each installment owns up to 4 alarms
  /// (lead 0/1/2/3 days), so rescheduling and cancelling are idempotent.
  static int _idFor(int installmentId, int leadDays) =>
      installmentId * 4 + leadDays;

  static AndroidNotificationDetails _details() {
    return AndroidNotificationDetails(
      channelId,
      'یادآوری اقساط',
      channelDescription: 'یادآوری سررسید اقساط وام‌ها',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.reminder,
      color: const Color(0xFFFF5722),
      ledColor: const Color(0xFFFFB300),
      ledOnMs: 400,
      ledOffMs: 600,
      enableLights: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList(const [0, 350, 250, 350]),
      autoCancel: true,
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'mark_paid',
          'پرداخت شد',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );
  }

  static String _body(int lead, String title, int amount, {String? owner}) {
    final money = '${formatToman(amount)} تومان';
    // «اقساط دیگران» — mention the person this installment belongs to.
    final whose =
        (owner != null && owner.trim().isNotEmpty) ? ' به نام $owner' : '';
    switch (lead) {
      case 0:
        return 'یادآوری قسط: امروز موعد پرداخت قسط «$title»$whose به مبلغ $money است.';
      case 1:
        return 'یادآوری قسط: فردا موعد پرداخت قسط «$title»$whose به مبلغ $money است.';
      default:
        return 'یادآوری قسط: ${toFaNum(lead)} روز دیگر موعد پرداخت قسط «$title»$whose به مبلغ $money است.';
    }
  }

  /// Schedules all configured reminders (one per lead-time) for an installment.
  static Future<void> scheduleForInstallment(
    Loan loan,
    Installment installment, {
    required bool exactAllowed,
  }) async {
    if (installment.paid || installment.id == null || loan.id == null) return;
    final now = tz.TZDateTime.now(tz.local);
    final due = Jalali(installment.jy, installment.jm, installment.jd);
    for (final lead in loan.reminderLeads) {
      final fireJ = Jalali.fromJulianDayNumber(due.julianDayNumber - lead);
      final g = fireJ.toDateTime();
      final fire = tz.TZDateTime(
        tz.local,
        g.year,
        g.month,
        g.day,
        loan.reminderHour,
        loan.reminderMinute,
      );
      if (fire.isBefore(now)) continue;
      await _plugin.zonedSchedule(
        _idFor(installment.id!, lead),
        'یادآوری اقساط',
        _body(lead, loan.title, loan.amount, owner: loan.ownerName),
        fire,
        NotificationDetails(android: _details()),
        payload: jsonEncode({
          'loanId': loan.id,
          'installmentId': installment.id,
        }),
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> cancelInstallmentNotifications(int installmentId) async {
    for (final lead in const [0, 1, 2, 3]) {
      try {
        await _plugin.cancel(_idFor(installmentId, lead));
      } catch (_) {}
    }
  }

  static Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  /// Re-arms every unpaid installment reminder (called on every app launch
  /// and after every data change — a safety net on top of the boot receiver).
  /// Installments due within the next 365 days are scheduled; Android caps
  /// alarms per app (500), so this also keeps us comfortably below it.
  static Future<void> rescheduleAll(
    List<Loan> loans,
    Map<int, List<Installment>> installmentsByLoan,
  ) async {
    final exact = await canScheduleExact();
    final todayJdn = Jalali.now().julianDayNumber;
    var count = 0;
    for (final loan in loans) {
      final id = loan.id;
      if (id == null) continue;
      final all = installmentsByLoan[id] ?? const <Installment>[];
      for (final inst in all) {
        if (inst.paid) continue;
        if (inst.jdn - todayJdn > 365) continue;
        if (count >= 200) return;
        await scheduleForInstallment(loan, inst, exactAllowed: exact);
        count++;
      }
    }
  }

  static Future<int> pendingCount() async {
    try {
      final list = await _plugin.pendingNotificationRequests();
      return list.length;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> showTestNotification() async {
    await _plugin.show(
      1999999,
      'یادآوری اقساط',
      'این یک اعلان آزمایشی است؛ یادآوری‌ها به‌درستی کار می‌کنند.',
      NotificationDetails(android: _details()),
    );
  }
}
