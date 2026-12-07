// Batch 2 tests (v1.3.0): hero full-moon countdown, theme-following
// colours, Studio preset gallery (23), custom colours + app style,
// AI prompt injection, People in backup, Settings reorg, SectionIcon.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_calendar_dart/ai.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/screens/custom_colours_screen.dart';
import 'package:aio_myanmar_calendar/screens/privacy_screen.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/screens/theme_screen.dart';
import 'package:aio_myanmar_calendar/services/ai_prompt_service.dart';
import 'package:aio_myanmar_calendar/services/backup_service.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/people_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/studio/studio_templates.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:aio_myanmar_calendar/widgets/section_icon.dart';

Widget _wrap(Widget child, AppSettings settings) {
  final theme = settings.currentTheme;
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      theme: toThemeData(theme, glass: settings.useGlass),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('hero full-moon countdown (FIX 1)', () {
    test('nextFullMoon lands on a real full moon within 40 days', () {
      final from = DateTime(2026, 12, 7);
      final next = CalendarService.nextFullMoon(from);
      expect(next, isNotNull);
      expect(CalendarService.dayFor(next!).isFullMoon, isTrue);
      final days = next.difference(from).inDays;
      expect(days, greaterThanOrEqualTo(0));
      expect(days, lessThan(40));
      // Dec 7 2026 is လဆုတ် ၁၃ — the next full moon is Dec 24.
      expect(next, DateTime(2026, 12, 24));
      expect(days, 17);
    });

    test('countdown is 0 days on the full-moon day itself', () {
      final next = CalendarService.nextFullMoon(DateTime(2026, 12, 24));
      expect(next, DateTime(2026, 12, 24));
      expect(next!.difference(DateTime(2026, 12, 24)).inDays, 0);
    });
  });

  group('colours follow the theme (FIX 2)', () {
    test('the five palettes have five distinct primaries', () {
      final primaries = paletteIds
          .map((id) => themeById(id).primary)
          .toList();
      expect(primaries.toSet().length, paletteIds.length);
      expect(themeById('aio_gold').primary, isNot(themeById('red').primary));
      expect(themeById('aio_gold').primary, isNot(themeById('jade').primary));
    });

    test('every palette resolves a hero fill that is its own primary', () {
      // The Home hero fill is theme.primary (not a hardcoded gold);
      // the Theme screen live preview already asserts the same rule.
      // Here: each non-gold palette's primary is the colour its hero
      // must wear — never the old hardcoded gold.
      for (final id in paletteIds.where((p) => p != 'aio_gold')) {
        final theme = themeById(id);
        expect(
          theme.primary,
          isNot(const Color(0xFFD4AF37)),
          reason: '$id hero must not be the old hardcoded gold',
        );
      }
    });

    test('day-type semantic colours are per-palette data, not fixed', () {
      final gold = themeById('aio_gold');
      final jade = themeById('jade');
      expect(gold.sabbathColor, isNot(jade.sabbathColor));
      expect(gold.holidayColor, isNot(jade.holidayColor));
    });

    testWidgets('SectionIcon renders its section colour', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await tester.pumpWidget(
        _wrap(
          const SectionIcon(color: Color(0xFF00A86B), icon: Icons.star),
          settings,
        ),
      );
      final containers = tester.widgetList<Container>(find.byType(Container));
      final tile = containers.firstWhere(
        (c) => (c.decoration as BoxDecoration?)?.color == const Color(0xFF00A86B),
      );
      expect((tile.decoration! as BoxDecoration).color, const Color(0xFF00A86B));
      expect(find.byIcon(Icons.star), findsOneWidget);
    });

    testWidgets('SectionIcon section colours map the six nav tabs',
        (tester) async {
      final theme = themeById('aio_gold');
      expect(SectionIcon.sectionColor(theme, 0), theme.primary);
      expect(SectionIcon.sectionColor(theme, 1), theme.accent);
      expect(SectionIcon.sectionColor(theme, 2), theme.holidayColor);
      expect(SectionIcon.sectionColor(theme, 3), theme.yatyazaColor);
      expect(SectionIcon.sectionColor(theme, 4), theme.pyathadaColor);
      expect(SectionIcon.sectionColor(theme, 5), theme.sabbathColor);
    });
  });

  group('Studio preset gallery (23)', () {
    test('exactly 23 presets with unique ids', () {
      expect(allStudioPresets.length, 23);
      expect(
        allStudioPresets.map((p) => p.id).toSet().length,
        allStudioPresets.length,
      );
    });

    test('sizes: Wall 5, Desk 5, Social 5, Story 4, Annual 4', () {
      int of(StudioPresetSize s) =>
          allStudioPresets.where((p) => p.size == s).length;
      expect(of(StudioPresetSize.wall), 5);
      expect(of(StudioPresetSize.desk), 5);
      expect(of(StudioPresetSize.social), 5);
      expect(of(StudioPresetSize.story), 4);
      expect(of(StudioPresetSize.annual), 4);
    });

    test('all five moods are represented', () {
      for (final mood in StudioPresetMood.values) {
        expect(
          allStudioPresets.any((p) => p.mood == mood),
          isTrue,
          reason: 'mood $mood missing',
        );
      }
    });

    test('fromPreset maps sizes and prefixes the id', () {
      for (final preset in allStudioPresets) {
        final template = StudioTemplate.fromPreset(preset);
        expect(template.id, 'preset_${preset.id}');
        expect(template.widthMm, preset.widthMm);
        expect(template.heightMm, preset.heightMm);
        expect(template.primaryColor, preset.primaryColor);
        switch (preset.size) {
          case StudioPresetSize.wall:
            expect(template.size, StudioPageSize.wallA3);
          case StudioPresetSize.desk:
            expect(template.size, StudioPageSize.desk);
          case StudioPresetSize.social:
            expect(template.size, StudioPageSize.socialSquare);
          case StudioPresetSize.story:
            expect(template.size, StudioPageSize.story);
          case StudioPresetSize.annual:
            expect(template.size, StudioPageSize.landscape);
        }
      }
    });

    test('filters narrow the gallery', () {
      expect(
        studioPresetsFiltered(size: StudioPresetSize.wall).length,
        5,
      );
      expect(
        studioPresetsFiltered(mood: StudioPresetMood.night).length,
        5,
      );
      expect(
        studioPresetsFiltered(
          size: StudioPresetSize.annual,
          mood: StudioPresetMood.heritage,
        ).length,
        1,
      );
      expect(studioPresetsFiltered().length, 23);
    });
  });

  group('custom colours + app style', () {
    test('every accent choice yields readable accent text (>= 4.5)', () {
      final lightSurface = themeById('aio_gold_light').surface;
      final darkSurface = themeById('aio_gold').surface;
      for (final accent in CustomColoursScreen.accentChoices) {
        expect(
          themeContrastRatio(
            readableAccentText(accent, lightSurface),
            lightSurface,
          ),
          greaterThanOrEqualTo(4.5),
          reason: 'accent $accent on light surface',
        );
        expect(
          themeContrastRatio(
            readableAccentText(accent, darkSurface),
            darkSurface,
          ),
          greaterThanOrEqualTo(4.5),
          reason: 'accent $accent on dark surface',
        );
      }
    });

    test('customThemeFrom derives the whole scheme from one accent', () {
      const accent = Color(0xFF00A86B);
      final light = customThemeFrom(accent: accent, dark: false);
      final dark = customThemeFrom(accent: accent, dark: true);
      expect(light.primary, accent);
      expect(dark.primary, accent);
      expect(light.todayColor, accent);
      expect(light.isDark, isFalse);
      expect(dark.isDark, isTrue);
      expect(light.background, isNot(dark.background));
    });

    test('customThemeFrom honours Advanced role overrides', () {
      const accent = Color(0xFF00A86B);
      const override = Color(0xFFE0115F);
      final theme = customThemeFrom(
        accent: accent,
        dark: false,
        roles: const {'primary': override},
      );
      expect(theme.primary, override);
      expect(theme.accent, accent);
    });

    test('shiftLightness clamps to the 0..1 range', () {
      const color = Color(0xFF808080);
      final up = HSLColor.fromColor(shiftLightness(color, 2.0)).lightness;
      final down = HSLColor.fromColor(shiftLightness(color, -2.0)).lightness;
      expect(up, 1.0);
      expect(down, 0.0);
    });

    test('app style: clear always glass, material never glass',
        () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setAppStyle('clear');
      expect(settings.useGlass, isTrue);
      await settings.setAppStyle('material');
      expect(settings.useGlass, isFalse);
      await settings.setAppStyle('automatic');
      // The flutter-test host platform is Android, so Automatic is
      // Material there (useGlass false); on iPhone/iPad/Mac/web it
      // would be Clear (true). The rule itself is the same one
      // lib/main.dart and the Theme screen rely on.
      expect(settings.useGlass, isFalse);
    });

    test('picking a new accent resets the Advanced roles', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setCustomAccent(0xFF00A86B);
      await settings.setPalette(customPaletteId);
      await settings.setCustomRole('primary', 0xFFE0115F);
      expect(settings.customRoles, isNotEmpty);
      expect(settings.currentTheme.primary, const Color(0xFFE0115F));
      await settings.setCustomAccent(0xFF42A5F5);
      expect(settings.customRoles, isEmpty);
      expect(settings.currentTheme.primary, const Color(0xFF42A5F5));
    });

    test('currentTheme is the custom theme when the palette is custom',
        () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      await settings.setCustomAccent(0xFF7C5CF6);
      await settings.setPalette(customPaletteId);
      expect(settings.currentTheme.primary, const Color(0xFF7C5CF6));
      expect(settings.currentTheme.nameEn, contains('Custom'));
    });
  });

  group('AI horoscope prompt injection', () {
    test('2026-12-02 gains its Yatyaza / Pyathada / Sabbath section',
        () {
      final prompt = buildAiPromptForDay(
        DateTime(2026, 12, 2),
        language: Language.myanmar,
      );
      expect(prompt, contains('နက္ခတ်ဗေဒဆိုင်ရာ နေ့ရက်များ'));
      expect(prompt, contains('ရက်ရာဇာ'));
      expect(prompt, contains('မွန်းလွဲ ပြဿဒါး'));
      expect(prompt, contains('ဥပုသ်'));
      // Each injected name appears exactly once — no duplication.
      expect('ရက်ရာဇာ'.allMatches(prompt).length, 1);
      expect('မွန်းလွဲ ပြဿဒါး'.allMatches(prompt).length, 1);
      expect('ဥပုသ်'.allMatches(prompt).length, 1);
      // The injected section sits before the Naga Head line.
      expect(
        prompt.indexOf('နက္ခတ်ဗေဒဆိုင်ရာ နေ့ရက်များ'),
        lessThan(prompt.indexOf('နဂါးခေါင်း')),
      );
    });

    test('English prompt gains the same day-types in English', () {
      final prompt = buildAiPromptForDay(
        DateTime(2026, 12, 2),
        language: Language.english,
      );
      expect(prompt, contains('Yatyaza'));
      expect(prompt, contains('Afternoon Pyathada'));
      expect(prompt, contains('Sabbath'));
    });

    test('a day with no day-types returns the engine prompt unchanged',
        () {
      // 2026-12-07 is an ordinary day (သာမန်နေ့): no Yatyaza,
      // no Pyathada, no Sabbath.
      final date = DateTime(2026, 12, 7);
      final complete = MyanmarCalendar.getCompleteDateFor(
        date.year,
        date.month,
        date.day,
      );
      final engine = AIPromptService.generatePrompt(
        complete,
        language: Language.myanmar,
      );
      expect(buildAiPromptForDay(date, language: Language.myanmar), engine);
    });
  });

  group('People in backup', () {
    test('export -> parse round-trips people', () {
      final people = <Person>[
        Person(id: 'p1', name: 'မောင်မောင်', birthDate: DateTime(1990, 5, 12)),
        Person(id: 'p2', name: 'မမ', birthDate: DateTime(2000, 2, 29)),
      ];
      final doc = BackupService.buildBackupJson(
        events: const [],
        notes: const [],
        merit: const [],
        people: people,
        reminders: const BackupReminders(),
      );
      final parsed = BackupService.parseBackup(jsonEncode(doc));
      expect(parsed.people.length, 2);
      expect(parsed.people.first.name, 'မောင်မောင်');
      expect(parsed.people[1].birthDate, DateTime(2000, 2, 29));
    });

    test('old backups without a people key still parse', () {
      final doc = BackupService.buildBackupJson(
        events: const [],
        notes: const [],
        merit: const [],
        reminders: const BackupReminders(),
      );
      // Simulate a pre-1.3.0 backup: strip the people list.
      (doc['data'] as Map<String, dynamic>).remove('people');
      final parsed = BackupService.parseBackup(jsonEncode(doc));
      expect(parsed.people, isEmpty);
    });
  });

  group('Settings reorg (GENERAL / CALENDAR / OTHERS)', () {
    testWidgets('Theme screen has the exact required structure',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrap(const ThemeScreen(), settings),
      );
      await tester.pump();
      // APP STYLE: Automatic / Clear / Material.
      expect(find.text('App ပုံစံ'), findsOneWidget);
      expect(find.text('အလိုအလျောက်'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
      expect(find.text('Material'), findsOneWidget);
      // THEME MODE: Light / Dark / System.
      expect(find.text('Theme ပုံစံ'), findsOneWidget);
      expect(find.text('အလင်း'), findsOneWidget);
      expect(find.text('အမှောင်'), findsOneWidget);
      expect(find.text('စနစ်'), findsOneWidget);
      // THEME PRESET: the five palettes + the Custom colours row.
      expect(find.text('Theme ရွေးချယ်ရန်'), findsOneWidget);
      expect(find.text('Custom colours...'), findsOneWidget);
    });

    testWidgets('the three groups and the Location row are present',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      // Tall viewport: the Settings list is lazily built, so the
      // lower sections only exist when they are on screen.
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();
      expect(find.text('အထွေထွေ'), findsOneWidget);
      // 'ပြက္ခဒိန်' also names one grid-layout dropdown item (rendered
      // offstage), so the section header is one of two matches.
      expect(find.text('ပြက္ခဒိန်'), findsWidgets);
      expect(find.text('အခြား'), findsOneWidget);
      expect(find.text('တည်နေရာ'), findsOneWidget);
      // Batch 4: Backup / Restore moved out of Settings into the
      // Privacy & Data screen — they are gone here.
      expect(find.text('Backup ထုတ်ရန်'), findsNothing);
      expect(find.text('Backup ပြန်သွင်းရန်'), findsNothing);
      // The old standalone Privacy & Data section is gone — the row
      // now lives under OTHERS.
      expect(find.text('ကိုယ်ရေးကိုယ်တာ နှင့် ဒေတာ'), findsOneWidget);
      expect(find.text('ဆက်တင်အားလုံး ပြန်လည်သတ်မှတ်မည်'), findsOneWidget);

      // Follow the Privacy row: Backup / Restore live there now.
      await tester.tap(find.text('ကိုယ်ရေးကိုယ်တာ နှင့် ဒေတာ'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyScreen), findsOneWidget);
      expect(find.text('Backup ထုတ်ရန်'), findsOneWidget);
      expect(find.text('Backup ပြန်သွင်းရန်'), findsOneWidget);
    });
  });
}
