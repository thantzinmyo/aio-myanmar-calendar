import 'package:home_widget/home_widget.dart';

import '../data/holidays.dart';
import 'calendar_service.dart';

/// Android home widget data (home_widget 0.9.4).
/// Four native widget styles (android/app/src/main/res/layout/):
/// Today, Moon, Week, Countdown — all read from these keys.
/// The native side renders them; this service pushes the data.
/// iOS WidgetKit is NOT in scope — not claimed here.
class WidgetService {
  static const String _groupId = 'group.aiohub.calendar';

  /// Keys the native widgets read (tests assert these names).
  static const Map<String, String> widgetKeys = {
    'today_myanmar': 'today_myanmar',
    'today_western': 'today_western',
    'moon_phase': 'moon_phase',
    'full_moon_in_days': 'full_moon_in_days',
    'next_holiday': 'next_holiday',
    'next_holiday_in_days': 'next_holiday_in_days',
    'week_days': 'week_days',
  };

  static const List<String> androidWidgetNames = [
    'AioTodayWidget',
    'AioMoonWidget',
    'AioWeekWidget',
    'AioCountdownWidget',
  ];

  static Future<void> updateTodayWidget() async {
    try {
      final today = DateTime.now();
      final day = CalendarService.dayFor(today);
      await HomeWidget.saveWidgetData<String>(
        'today_myanmar',
        day.formattedMyanmar.isNotEmpty
            ? day.formattedMyanmar
            : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်',
      );
      await HomeWidget.saveWidgetData<String>(
        'today_western',
        '${today.day}/${today.month}/${today.year}',
      );
      await HomeWidget.saveWidgetData<String>('moon_phase', moonPhaseName(day.moonPhase));
      final fullMoon = CalendarService.nextFullMoon(today);
      await HomeWidget.saveWidgetData<int>(
        'full_moon_in_days',
        fullMoon == null ? -1 : fullMoon.difference(today).inDays,
      );
      // Next public holiday (within a year).
      var nextName = '';
      var nextIn = -1;
      for (var i = 1; i < 366; i++) {
        final check = DateTime(today.year, today.month, today.day + i);
        final found = holidaysOnWestern(check)
            .where((h) => h.type == HolidayType.public)
            .toList();
        if (found.isNotEmpty) {
          nextName = found.first.nameMy;
          nextIn = i;
          break;
        }
      }
      await HomeWidget.saveWidgetData<String>('next_holiday', nextName);
      await HomeWidget.saveWidgetData<int>('next_holiday_in_days', nextIn);
      // Week strip: 7 day numbers from Monday, as "12|13|14|...".
      final monday = today.subtract(Duration(days: (today.weekday - 1) % 7));
      await HomeWidget.saveWidgetData<String>(
        'week_days',
        List.generate(7, (i) => '${monday.add(Duration(days: i)).day}').join('|'),
      );
      for (final name in androidWidgetNames) {
        await HomeWidget.updateWidget(androidName: name);
      }
    } catch (_) {
      // Widget update is best-effort; the app works without it.
    }
  }

  static String get groupId => _groupId;
}
