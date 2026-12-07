import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/myanmar_locations.dart';
import '../themes/app_themes.dart';
import 'widget_service.dart';

/// Canonical week-start encoding is [DateTime.weekday] (1 = Monday,
/// 7 = Sunday). A stored 0 (the old Sunday encoding) normalises to
/// Sunday; any other out-of-range value falls back to Monday.
int _normalizeWeekStart(int v) {
  if (v == 0 || v == DateTime.sunday) return DateTime.sunday;
  if (v >= DateTime.monday && v <= DateTime.saturday) return v;
  return DateTime.monday;
}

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
  static const _kWeekStart = 'week_start'; // DateTime.weekday: 1 = Mon, 7 = Sun
  static const _kCustomAccent = 'custom_accent'; // picked accent ARGB int
  static const _kCustomPrimary = 'custom_primary'; // legacy accent key
  static const _kCustomRoles = 'custom_roles_json'; // role overrides JSON
  static const _kAppStyle = 'app_style'; // 'automatic' | 'clear' | 'material'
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
  // Display preferences (reference: the mCal Display Preferences
  // screen). All ON by default, so existing screens look unchanged.
  static const _kShowHolidays = 'show_holidays';
  static const _kShowSabbath = 'show_sabbath';
  static const _kShowAstrology = 'show_astrology';
  static const _kShowWesternDates = 'show_western_dates';
  static const _kShowMyanmarDates = 'show_myanmar_dates';
  static const _kLocationId = 'location_id'; // picked town id, default 'yangon'

  /// Font-size scale bounds and presets (Small / Normal / Large / XL).
  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.30;
  static const List<double> fontScalePresets = [0.9, 1.0, 1.15, 1.30];

  // AIO Gold is the default theme (Alexander, 2026-12-07: five
  // palettes, Gold default in System mode). The stored id is always a
  // resolved light/dark variant, never a bare palette id.
  String themeId = 'aio_gold';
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
  /// Custom-colours accent (picked colour, ARGB int). Null = no custom
  /// theme; the five built-in palettes apply instead.
  int? customAccent;
  /// Custom-colours Advanced role overrides, by role key
  /// (primary/accent/today/sabbath/holiday/yatyaza/pyathada/surface/
  /// onSurface/background/onPrimary/onSecondary/onTertiary/onError).
  /// Empty = every role derives from the accent.
  Map<String, int> customRoles = <String, int>{};
  /// App style: 'automatic' (Material on Android, Clear on
  /// iPhone/iPad/Mac/web), 'clear' (frosted glass everywhere) or
  /// 'material' (solid Material bars/lists everywhere).
  String appStyle = 'automatic';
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
  // Display preferences: what the month grid and legend show.
  bool showHolidays = true;
  bool showSabbath = true;
  bool showAstrology = true;
  bool showWesternDates = true;
  bool showMyanmarDates = true;
  // Picked town id (see lib/data/myanmar_locations.dart). Nothing in
  // the app consumes coordinates yet — all Myanmar-date math is
  // location-independent and the timezone is fixed UTC+6:30 — so this
  // is stored now for future moon / sun use, and shown on the
  // Settings Location row.
  String locationId = 'yangon';

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    themeId = p.getString(_kThemeId) ?? 'aio_gold';
    layoutId = p.getString(_kLayoutId) ?? 'almanac';
    // Migrate the old dark_mode bool once; afterwards theme_mode rules.
    final storedMode = p.getString(_kThemeMode);
    if (storedMode == 'light' || storedMode == 'dark' || storedMode == 'system') {
      themeMode = storedMode!;
    } else {
      final oldDark = p.getBool(_kDarkMode);
      themeMode = oldDark == null ? 'system' : (oldDark ? 'dark' : 'light');
    }
    // The stored theme id is always a resolved variant: re-resolve it
    // through palette + mode so a fresh install (AIO Gold + system)
    // follows the phone, and a stored id from a removed palette
    // (Soft Glass, Ruby, Sapphire, ...) lands on its replacement.
    themeId = resolveThemeId(
      paletteOf(themeId),
      mode: themeMode,
      platformDark: _platformDark(),
    );
    usageStats = p.getBool(_kUsageStats) ?? false;
    crashReports = p.getBool(_kCrashReports) ?? false;
    easyReading = p.getBool(_kEasyReading) ?? false;
    preferShanYear = p.getBool(_kPreferShanYear) ?? false;
    appLanguage = p.getString(_kAppLanguage) ?? 'my';
    calendarLanguage = p.getString(_kCalendarLanguage) ?? 'my';
    weekStart = _normalizeWeekStart(p.getInt(_kWeekStart) ?? 1);
    customAccent = p.getInt(_kCustomAccent) ?? p.getInt(_kCustomPrimary);
    customRoles = _decodeRoles(p.getString(_kCustomRoles));
    appStyle = p.getString(_kAppStyle) ?? 'automatic';
    if (appStyle != 'clear' && appStyle != 'material') {
      appStyle = 'automatic';
    }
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
    showHolidays = p.getBool(_kShowHolidays) ?? true;
    showSabbath = p.getBool(_kShowSabbath) ?? true;
    showAstrology = p.getBool(_kShowAstrology) ?? true;
    showWesternDates = p.getBool(_kShowWesternDates) ?? true;
    showMyanmarDates = p.getBool(_kShowMyanmarDates) ?? true;
    locationId = p.getString(_kLocationId) ?? 'yangon';
    notifyListeners();
  }

  /// The theme actually in effect: the picked custom-colours theme
  /// when the current palette is 'custom' and an accent is stored,
  /// otherwise the built-in palette variant for [themeId].
  CalendarTheme get currentTheme {
    if (paletteOf(themeId) == customPaletteId && customAccent != null) {
      return customThemeFrom(
        accent: Color(customAccent!),
        dark: themeId == 'custom_dark',
        roles: customRoles.map(
          (key, value) => MapEntry(key, Color(value)),
        ),
      );
    }
    return themeById(themeId);
  }

  /// Whether the frosted-glass look applies: Clear style always,
  /// Material style never, Automatic follows the platform (Material
  /// on Android, Clear on iPhone/iPad/Mac/web).
  bool get useGlass {
    if (appStyle == 'clear') return true;
    if (appStyle == 'material') return false;
    // Automatic: Material on Android, Clear everywhere else.
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
        return false;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return true;
    }
  }

  Future<void> setAppStyle(String v) async {
    appStyle = (v == 'clear' || v == 'material') ? v : 'automatic';
    await _save(_kAppStyle, appStyle);
  }

  /// Pick a custom accent colour: the whole scheme re-derives from it
  /// and any Advanced role overrides are reset (a new accent starts
  /// from its own derived roles).
  Future<void> setCustomAccent(int? v) async {
    customAccent = v;
    customRoles = <String, int>{};
    final p = _prefs ?? await SharedPreferences.getInstance();
    _prefs = p;
    if (v == null) {
      await p.remove(_kCustomAccent);
      await p.remove(_kCustomPrimary);
    } else {
      await p.setInt(_kCustomAccent, v);
    }
    await p.remove(_kCustomRoles);
    notifyListeners();
  }

  /// Override one Advanced role colour (does not reset the others).
  Future<void> setCustomRole(String role, int value) async {
    customRoles = Map<String, int>.from(customRoles)..[role] = value;
    await _save(_kCustomRoles, jsonEncode(customRoles));
  }

  /// Clear all Advanced role overrides (back to accent-derived roles).
  Future<void> clearCustomRoles() async {
    customRoles = <String, int>{};
    await _prefs?.remove(_kCustomRoles);
    notifyListeners();
  }

  static Map<String, int> _decodeRoles(String? raw) {
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, int>{};
      final out = <String, int>{};
      decoded.forEach((key, value) {
        final n = value is int ? value : int.tryParse('$value');
        if (key is String && n != null) out[key] = n;
      });
      return out;
    } catch (_) {
      return <String, int>{};
    }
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

  /// Pick one of the five palettes; the stored theme id becomes that
  /// palette's variant for the current mode (light / dark / system).
  Future<void> setPalette(String palette) async {
    await setTheme(
      resolveThemeId(
        paletteOf(palette),
        mode: themeMode,
        platformDark: _platformDark(),
      ),
    );
  }

  /// Re-resolve the current palette's variant for the current mode.
  /// Used when the phone's brightness changes while mode is 'system'.
  Future<void> reResolveTheme() async {
    final resolved = resolveThemeId(
      paletteOf(themeId),
      mode: themeMode,
      platformDark: _platformDark(),
    );
    if (resolved != themeId) await setTheme(resolved);
  }

  bool _platformDark() =>
      ui.PlatformDispatcher.instance.platformBrightness ==
      ui.Brightness.dark;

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
    // A mode change re-resolves the palette's variant (light <-> dark),
    // so the stored theme id always matches the mode.
    await setTheme(
      resolveThemeId(
        paletteOf(themeId),
        mode: themeMode,
        platformDark: _platformDark(),
      ),
    );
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

  /// Display preferences (month grid + legend). Each setter persists
  /// the flag and notifies listeners so the grid redraws at once.
  Future<void> setShowHolidays(bool v) async {
    showHolidays = v;
    await _save(_kShowHolidays, v);
  }

  Future<void> setShowSabbath(bool v) async {
    showSabbath = v;
    await _save(_kShowSabbath, v);
  }

  Future<void> setShowAstrology(bool v) async {
    showAstrology = v;
    await _save(_kShowAstrology, v);
  }

  Future<void> setShowWesternDates(bool v) async {
    showWesternDates = v;
    await _save(_kShowWesternDates, v);
  }

  Future<void> setShowMyanmarDates(bool v) async {
    showMyanmarDates = v;
    await _save(_kShowMyanmarDates, v);
  }

  /// The picked town, resolved from [locationId]. A stale / unknown
  /// stored id falls back to Yangon — the picker never shows nothing.
  MyanmarLocation get currentLocation =>
      locationById(locationId) ?? locationById('yangon')!;

  /// Pick a town: persists the id and notifies listeners so the
  /// Settings row redraws at once.
  Future<void> setLocationId(String id) async {
    locationId = id;
    await _save(_kLocationId, id);
  }

  /// Reset every preference to its fresh-install default (used by
  /// Settings → Reset All Settings). The onboarding flag is kept so a
  /// reset does not force the first-run tour again.
  Future<void> resetAll() async {
    themeId = 'aio_gold';
    layoutId = 'almanac';
    themeMode = 'system';
    usageStats = false;
    crashReports = false;
    easyReading = false;
    preferShanYear = false;
    appLanguage = 'my';
    calendarLanguage = 'my';
    weekStart = 1;
    customAccent = null;
    customRoles = <String, int>{};
    appStyle = 'automatic';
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
    showHolidays = true;
    showSabbath = true;
    showAstrology = true;
    showWesternDates = true;
    showMyanmarDates = true;
    locationId = 'yangon';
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
      _kCustomAccent,
      _kCustomRoles,
      _kAppStyle,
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
      _kShowHolidays,
      _kShowSabbath,
      _kShowAstrology,
      _kShowWesternDates,
      _kShowMyanmarDates,
      _kLocationId,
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
    // Canonical encoding is DateTime.weekday (1 = Monday, 7 = Sunday);
    // a stored 0 (the old Sunday encoding) normalises to Sunday.
    weekStart = _normalizeWeekStart(v);
    await _save(_kWeekStart, weekStart);
  }

  /// Backwards-compatible name for [setCustomAccent]: the stored
  /// value is the picked accent colour.
  Future<void> setCustomPrimary(int? v) async => setCustomAccent(v);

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
