import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:aio_myanmar_calendar/widgets/glass_card.dart';

/// Contrast pass (2026-12-02): Alexander reported the text looked faded
/// everywhere on the installed APK. These tests lock in the fixes:
/// dark/heavy text colours on every palette, w600+ body text, and
/// opaque-enough Soft Glass so text on glass stays crisp.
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

  group('Soft Glass opacity', () {
    testWidgets('GlassCard gradient alphas >= 0.7', (tester) async {
      final settings = AppSettings();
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
      final settings = AppSettings();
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
      final glass = themeById('soft_glass');
      final data = toThemeData(glass);
      expect(data.cardColor.a, greaterThanOrEqualTo(0.8));
      expect(data.appBarTheme.backgroundColor!.a,
          greaterThanOrEqualTo(0.8));
      expect(data.bottomNavigationBarTheme.backgroundColor!.a,
          greaterThanOrEqualTo(0.8));
    });
  });
}
