import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/holidays.dart';
import '../themes/app_themes.dart';
import 'calendar_service.dart';
import 'widget_backend.dart';

/// Android home widget data (home_widget 0.9.4).
/// Four native widget styles (android/app/src/main/res/layout/):
/// Today, Moon, Week, Countdown — all read from these keys.
/// The native side renders them; this service pushes the data.
/// iOS WidgetKit is NOT in scope — not claimed here.
/// Web has no home widgets: [updateTodayWidget] is a no-op there
/// (and `widget_backend.dart` compiles a stub instead of the plugin,
/// whose `dart:io` import would break the web build).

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
    // Native contract (Kotlin providers): weekday name + index, the
    // next public holiday's western date, and the moon phase as an int.
    'today_weekday': 'today_weekday',
    'week_today_index': 'week_today_index',
    'next_holiday_date': 'next_holiday_date',
    'moon_phase_index': 'moon_phase_index',
  };

  /// Colour keys the native widgets read. Kept out of [widgetKeys]:
  /// they are pushed by [syncThemeColours], not by the date loop in
  /// [updateTodayWidget], so the widget-data test's exact key list
  /// must not expect them from the date saves alone.
  static const Map<String, String> widgetColourKeys = {
    'widget_accent': 'widget_accent',
    'widget_text': 'widget_text',
    'widget_muted': 'widget_muted',
    'widget_highlight_bg': 'widget_highlight_bg',
  };

  /// Myanmar weekday names, Monday-first (index 0 = Monday).
  static const List<String> myanmarWeekdayNames = [
    'တနင်္လာ',
    'အင်္ဂါ',
    'ဗုဒ္ဓဟူး',
    'ကြာသပတေး',
    'သောကြာ',
    'စနေ',
    'တနင်္ဂနွေ',
  ];

  /// Moon-phase label ('new' | 'waxing' | 'full' | 'waning') to the
  /// native widget's int contract: 0 = new, 1 = waxing, 2 = full,
  /// 3 = waning. Unknown labels fall back to waxing (1).
  static int moonPhaseIndex(String phase) {
    switch (phase) {
      case 'new':
        return 0;
      case 'waxing':
        return 1;
      case 'full':
        return 2;
      case 'waning':
        return 3;
      default:
        return 1;
    }
  }

  /// Theme colours as ARGB ints for the native widgets, derived purely
  /// from a [CalendarTheme] (no I/O — safe to unit-test).
  /// - widget_accent: accent text colour (readable on the surface).
  /// - widget_text: on-surface text colour.
  /// - widget_muted: on-surface at 65% alpha (secondary text).
  /// - widget_highlight_bg: today marker colour.
  static Map<String, int> themeColourMap(CalendarTheme theme) {
    return {
      'widget_accent': theme.accentText.toARGB32(),
      'widget_text': theme.onSurface.toARGB32(),
      'widget_muted': theme.onSurface.withValues(alpha: 0.65).toARGB32(),
      'widget_highlight_bg': theme.todayColor.toARGB32(),
    };
  }

  /// Push the current theme's colours to the native widgets.
  ///
  /// Reads the stored `theme_id` (the same key AppSettings persists in
  /// settings_service.dart) and looks the theme up with [themeById]
  /// (unknown ids fall back to Soft Glass). Never throws: a theme
  /// change must never crash the app, and tests call this with mock
  /// prefs / no platform channel. On web this is a no-op.
  ///
  /// When [refreshWidgets] is false the colour ints are saved but the
  /// widgets are not refreshed — [updateTodayWidget] uses that so the
  /// widgets are updated exactly once by its own loop below.
  static Future<void> syncThemeColours({bool refreshWidgets = true}) async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final theme = themeById(prefs.getString('theme_id') ?? 'soft_glass');
      final colours = themeColourMap(theme);
      for (final entry in colours.entries) {
        await HomeWidget.saveWidgetData<int>(entry.key, entry.value);
      }
      if (refreshWidgets) {
        for (final name in androidWidgetNames) {
          await HomeWidget.updateWidget(androidName: name);
        }
      }
    } catch (_) {
      // Theme colours are best-effort; the app works without them.
    }
  }

  static const List<String> androidWidgetNames = [
    'AioTodayWidget',
    'AioMoonWidget',
    'AioWeekWidget',
    'AioCountdownWidget',
  ];

  static Future<void> updateTodayWidget() async {
    // No home widgets on web — do nothing (the HomeWidget calls
    // below would also be no-ops via the web stub, but skip the
    // calendar work too).
    if (kIsWeb) return;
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
      await HomeWidget.saveWidgetData<String>(
        'moon_phase',
        moonPhaseName(day.moonPhase),
      );
      // Native contract: weekday name + Monday-first index, moon phase.
      await HomeWidget.saveWidgetData<String>(
        'today_weekday',
        myanmarWeekdayNames[today.weekday - 1],
      );
      await HomeWidget.saveWidgetData<int>(
        'week_today_index',
        (today.weekday - 1) % 7,
      );
      await HomeWidget.saveWidgetData<int>(
        'moon_phase_index',
        moonPhaseIndex(day.moonPhase),
      );
      final fullMoon = CalendarService.nextFullMoon(today);
      await HomeWidget.saveWidgetData<int>(
        'full_moon_in_days',
        fullMoon == null ? -1 : fullMoon.difference(today).inDays,
      );
      // Next public holiday (within a year).
      var nextName = '';
      var nextIn = -1;
      var nextDate = '';
      for (var i = 1; i < 366; i++) {
        final check = DateTime(today.year, today.month, today.day + i);
        final found = holidaysOnWestern(
          check,
        ).where((h) => h.type == HolidayType.public).toList();
        if (found.isNotEmpty) {
          nextName = found.first.nameMy;
          nextIn = i;
          nextDate = '${check.day}/${check.month}/${check.year}';
          break;
        }
      }
      await HomeWidget.saveWidgetData<String>('next_holiday', nextName);
      await HomeWidget.saveWidgetData<int>('next_holiday_in_days', nextIn);
      await HomeWidget.saveWidgetData<String>('next_holiday_date', nextDate);
      // Week strip: 7 day numbers from Monday, as "12|13|14|...".
      final monday = today.subtract(Duration(days: (today.weekday - 1) % 7));
      await HomeWidget.saveWidgetData<String>(
        'week_days',
        List.generate(
          7,
          (i) => '${monday.add(Duration(days: i)).day}',
        ).join('|'),
      );
      // Theme colours refresh daily too. refreshWidgets is false here:
      // the loop below updates the widgets exactly once, after all
      // data + colours are saved (syncThemeColours with the default
      // refreshWidgets: true would update them a second time).
      await syncThemeColours(refreshWidgets: false);
      for (final name in androidWidgetNames) {
        await HomeWidget.updateWidget(androidName: name);
      }
    } catch (_) {
      // Widget update is best-effort; the app works without it.
    }
  }

  static String get groupId => _groupId;
}
