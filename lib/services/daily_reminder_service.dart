import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class DailyReminderService {
  DailyReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static const int _reminderId = 1001;
  static const int _weeklyId = 1002;

  static Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );
    await _plugin.initialize(initSettings);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  static Future<bool> hasPermission() async {
    try {
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> requestPermission() async {
    try {
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> scheduleDailyEvening({
    required int hour,
    required int minute,
    required int unpaidCount,
  }) async {
    await init();
    await _plugin.cancel(_reminderId);
    if (unpaidCount <= 0) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_unpaid_reminder',
        'Daily Unpaid Reminder',
        channelDescription: 'Evening reminder for pending unpaid invoices',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      _reminderId,
      'Biller Pro • Unpaid Bills',
      'You have $unpaidCount unpaid invoice${unpaidCount == 1 ? '' : 's'} pending.',
      scheduled,
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> scheduleSundaySummary({
    required int totalCount,
    required int paidCount,
    required int unpaidCount,
    int weekday = DateTime.sunday,
    int hour = 10,
    int minute = 0,
  }) async {
    await init();
    await _plugin.cancel(_weeklyId);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'weekly_summary',
        'Weekly Summary',
        channelDescription: 'Sunday weekly invoice summary',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      _weeklyId,
      'Biller Pro • Weekly Summary',
      'Total: $totalCount • Paid: $paidCount • Unpaid: $unpaidCount',
      scheduled,
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  static Future<void> cancelDaily() async {
    await init();
    await _plugin.cancel(_reminderId);
  }

  static Future<void> cancelWeekly() async {
    await init();
    await _plugin.cancel(_weeklyId);
  }

  static Future<void> cancel() async {
    await init();
    await _plugin.cancel(_reminderId);
    await _plugin.cancel(_weeklyId);
  }
}
