import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_service.dart';

/// Persisted user preferences. No account, no backend — everything local.
class AppSettings extends ChangeNotifier {
  static const _kThemeId = 'theme_id';
  static const _kLayoutId = 'layout_id';
  static const _kDarkMode = 'dark_mode';
  static const _kThemeMode = 'theme_mode'; // 'light' | 'dark' | 'system'
  static const _kUsageStats = 'usage_stats'; // false = off (default)
  static const _kCrashReports = 'crash_reports'; // false = off (default)
  static const _kEasyReading = 'easy_reading'; // larger minimum text
  static const _kPreferShanYear = 'prefer_shan_year'; // show Shan year first
  static const _kAppLanguage = 'app_language'; // 'my' | 'en'
  static const _kCalendarLanguage = 'calendar_language'; // 'my' | 'en' | 'zawgyi'
  static const _kWeekStart = 'week_start'; // 0 = Sunday, 1 = Monday
  static const _kCustomPrimary = 'custom_primary';
  static const _kNotifications = 'notifications_enabled';
  static const _kOnboarded = 'onboarded';
  static const _kUpdateCheckUrl = 'update_check_url';
  static const _kFontFamily = 'font_family'; // 'Padauk' | 'Pyidaungsu' | 'NotoSansMyanmar' | 'Zawgyi' | 'System'
  static const _kFontScale = 'font_scale'; // double, 0.85–1.30, default 1.0
  // Reminders: day-before holiday, Sabbath and full-moon reminders.
  static const _kHolidayReminder = 'rem_holiday';
  static const _kHolidayReminderHour = 'rem_holiday_hour';
  static const _kHolidayReminderMinute = 'rem_holiday_min';
  static const _kSabbathReminder = 'rem_sabbath';
  static const _kSabbathReminderHour = 'rem_sabbath_hour';
  static const _kSabbathReminderMinute = 'rem_sabbath_min';
  static const _kMoonReminder = 'rem_moon';

  /// Font-size scale bounds and presets (Small / Normal / Large / XL).
  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.30;
  static const List<double> fontScalePresets = [0.9, 1.0, 1.15, 1.30];

  // Soft Glass is the default theme (Alexander, 2026-12-02).
  String themeId = 'soft_glass';
  String layoutId = 'almanac';
  // Theme mode: 'light' | 'dark' | 'system' (follow the device).
  // Fresh installs default to 'system'; older installs migrate from the
  // stored dark_mode bool (true -> 'dark', false -> 'light').
  String themeMode = 'system';
  // Privacy toggles (onboarding step 3). Both OFF by default; local-only,
  // nothing is sent anywhere.
  bool usageStats = false;
  bool crashReports = false;
  // Easy reading: never render text below the Large size.
  bool easyReading = false;
  // Prefer Shan year: show the Shan calendar year first where a year
  // is displayed (Calendar Configuration + Day Detail).
  bool preferShanYear = false;
  String appLanguage = 'my';
  String calendarLanguage = 'my';
  int weekStart = 1; // Monday
  int? customPrimary;
  bool notificationsEnabled = true;
  bool onboarded = false;
  String updateCheckUrl = '';
  String fontFamily = 'Padauk';
  double fontScale = 1.0;
  bool holidayReminderEnabled = false;
  int holidayReminderHour = 7;
  int holidayReminderMinute = 0;
  bool sabbathReminderEnabled = false;
  int sabbathReminderHour = 7;
  int sabbathReminderMinute = 0;
  bool moonReminderEnabled = false;

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    themeId = p.getString(_kThemeId) ?? 'soft_glass';
    layoutId = p.getString(_kLayoutId) ?? 'almanac';
    // Migrate the old dark_mode bool once; afterwards theme_mode rules.
    final storedMode = p.getString(_kThemeMode);
    if (storedMode == 'light' || storedMode == 'dark' || storedMode == 'system') {
      themeMode = storedMode!;
    } else {
      final oldDark = p.getBool(_kDarkMode);
      themeMode = oldDark == null ? 'system' : (oldDark ? 'dark' : 'light');
    }
    usageStats = p.getBool(_kUsageStats) ?? false;
    crashReports = p.getBool(_kCrashReports) ?? false;
    easyReading = p.getBool(_kEasyReading) ?? false;
    preferShanYear = p.getBool(_kPreferShanYear) ?? false;
    appLanguage = p.getString(_kAppLanguage) ?? 'my';
    calendarLanguage = p.getString(_kCalendarLanguage) ?? 'my';
    weekStart = p.getInt(_kWeekStart) ?? 1;
    customPrimary = p.getInt(_kCustomPrimary);
    notificationsEnabled = p.getBool(_kNotifications) ?? true;
    onboarded = p.getBool(_kOnboarded) ?? false;
    updateCheckUrl = p.getString(_kUpdateCheckUrl) ?? '';
    fontFamily = p.getString(_kFontFamily) ?? 'Padauk';
    fontScale = (p.getDouble(_kFontScale) ?? 1.0).clamp(minFontScale, maxFontScale);
    holidayReminderEnabled = p.getBool(_kHolidayReminder) ?? false;
    holidayReminderHour = p.getInt(_kHolidayReminderHour) ?? 7;
    holidayReminderMinute = p.getInt(_kHolidayReminderMinute) ?? 0;
    sabbathReminderEnabled = p.getBool(_kSabbathReminder) ?? false;
    sabbathReminderHour = p.getInt(_kSabbathReminderHour) ?? 7;
    sabbathReminderMinute = p.getInt(_kSabbathReminderMinute) ?? 0;
    moonReminderEnabled = p.getBool(_kMoonReminder) ?? false;
    notifyListeners();
  }

  Future<void> _save(String key, Object value) async {
    final p = _prefs ?? await SharedPreferences.getInstance();
    _prefs = p;
    if (value is String) await p.setString(key, value);
    if (value is bool) await p.setBool(key, value);
    if (value is int) await p.setInt(key, value);
    if (value is double) await p.setDouble(key, value);
    notifyListeners();
  }

  Future<void> setTheme(String id) async {
    themeId = id;
    await _save(_kThemeId, id);
    // Push the new theme's colours to the Android home widgets.
    // Fire-and-forget: the sync never throws, and setTheme's behaviour
    // (persist + notify) must not wait on it.
    unawaited(WidgetService.syncThemeColours());
  }

  Future<void> setLayout(String id) async {
    layoutId = id;
    await _save(_kLayoutId, id);
  }

  /// Backwards-compatible view of [themeMode]: true only for 'dark'.
  /// Kept so older callers (tests, settings rows) keep compiling; new
  /// code should use [themeMode] / [setThemeMode] instead.
  bool get darkMode => themeMode == 'dark';

  Future<void> setDarkMode(bool v) async {
    await setThemeMode(v ? 'dark' : 'light');
  }

  Future<void> setThemeMode(String v) async {
    themeMode = (v == 'light' || v == 'dark') ? v : 'system';
    await _save(_kThemeMode, themeMode);
    // Theme mode changes the resolved palette, so the widget colours
    // may change too — same fire-and-forget sync as setTheme.
    unawaited(WidgetService.syncThemeColours());
  }

  Future<void> setUsageStats(bool v) async {
    usageStats = v;
    await _save(_kUsageStats, v);
  }

  Future<void> setCrashReports(bool v) async {
    crashReports = v;
    await _save(_kCrashReports, v);
  }

  Future<void> setEasyReading(bool v) async {
    easyReading = v;
    await _save(_kEasyReading, v);
  }

  Future<void> setPreferShanYear(bool v) async {
    preferShanYear = v;
    await _save(_kPreferShanYear, v);
  }

  /// Reset every preference to its fresh-install default (used by
  /// Settings → Reset All Settings). The onboarding flag is kept so a
  /// reset does not force the first-run tour again.
  Future<void> resetAll() async {
    themeId = 'soft_glass';
    layoutId = 'almanac';
    themeMode = 'system';
    usageStats = false;
    crashReports = false;
    easyReading = false;
    preferShanYear = false;
    appLanguage = 'my';
    calendarLanguage = 'my';
    weekStart = 1;
    customPrimary = null;
    notificationsEnabled = true;
    fontFamily = 'Padauk';
    fontScale = 1.0;
    holidayReminderEnabled = false;
    holidayReminderHour = 7;
    holidayReminderMinute = 0;
    sabbathReminderEnabled = false;
    sabbathReminderHour = 7;
    sabbathReminderMinute = 0;
    moonReminderEnabled = false;
    updateCheckUrl = '';
    final p = _prefs ?? await SharedPreferences.getInstance();
    _prefs = p;
    for (final key in <String>[
      _kThemeId,
      _kLayoutId,
      _kThemeMode,
      _kUsageStats,
      _kCrashReports,
      _kEasyReading,
      _kPreferShanYear,
      _kAppLanguage,
      _kCalendarLanguage,
      _kWeekStart,
      _kCustomPrimary,
      _kNotifications,
      _kFontFamily,
      _kFontScale,
      _kHolidayReminder,
      _kHolidayReminderHour,
      _kHolidayReminderMinute,
      _kSabbathReminder,
      _kSabbathReminderHour,
      _kSabbathReminderMinute,
      _kMoonReminder,
      _kUpdateCheckUrl,
    ]) {
      await p.remove(key);
    }
    // The legacy dark_mode bool is also cleared so it cannot resurrect
    // an old mode on the next load.
    await p.remove(_kDarkMode);
    notifyListeners();
  }

  /// Font-size scale actually applied: Easy reading never goes below
  /// the Large preset (1.15).
  double get effectiveFontScale =>
      easyReading && fontScale < 1.15 ? 1.15 : fontScale;

  Future<void> setAppLanguage(String v) async {
    appLanguage = v;
    await _save(_kAppLanguage, v);
  }

  Future<void> setCalendarLanguage(String v) async {
    calendarLanguage = v;
    await _save(_kCalendarLanguage, v);
  }

  Future<void> setWeekStart(int v) async {
    weekStart = v;
    await _save(_kWeekStart, v);
  }

  Future<void> setCustomPrimary(int? v) async {
    customPrimary = v;
    if (v == null) {
      await _prefs?.remove(_kCustomPrimary);
    } else {
      await _save(_kCustomPrimary, v);
    }
    notifyListeners();
  }

  Future<void> setNotifications(bool v) async {
    notificationsEnabled = v;
    await _save(_kNotifications, v);
  }

  Future<void> setOnboarded() async {
    onboarded = true;
    await _save(_kOnboarded, true);
  }

  Future<void> setUpdateCheckUrl(String v) async {
    updateCheckUrl = v;
    await _save(_kUpdateCheckUrl, v);
  }

  Future<void> setFontFamily(String v) async {
    fontFamily = v;
    await _save(_kFontFamily, v);
  }

  /// Font-size scale, clamped to [minFontScale, maxFontScale] and persisted.
  Future<void> setFontScale(double v) async {
    fontScale = v.clamp(minFontScale, maxFontScale);
    await _save(_kFontScale, fontScale);
  }

  Future<void> setHolidayReminder(bool v) async {
    holidayReminderEnabled = v;
    await _save(_kHolidayReminder, v);
  }

  Future<void> setHolidayReminderTime(int hour, int minute) async {
    holidayReminderHour = hour.clamp(0, 23);
    holidayReminderMinute = minute.clamp(0, 59);
    await _save(_kHolidayReminderHour, holidayReminderHour);
    await _save(_kHolidayReminderMinute, holidayReminderMinute);
  }

  Future<void> setSabbathReminder(bool v) async {
    sabbathReminderEnabled = v;
    await _save(_kSabbathReminder, v);
  }

  Future<void> setSabbathReminderTime(int hour, int minute) async {
    sabbathReminderHour = hour.clamp(0, 23);
    sabbathReminderMinute = minute.clamp(0, 59);
    await _save(_kSabbathReminderHour, sabbathReminderHour);
    await _save(_kSabbathReminderMinute, sabbathReminderMinute);
  }

  Future<void> setMoonReminder(bool v) async {
    moonReminderEnabled = v;
    await _save(_kMoonReminder, v);
  }

  /// Effective font family for the UI. Zawgyi display mode forces Zawgyi;
  /// 'System' means no custom family (platform default).
  String? get effectiveFontFamily {
    if (calendarLanguage == 'zawgyi') return 'Zawgyi';
    if (fontFamily == 'System') return null;
    return fontFamily;
  }

  /// Fallback chain after the chosen family.
  List<String> get fontFamilyFallback {
    if (effectiveFontFamily == 'Padauk') {
      return const ['Pyidaungsu', 'NotoSansMyanmar'];
    }
    if (effectiveFontFamily == 'Pyidaungsu') {
      return const ['Padauk', 'NotoSansMyanmar'];
    }
    return const ['Padauk', 'Pyidaungsu', 'NotoSansMyanmar'];
  }

  bool get isMyanmar => appLanguage == 'my';
}
