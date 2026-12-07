import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/screens/theme_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:aio_myanmar_calendar/widgets/glass_card.dart';

/// Contrast pass (2026-12-02): Alexander reported the text looked faded
/// everywhere on the installed APK. These tests lock in the fixes:
/// dark/heavy text colours on every palette, w600+ body text, and
/// opaque-enough glass so text on glass stays crisp.
///
/// WCAG-style ratio, same maths as [Color.computeLuminance].
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('palette text contrast', () {
    for (final theme in allCalendarThemes) {
      test('${theme.id}: onSurface readable on surface and background',
          () {
        expect(_contrast(theme.onSurface, theme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'onSurface vs surface');
        expect(_contrast(theme.onSurface, theme.background),
            greaterThanOrEqualTo(4.5),
            reason: 'onSurface vs background');
      });

      test('${theme.id}: accentText readable on surface and background',
          () {
        // accentText is the text form of the accent. The raw accent is
        // pale gold / pale cyan on the light palettes (contrast ~2.0 on
        // white) and must never be used as text there.
        expect(_contrast(theme.accentText, theme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'accentText vs surface');
        expect(_contrast(theme.accentText, theme.background),
            greaterThanOrEqualTo(4.5),
            reason: 'accentText vs background');
      });

      test('${theme.id}: holiday colour readable as text on surface', () {
        // The Myanmar sub-date in grid cells is drawn in holidayColor.
        expect(_contrast(theme.holidayColor, theme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'holidayColor vs surface');
      });

      test('${theme.id}: accentText is at least as dark as accent '
          'on light palettes', () {
        if (theme.isDark) return;
        expect(
          _contrast(theme.accentText, theme.surface),
          greaterThanOrEqualTo(_contrast(theme.accent, theme.surface)),
          reason: 'accentText must beat raw accent as text on light themes',
        );
      });
    }

    test('textOn picks a readable colour on every accent/primary fill',
        () {
      for (final theme in allCalendarThemes) {
        for (final fill in [theme.accent, theme.primary]) {
          expect(_contrast(textOn(fill), fill), greaterThanOrEqualTo(4.5),
              reason: '${theme.id} textOn($fill)');
        }
      }
    });
  });

  group('toThemeData text weights', () {
    for (final theme in allCalendarThemes) {
      test('${theme.id}: body >= w500, titles >= w700', () {
        final textTheme = toThemeData(theme).textTheme;
        for (final style in [
          textTheme.bodyLarge,
          textTheme.bodyMedium,
          textTheme.bodySmall,
        ]) {
          expect(style, isNotNull);
          expect(style!.fontWeight!.value,
              greaterThanOrEqualTo(FontWeight.w500.value),
              reason: 'body weight');
        }
        for (final style in [
          textTheme.titleLarge,
          textTheme.titleMedium,
          textTheme.titleSmall,
          textTheme.headlineSmall,
        ]) {
          expect(style, isNotNull);
          expect(style!.fontWeight!.value,
              greaterThanOrEqualTo(FontWeight.w700.value),
              reason: 'title weight');
        }
      });

      test('${theme.id}: bottom nav labels are near-full opacity', () {
        final nav = toThemeData(theme).bottomNavigationBarTheme;
        // The old unselected colour was onSurface at 0.6 — grey labels.
        expect(nav.unselectedItemColor!.a, greaterThanOrEqualTo(0.75));
        expect(nav.selectedItemColor, theme.accentText);
        expect(nav.unselectedLabelStyle!.fontWeight!.value,
            greaterThanOrEqualTo(FontWeight.w500.value));
      });

      test('${theme.id}: hint/label text is near-full opacity', () {
        final input = toThemeData(theme).inputDecorationTheme;
        expect(input.hintStyle!.color!.a, greaterThanOrEqualTo(0.75));
        expect(input.labelStyle!.color!.a, greaterThanOrEqualTo(0.75));
      });
    }
  });

  group('theme screen and dialog gaps (2026-12-02 audit)', () {
    for (final theme in allCalendarThemes) {
      test('${theme.id}: sabbath colour readable as text on surface', () {
        // The Widgets Today preview and the Theme screen use
        // sabbathColor as secondary text. Lotus was 3.76 (EC407A) —
        // fixed to its deep primary AD1457 (5.87).
        expect(_contrast(theme.sabbathColor, theme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'sabbathColor vs surface');
      });

      test('${theme.id}: textOn readable on every fill colour', () {
        // Highlighted cells / badges sit on solid today, sabbath and
        // holiday fills with textOn() text. The old textOn test only
        // covered accent/primary fills. Day-type pills (2026-12-07)
        // also sit on yatyaza / pyathada fills.
        for (final fill in [
          theme.todayColor,
          theme.sabbathColor,
          theme.holidayColor,
          theme.yatyazaColor,
          theme.pyathadaColor,
        ]) {
          expect(_contrast(textOn(fill), fill), greaterThanOrEqualTo(4.5),
              reason: '${theme.id} textOn($fill)');
        }
      });

      test('${theme.id}: dialog surface readable', () {
        // Confirm/reset dialogs and pickers sit on the dialog surface
        // with onSurface text (GlassAlertDialog inherits it).
        final data = toThemeData(theme);
        expect(
          _contrast(theme.onSurface,
              data.dialogTheme.backgroundColor ?? theme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurface vs dialog background',
        );
      });

      test('${theme.id}: derived onSurfaceVariant readable', () {
        // The What's New date line and the Settings font preview use
        // colorScheme.onSurfaceVariant (seed-derived, not a palette
        // colour) — measured 8.43+ on every theme; lock it in.
        final data = toThemeData(theme);
        expect(
          _contrast(data.colorScheme.onSurfaceVariant, theme.surface),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurfaceVariant vs surface',
        );
        expect(
          _contrast(data.colorScheme.onSecondaryContainer,
              data.colorScheme.secondaryContainer),
          greaterThanOrEqualTo(4.5),
          reason: 'segmented-button selected label vs fill',
        );
      });

      test('${theme.id}: selected chip label readable on blended fill',
          () {
        // chipTheme.selectedColor is accent at 0.35 over the surface
        // with an onSurface label — the old Settings chips used a
        // SOLID accent fill with an onSurface label instead (1.27 on
        // Pagoda). Blend it the way Flutter does and check the label.
        Color blend(Color fg, double alpha, Color bg) => Color.fromRGBO(
          ((fg.r * alpha + bg.r * (1 - alpha)) * 255).round(),
          ((fg.g * alpha + bg.g * (1 - alpha)) * 255).round(),
          ((fg.b * alpha + bg.b * (1 - alpha)) * 255).round(),
          1,
        );
        final selectedBg = blend(theme.accent, 0.35, theme.surface);
        expect(_contrast(theme.onSurface, selectedBg),
            greaterThanOrEqualTo(4.5),
            reason: 'onSurface vs blended selected-chip fill');
      });
    }

    testWidgets('theme screen hero uses textOn(primary), not dark text',
        (tester) async {
      // Regression test for the Home hero bug, locked in on the new
      // screen: hardcoded 0xFF1A1A1A on theme.primary was 1.47 on Royal
      // and below 4.5 on 7 of the old 14 themes. The preview hero must
      // use textOn(primary) on every theme.
      for (final id in ['aio_gold', 'red', 'blue', 'jade', 'thingyan']) {
        final theme = themeById(id);
        final settings = AppSettings()
          ..themeId = id
          ..appLanguage = 'en';
        await tester.pumpWidget(
          ChangeNotifierProvider<AppSettings>.value(
            value: settings,
            child: MaterialApp(
              theme: toThemeData(theme),
              home: const ThemeScreen(),
            ),
          ),
        );
        await tester.pump();
        final dateText = tester.widget<Text>(
          find.textContaining(' / '),
        );
        expect(dateText.style?.color, textOn(theme.primary),
            reason: '$id hero date must use textOn(primary)');
        // The sample button's label colour comes from the button
        // style (foregroundColor), not the label Text's own style.
        final button = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(
          button.style?.foregroundColor?.resolve({}),
          textOn(theme.accent),
          reason: '$id sample button label must use textOn(accent)',
        );
      }
    });
  });

  group('Glass opacity', () {
    testWidgets('GlassCard gradient alphas >= 0.7', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setAppStyle('clear');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const MaterialApp(
            home: Scaffold(body: GlassCard(child: Text('hello'))),
          ),
        ),
      );
      await tester.pump();
      final containers = tester.widgetList<Container>(find.byType(Container));
      final glass = containers
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.gradient is LinearGradient);
      final gradient = glass.gradient! as LinearGradient;
      expect(gradient.colors, isNotEmpty);
      for (final color in gradient.colors) {
        expect(color.a, greaterThanOrEqualTo(0.7),
            reason: 'glass gradient alpha ${color.a}');
      }
      final border = glass.border as Border?;
      expect(border, isNotNull);
      expect(border!.top.color.a, greaterThanOrEqualTo(0.7),
          reason: 'glass border alpha');
    });

    testWidgets('glassDecoration fill and border alphas >= 0.7',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setAppStyle('clear');
      late BoxDecoration decoration;
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  decoration = glassDecoration(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(decoration.color!.a, greaterThanOrEqualTo(0.7),
          reason: 'glassDecoration fill alpha');
      final border = decoration.border as Border?;
      expect(border, isNotNull);
      expect(border!.top.color.a, greaterThanOrEqualTo(0.7),
          reason: 'glassDecoration border alpha');
    });

    test('glass ThemeData surfaces are opaque enough', () {
      final glass = themeById('aio_gold');
      final data = toThemeData(glass);
      expect(data.cardColor.a, greaterThanOrEqualTo(0.8));
      expect(data.appBarTheme.backgroundColor!.a,
          greaterThanOrEqualTo(0.8));
      expect(data.bottomNavigationBarTheme.backgroundColor!.a,
          greaterThanOrEqualTo(0.8));
    });
  });
}
