import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/holidays.dart';
import 'calendar_service.dart';
import 'settings_service.dart';

/// Local notifications only — holiday and event reminders, no server.
///
/// `flutter_local_notifications` has no web implementation, so every
/// plugin-backed method below is a no-op on web (safe defaults:
/// false / empty) and no notification code ever runs there. The pure
/// trigger helpers ([reminderTrigger], [dayBeforeTrigger],
/// [sameDayTrigger]) keep working on web — they are plain DateTime
/// math with no plugin involvement.
///
/// Reminder trigger times are pure functions (see [reminderTrigger],
/// [dayBeforeTrigger]) so they are unit-testable without the plugin.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// High-importance alarm channel (sound + vibration) for reminders.
  static const String alarmChannelId = 'aio_calendar_alarm';
  static const String _alarmChannelName = 'AIO Calendar Alarms';

  static Future<void> init() async {
    // No notification plugin on web.
    if (kIsWeb) return;
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _ready = true;
  }

  /// Ask the OS for permission to post notifications (Android 13+
  /// POST_NOTIFICATIONS, iOS alert/badge/sound). Returns true when
  /// granted, false when denied or when the request fails. Call [init]
  /// first. The exact-alarm permission is NOT requested here — it is
  /// only asked, with an explanation, when a reminder is set.
  static Future<bool> requestPermission() async {
    // No notification permission to ask for on web.
    if (kIsWeb) return false;
    try {
      await init();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await init();
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'aio_calendar',
          'AIO Calendar',
          importance: Importance.defaultImportance,
        ),
      ),
    );
  }

  static Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb) return;
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'aio_calendar',
          'AIO Calendar',
          importance: Importance.defaultImportance,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ------------------------------------------------------------------
  // Reminder triggers — pure, testable.
  // ------------------------------------------------------------------

  /// When a reminder for an event starting at [eventStart] should fire,
  /// [minutesBefore] minutes earlier. Pass 1440 for "1 day before",
  /// 60 for "1 hour before".
  static DateTime reminderTrigger({
    required DateTime eventStart,
    required int minutesBefore,
  }) {
    return eventStart.subtract(Duration(minutes: minutesBefore));
  }

  /// Day-before reminder for a holiday/Sabbath/full moon on [date]:
  /// the previous day at [hour]:[minute].
  static DateTime dayBeforeTrigger({
    required DateTime date,
    required int hour,
    required int minute,
  }) {
    final d = DateTime(date.year, date.month, date.day);
    return DateTime(d.year, d.month, d.day - 1, hour, minute);
  }

  /// Same-day reminder at [hour]:[minute] on [date].
  static DateTime sameDayTrigger({
    required DateTime date,
    required int hour,
    required int minute,
  }) {
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  // ------------------------------------------------------------------
  // Scheduling — exact where the OS allows it.
  // ------------------------------------------------------------------

  static AndroidNotificationDetails get _alarmDetails =>
      const AndroidNotificationDetails(
        alarmChannelId,
        _alarmChannelName,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

  /// Schedule a one-off reminder at [when] (local time). Past times are
  /// ignored. Uses exact alarm mode; on Android 12+ the user must grant
  /// the exact-alarm permission (Settings explains this) — without it
  /// the OS may deliver inexactly.
  static Future<bool> scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (kIsWeb) return false;
    if (when.isBefore(DateTime.now())) return false;
    await init();
    final tzWhen = tz.TZDateTime.from(when, tz.local);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzWhen,
      NotificationDetails(android: _alarmDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return true;
  }

  static Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();
  }

  /// Pending notification requests (for the reminders list / debugging).
  static Future<List<PendingNotificationRequest>> pending() async {
    if (kIsWeb) return <PendingNotificationRequest>[];
    await init();
    return _plugin.pendingNotificationRequests();
  }
}

/// Schedules the reminders the user enabled in Settings: next holiday
/// (day before), next Sabbath (day before) and next full moon (same day).
/// IDs are stable per kind so re-scheduling replaces the old one.
class ReminderScheduler {
  static const int holidayReminderId = 9001;
  static const int sabbathReminderId = 9002;
  static const int moonReminderId = 9003;

  static Future<void> scheduleAll({
    required bool holidayEnabled,
    required int holidayHour,
    required int holidayMinute,
    required bool sabbathEnabled,
    required int sabbathHour,
    required int sabbathMinute,
    required bool moonEnabled,
    required DateTime Function() nextHolidayDate,
    required DateTime Function() nextSabbathDate,
    required DateTime Function() nextFullMoonDate,
    required String Function(DateTime) holidayName,
  }) async {
    // No notifications on web — nothing to schedule or cancel.
    if (kIsWeb) return;
    if (holidayEnabled) {
      final date = nextHolidayDate();
      await NotificationService.scheduleAt(
        id: holidayReminderId,
        title: 'မနက်ဖြန် ပိတ်ရက်',
        body: holidayName(date),
        when: NotificationService.dayBeforeTrigger(
          date: date,
          hour: holidayHour,
          minute: holidayMinute,
        ),
      );
    } else {
      await NotificationService.cancel(holidayReminderId);
    }
    if (sabbathEnabled) {
      final date = nextSabbathDate();
      await NotificationService.scheduleAt(
        id: sabbathReminderId,
        title: 'မနက်ဖြန် ဥပုသ်',
        body: 'မနက်ဖြန် ဥပုသ်နေ့ ဖြစ်ပါသည်',
        when: NotificationService.dayBeforeTrigger(
          date: date,
          hour: sabbathHour,
          minute: sabbathMinute,
        ),
      );
    } else {
      await NotificationService.cancel(sabbathReminderId);
    }
    if (moonEnabled) {
      final date = nextFullMoonDate();
      await NotificationService.scheduleAt(
        id: moonReminderId,
        title: 'လပြည့်နေ့',
        body: 'ဒီနေ့ လပြည့်နေ့ ဖြစ်ပါသည်',
        when: NotificationService.sameDayTrigger(
          date: date,
          hour: 7,
          minute: 0,
        ),
      );
    } else {
      await NotificationService.cancel(moonReminderId);
    }
  }

  /// Re-schedules holiday / Sabbath / full-moon reminders from the
  /// current [AppSettings] (used by the Reminders screen after any
  /// toggle/time change, and by Privacy after a backup restore, which
  /// may have replaced the reminder settings). Moved here from
  /// Settings so both screens share the one implementation.
  static Future<void> rescheduleFromSettings(AppSettings settings) async {
    final now = DateTime.now();
    DateTime nextHoliday() {
      for (var i = 1; i < 400; i++) {
        final d = DateTime(now.year, now.month, now.day + i);
        if (holidaysOnWestern(d).isNotEmpty) return d;
      }
      return DateTime(now.year + 1, 1, 1);
    }

    await scheduleAll(
      holidayEnabled: settings.holidayReminderEnabled,
      holidayHour: settings.holidayReminderHour,
      holidayMinute: settings.holidayReminderMinute,
      sabbathEnabled: settings.sabbathReminderEnabled,
      sabbathHour: settings.sabbathReminderHour,
      sabbathMinute: settings.sabbathReminderMinute,
      moonEnabled: settings.moonReminderEnabled,
      nextHolidayDate: nextHoliday,
      nextSabbathDate: () =>
          CalendarService.nextSabbath(now) ?? now.add(const Duration(days: 7)),
      nextFullMoonDate: () =>
          CalendarService.nextFullMoon(now) ??
          now.add(const Duration(days: 15)),
      holidayName: (d) {
        final found = holidaysOnWestern(d);
        return found.isEmpty ? 'ပိတ်ရက်' : found.first.nameMy;
      },
    );
  }
}
