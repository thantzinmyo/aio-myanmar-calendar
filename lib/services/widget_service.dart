import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
  /// (unknown ids fall back to AIO Gold). Never throws: a theme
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
      final themeId = prefs.getString('theme_id') ?? 'aio_gold';
      final CalendarTheme theme;
      if (paletteOf(themeId) == customPaletteId) {
        final accent = prefs.getInt('custom_accent');
        if (accent != null) {
          theme = customThemeFrom(
            accent: Color(accent),
            dark: themeId == 'custom_dark',
          );
        } else {
          theme = themeById(themeId);
        }
      } else {
        theme = themeById(themeId);
      }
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

  /// Pure data builder: every date key the native widgets read, computed
  /// from ONE [DateTime] so a save can never mix two days (the Dec 2/Dec 3
  /// mix on the phone came from keys saved across a failure boundary).
  /// No I/O — safe to unit-test, and [updateTodayWidget] saves exactly
  /// this map, then reads the date keys back to prove the save landed.
  static Map<String, Object> buildWidgetData(DateTime now) {
    final day = CalendarService.dayFor(now);
    final fullMoon = CalendarService.nextFullMoon(now);
    // Next public holiday (within a year).
    var nextName = '';
    var nextIn = -1;
    var nextDate = '';
    for (var i = 1; i < 366; i++) {
      final check = DateTime(now.year, now.month, now.day + i);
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
    // Week strip: 7 day numbers from Monday, as "12|13|14|...".
    final monday = now.subtract(Duration(days: (now.weekday - 1) % 7));
    return {
      'today_myanmar': day.formattedMyanmar.isNotEmpty
          ? day.formattedMyanmar
          : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်',
      'today_western': '${now.day}/${now.month}/${now.year}',
      'moon_phase': moonPhaseName(day.moonPhase),
      // Native contract: weekday name + Monday-first index, moon phase.
      'today_weekday': myanmarWeekdayNames[now.weekday - 1],
      'week_today_index': (now.weekday - 1) % 7,
      'moon_phase_index': moonPhaseIndex(day.moonPhase),
      'full_moon_in_days': fullMoon == null
          ? -1
          : fullMoon.difference(now).inDays,
      'next_holiday': nextName,
      'next_holiday_in_days': nextIn,
      'next_holiday_date': nextDate,
      'week_days': List.generate(
        7,
        (i) => '${monday.add(Duration(days: i)).day}',
      ).join('|'),
    };
  }

  /// Saves every entry of [data]. Returns true only when every save
  /// reported success (the plugin returns the SharedPreferences commit
  /// result). A single failure marks the whole save bad so the caller
  /// retries instead of leaving half of yesterday on the widget.
  static Future<bool> _saveWidgetData(Map<String, Object> data) async {
    var ok = true;
    for (final entry in data.entries) {
      try {
        final saved = entry.value is int
            ? await HomeWidget.saveWidgetData<int>(
                entry.key,
                entry.value as int,
              )
            : await HomeWidget.saveWidgetData<String>(
                entry.key,
                entry.value as String,
              );
        if (saved != true) ok = false;
      } catch (_) {
        ok = false;
      }
    }
    return ok;
  }

  /// Reads the three date keys back and checks they match [data].
  /// These three are the mixed-date signal: if the Myanmar date is
  /// today's but the western date / weekday is yesterday's, the save
  /// was interrupted and the caller must retry before rendering.
  static Future<bool> _verifyWidgetData(Map<String, Object> data) async {
    try {
      for (final key in ['today_myanmar', 'today_western', 'today_weekday']) {
        final saved = await HomeWidget.getWidgetData<String>(key);
        if (saved != data[key]) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pushes today's data to the home widgets, atomically: build all keys
  /// from one instant, save them all, read the date keys back, retry the
  /// whole save once on any mismatch or failure, and only then render the
  /// widgets — exactly once. [now] is injectable for tests; production
  /// always passes the current time.
  static Future<void> updateTodayWidget({DateTime? now}) async {
    // No home widgets on web — do nothing (the HomeWidget calls
    // below would also be no-ops via the web stub, but skip the
    // calendar work too).
    if (kIsWeb) return;
    final data = buildWidgetData(now ?? DateTime.now());
    try {
      final savedOk = await _saveWidgetData(data);
      if (!savedOk || !await _verifyWidgetData(data)) {
        // One retry of the whole save, then re-verify (best-effort:
        // even a still-bad save renders below — the widgets must
        // never be left showing the previous day's data untouched).
        await _saveWidgetData(data);
        await _verifyWidgetData(data);
      }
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

  /// Counts installed instances of the provider [qualifiedName]
  /// ('com.aiohub.psm.calendar.AioTodayWidget'). The plugin reports
  /// the provider's short class name ('.AioTodayWidget'), so all three
  /// spellings are accepted. Returns -1 when the count cannot be
  /// determined (channel error) — callers treat that as "unknown",
  /// never as zero.
  static Future<int> installedWidgetCount(String qualifiedName) async {
    try {
      final installed = await HomeWidget.getInstalledWidgets();
      final simple = qualifiedName.split('.').last;
      var count = 0;
      for (final info in installed) {
        final cls = info.androidClassName ?? '';
        if (cls == qualifiedName ||
            cls == '.$simple' ||
            cls == simple ||
            cls.endsWith('.$simple')) {
          count++;
        }
      }
      return count;
    } catch (_) {
      return -1;
    }
  }

  /// Polls until an instance of [qualifiedName] appears beyond
  /// [beforeCount] (the count taken before requesting the pin).
  /// Returns true as soon as the count grows, false if it never does
  /// within [timeout]. When [beforeCount] is -1 (unknown), any
  /// installed instance counts as landed. The pin request itself never
  /// reports refusal (the plugin passes a null callback), so this is
  /// the only way to know the widget actually landed.
  static Future<bool> waitForWidgetInstalled(
    String qualifiedName,
    int beforeCount, {
    Duration timeout = const Duration(seconds: 8),
    Duration pollInterval = const Duration(milliseconds: 500),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      final count = await installedWidgetCount(qualifiedName);
      if (count >= 0) {
        if (beforeCount >= 0 && count > beforeCount) return true;
        if (beforeCount < 0 && count > 0) return true;
      }
      if (DateTime.now().isAfter(deadline)) return false;
      await Future<void>.delayed(pollInterval);
    }
  }

  static String get groupId => _groupId;
}
