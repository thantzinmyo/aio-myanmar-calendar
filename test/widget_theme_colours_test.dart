import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/services/widget_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

void main() {
  group('themeColourMap', () {
    test('all 10 themes expose the 4 widget colour keys', () {
      // 5 palettes x light/dark (theme reduction, 2026-12-07).
      expect(allCalendarThemes.length, 10);
      for (final theme in allCalendarThemes) {
        final map = WidgetService.themeColourMap(theme);
        expect(
          map.keys.toSet(),
          {'widget_accent', 'widget_text', 'widget_muted', 'widget_highlight_bg'},
          reason: 'missing colour key for theme ${theme.id}',
        );
      }
    });

    test('values are opaque-ish ARGB ints derived from the theme', () {
      for (final theme in allCalendarThemes) {
        final map = WidgetService.themeColourMap(theme);
        for (final entry in map.entries) {
          final value = entry.value;
          final alpha = (value >> 24) & 0xFF;
          // Fully opaque for text/accent/highlight; 65% alpha for muted.
          expect(alpha, greaterThanOrEqualTo(0x80),
              reason: '${entry.key} too transparent for ${theme.id}');
        }
        expect(map['widget_accent'], theme.accentText.toARGB32());
        expect(map['widget_text'], theme.onSurface.toARGB32());
        expect(map['widget_highlight_bg'], theme.todayColor.toARGB32());
        // Muted keeps onSurface's RGB, only the alpha is reduced.
        final muted = map['widget_muted']!;
        expect(muted & 0xFFFFFF, theme.onSurface.toARGB32() & 0xFFFFFF);
        final mutedAlpha = (muted >> 24) & 0xFF;
        expect(mutedAlpha, lessThan(0xFF));
        expect(mutedAlpha, greaterThanOrEqualTo(0x80));
      }
    });

    test('accent differs appropriately per theme', () {
      final accents = allCalendarThemes
          .map((t) => WidgetService.themeColourMap(t)['widget_accent']!)
          .toSet();
      // Not one accent for every theme: light palettes use a dark
      // readable accent, dark palettes a light one.
      expect(accents.length, greaterThan(1));
      for (final theme in allCalendarThemes) {
        final accent = WidgetService.themeColourMap(theme)['widget_accent']!;
        final luminance = Color(accent).computeLuminance();
        if (theme.isDark) {
          expect(luminance, greaterThan(0.35),
              reason: 'dark theme ${theme.id} accent too dark to read');
        } else {
          expect(luminance, lessThan(0.35),
              reason: 'light theme ${theme.id} accent too pale to read');
        }
      }
    });
  });

  group('widgetKeys contract', () {
    test('new native-contract keys exist', () {
      for (final key in [
        'today_weekday',
        'week_today_index',
        'next_holiday_date',
        'moon_phase_index',
      ]) {
        expect(WidgetService.widgetKeys, contains(key));
      }
      // Existing keys are unchanged.
      for (final key in [
        'today_myanmar',
        'today_western',
        'moon_phase',
        'full_moon_in_days',
        'next_holiday',
        'next_holiday_in_days',
        'week_days',
      ]) {
        expect(WidgetService.widgetKeys, contains(key));
      }
    });

    test('colour keys exist', () {
      for (final key in [
        'widget_accent',
        'widget_text',
        'widget_muted',
        'widget_highlight_bg',
      ]) {
        expect(WidgetService.widgetColourKeys, contains(key));
      }
    });
  });

  group('moon phase + weekday helpers', () {
    test('moonPhaseIndex maps the four phases', () {
      expect(WidgetService.moonPhaseIndex('new'), 0);
      expect(WidgetService.moonPhaseIndex('waxing'), 1);
      expect(WidgetService.moonPhaseIndex('full'), 2);
      expect(WidgetService.moonPhaseIndex('waning'), 3);
    });

    test('weekday names are Monday-first, 7 entries', () {
      expect(WidgetService.myanmarWeekdayNames.length, 7);
      expect(WidgetService.myanmarWeekdayNames.first, 'တနင်္လာ');
      expect(WidgetService.myanmarWeekdayNames.last, 'တနင်္ဂနွေ');
    });
  });

  group('theme sync safety (no platform channel)', () {
    test('syncThemeColours never throws without a HomeWidget channel',
        () async {
      SharedPreferences.setMockInitialValues({'theme_id': 'jade'});
      // No mock for the home_widget method channel: the plugin call
      // must fail safe inside syncThemeColours, not escape.
      await WidgetService.syncThemeColours();
    });

    test('setTheme with mock prefs completes (sync is fire-and-forget)',
        () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setTheme('ruby');
      expect(settings.themeId, 'ruby');
      await settings.setThemeMode('dark');
      expect(settings.themeMode, 'dark');
    });
  });
}
