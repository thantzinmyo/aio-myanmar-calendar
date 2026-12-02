import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted user preferences. No account, no backend — everything local.
class AppSettings extends ChangeNotifier {
  static const _kThemeId = 'theme_id';
  static const _kLayoutId = 'layout_id';
  static const _kDarkMode = 'dark_mode';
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
  bool darkMode = true;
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
    darkMode = p.getBool(_kDarkMode) ?? true;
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
  }

  Future<void> setLayout(String id) async {
    layoutId = id;
    await _save(_kLayoutId, id);
  }

  Future<void> setDarkMode(bool v) async {
    darkMode = v;
    await _save(_kDarkMode, v);
  }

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
