// Batch 3 tests (v1.4.0): bottom-nav restructure (Views at position 2,
// Holidays in the Views hub), Studio preset flow (empty state, wizard
// steps + validation), redrawn preset art, project JSON round-trip.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/data/holidays.dart';
import 'package:aio_myanmar_calendar/main.dart';
import 'package:aio_myanmar_calendar/screens/search_screen.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_editor_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_gallery_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_wizard_screen.dart';
import 'package:aio_myanmar_calendar/screens/views_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/services/studio_project_service.dart';
import 'package:aio_myanmar_calendar/studio/preset_art.dart';
import 'package:aio_myanmar_calendar/studio/studio_project.dart';
import 'package:aio_myanmar_calendar/studio/studio_templates.dart';

Future<AppSettings> _settings(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final s = AppSettings();
  await s.load();
  return s;
}

Widget _wrap(Widget child, AppSettings settings) {
  final theme = settings.currentTheme;
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: theme.primary),
        fontFamily: 'Padauk',
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// Tall test surface (same pattern as onboarding_test): long screens
/// (Views hub, wizard step 1, Settings) have their lower rows below the
/// fold of the default 800x600 viewport, so taps there miss.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpApp(WidgetTester tester, AppSettings settings) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AppSettings>.value(
      value: settings,
      child: const AioMyanmarCalendarApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

StudioProject _sampleProject({String presetId = 'wall_calm'}) {
  final now = DateTime(2026, 12, 7, 10, 0);
  return StudioProject(
    id: 'test-project-1',
    presetId: presetId,
    span: StudioProjectSpan.twelveMonths,
    year: 2026,
    startMonth: 1,
    weekStart: 1,
    language: StudioCalendarLanguage.myanmarEnglish,
    showMyanmarDates: true,
    showMoonPhases: true,
    showHolidays: true,
    showAstrology: true,
    themeId: 'jade',
    headingFont: 'Padauk',
    bodyFont: 'Pyidaungsu',
    pageSize: StudioWizardPageSize.a3Portrait,
    bleed: false,
    safeMargin: 4,
    output: StudioOutputFormat.a4Print,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Padauk, like design_preview_test: without it the test font (Ahem)
    // overflows the fixed-height Studio tiles and the editor preview.
    final regular = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Regular.ttf'));
    await regular.load();
    final bold = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Bold.ttf'));
    await bold.load();
  });

  group('bottom nav restructure', () {
    testWidgets('nav order is Calendar/Views/Events/Studio/Convert/Settings',
        (tester) async {
      final settings = await _settings({'onboarded': true});
      await _pumpApp(tester, settings);
      expect(find.byType(MainShell), findsOneWidget);
      final bar = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(
        bar.items.map((i) => i.label).toList(),
        <String>[
          'ပြက္ခဒိန်',
          'ရှုထောင့်များ',
          'အဖြစ်အပျက်',
          'စတူဒီယို',
          'ပြောင်းလဲ',
          'ဆက်တင်',
        ],
      );
      // Holidays is no longer a nav tab.
      expect(
        bar.items.map((i) => i.label).contains('အားလပ်ရက်'),
        isFalse,
      );
    });

    testWidgets('tapping Views opens the Views hub', (tester) async {
      final settings = await _settings({'onboarded': true});
      await _pumpApp(tester, settings);
      await tester.tap(find.text('ရှုထောင့်များ'));
      await tester.pumpAndSettle();
      expect(find.byType(ViewsScreen), findsOneWidget);
    });

    testWidgets('Home AppBar has a search icon opening SearchScreen',
        (tester) async {
      final settings = await _settings({'onboarded': true});
      await _pumpApp(tester, settings);
      final searchIcon = find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.search),
      );
      expect(searchIcon, findsOneWidget);
      await tester.tap(searchIcon);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
    });
  });

  group('Views hub EXPLORE section', () {
    testWidgets('Holidays row lives in Views with its count badge',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({});
      await tester.pumpWidget(_wrap(const ViewsScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('ပိတ်ရက်များ'), findsOneWidget);
      // Badge = the computed public-holiday count (18 at the time of
      // writing — computed here, not hardcoded, so data edits keep it green).
      final publicCount = allHolidays
          .where((h) => h.type == HolidayType.public && !h.isVariableDate)
          .length;
      expect(find.text('$publicCount'), findsOneWidget);
      // Good days sits next to it in EXPLORE.
      expect(find.text('ရက်ကောင်းများ'), findsOneWidget);
    });
  });

  group('Studio empty state', () {
    testWidgets('no projects shows the empty state + both buttons',
        (tester) async {
      final settings = await _settings({});
      await tester.pumpWidget(_wrap(const StudioScreen(), settings));
      await tester.pumpAndSettle();
      expect(
        find.text('ပထမဆုံး ပြက္ခဒိန် ဒီဇိုင်းဆွဲပါ'),
        findsOneWidget,
      );
      expect(find.text('Preset များ ကြည့်ရန်'), findsOneWidget);
      expect(find.text('Project ဖိုင်ထည့်သွင်းရန်'), findsOneWidget);
    });

    testWidgets('a saved project shows in the list, not the empty state',
        (tester) async {
      final project = _sampleProject();
      final settings = await _settings({
        'studio_projects': jsonEncode([project.toJson()]),
      });
      await tester.pumpWidget(_wrap(const StudioScreen(), settings));
      await tester.pumpAndSettle();
      expect(
        find.text('ပထမဆုံး ပြက္ခဒိန် ဒီဇိုင်းဆွဲပါ'),
        findsNothing,
      );
      expect(find.text(project.displayNameMy), findsOneWidget);
      expect(find.text('Preset များ ကြည့်ရန်'), findsOneWidget);
    });

    testWidgets('tapping a project opens the editor', (tester) async {
      final project = _sampleProject();
      final settings = await _settings({
        'studio_projects': jsonEncode([project.toJson()]),
      });
      await tester.pumpWidget(_wrap(const StudioScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text(project.displayNameMy));
      await tester.pumpAndSettle();
      expect(find.byType(StudioEditorScreen), findsOneWidget);
    });
  });

  group('Studio wizard', () {
    testWidgets('page size is prefilled from the preset (wall -> A3)',
        (tester) async {
      final settings = await _settings({});
      final preset = allStudioPresets.firstWhere(
        (p) => p.id == 'wall_calm',
      );
      await tester.pumpWidget(
        _wrap(StudioWizardScreen(preset: preset), settings),
      );
      await tester.pumpAndSettle();
      // Step 1 -> 2 -> 3 so the format radios are onstage.
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      final tiles = tester.widgetList<RadioListTile<StudioWizardPageSize>>(
        find.byType(RadioListTile<StudioWizardPageSize>),
      );
      final a3 = tiles.firstWhere(
        (t) => t.value == StudioWizardPageSize.a3Portrait,
      );
      expect(a3.groupValue, StudioWizardPageSize.a3Portrait);
    });

    testWidgets('Create is disabled until an output is picked',
        (tester) async {
      final settings = await _settings({});
      final preset = allStudioPresets.firstWhere(
        (p) => p.id == 'wall_calm',
      );
      await tester.pumpWidget(
        _wrap(StudioWizardScreen(preset: preset), settings),
      );
      await tester.pumpAndSettle();
      // Step 1 -> 2 -> 3.
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      final create = find.widgetWithText(
        FilledButton,
        'Project ဖန်တီးမယ်',
      );
      expect(create, findsOneWidget);
      expect(tester.widget<FilledButton>(create).onPressed, isNull);
      // Pick an output: Create enables.
      await tester.ensureVisible(find.text('A4 ပုံနှိပ်'));
      await tester.tap(find.text('A4 ပုံနှိပ်'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
    });

    testWidgets('Create saves the project and pops the wizard',
        (tester) async {
      final settings = await _settings({});
      final preset = allStudioPresets.firstWhere(
        (p) => p.id == 'wall_calm',
      );
      await tester.pumpWidget(
        _wrap(StudioWizardScreen(preset: preset), settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('A4 ပုံနှိပ်'));
      await tester.tap(find.text('A4 ပုံနှိပ်'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Project ဖန်တီးမယ်'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StudioWizardScreen), findsNothing);
      final saved = await const StudioProjectService().loadAll();
      expect(saved.length, 1);
      expect(saved.first.presetId, 'wall_calm');
      expect(saved.first.output, StudioOutputFormat.a4Print);
      expect(saved.first.pageSize, StudioWizardPageSize.a3Portrait);
    });

    testWidgets('wizard state survives step navigation', (tester) async {
      _tallSurface(tester);
      final settings = await _settings({});
      final preset = allStudioPresets.firstWhere(
        (p) => p.id == 'wall_calm',
      );
      await tester.pumpWidget(
        _wrap(StudioWizardScreen(preset: preset), settings),
      );
      await tester.pumpAndSettle();
      // Step 1: pick the English language chip.
      await tester.ensureVisible(find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      // Forward to step 2, then back to step 1.
      await tester.tap(find.text('ရှေ့သို့'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('နောက်သို့'));
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'English'),
      );
      expect(chip.selected, isTrue);
    });

    testWidgets('wizard step header shows all three steps', (tester) async {
      final settings = await _settings({});
      final preset = allStudioPresets.firstWhere(
        (p) => p.id == 'wall_calm',
      );
      await tester.pumpWidget(
        _wrap(StudioWizardScreen(preset: preset), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('ပြက္ခဒိန်'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('ပုံစံ'), findsOneWidget);
    });
  });

  group('Studio gallery', () {
    testWidgets('gallery shows 23 presets with a count badge',
        (tester) async {
      final settings = await _settings({});
      await tester.pumpWidget(
        _wrap(const StudioGalleryScreen(), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('Preset ရွေးပါ'), findsOneWidget);
      expect(find.text('23'), findsOneWidget);
    });
  });

  group('preset art (redrawn in v1.4.0)', () {
    test('every preset has art and every art kind is used at least once',
        () {
      for (final preset in allStudioPresets) {
        expect(preset.art, isA<PresetArtKind>());
      }
      final used = allStudioPresets.map((p) => p.art).toSet();
      for (final kind in PresetArtKind.values) {
        expect(used.contains(kind), isTrue, reason: '$kind unused');
      }
    });

    test('art + palette combos are distinct per preset', () {
      final combos = allStudioPresets
          .map(
            (p) =>
                '${p.art}|${p.primaryColor}|${p.accentColor}|${p.backgroundColor}',
          )
          .toSet();
      expect(combos.length, allStudioPresets.length);
    });

    test('pages and size displays are sane', () {
      for (final preset in allStudioPresets) {
        expect(preset.pages, isIn(<int>[1, 12]));
        expect(preset.sizeDisplayMy, isNotEmpty);
        expect(preset.sizeDisplayEn, isNotEmpty);
      }
      expect(
        allStudioPresets
            .where((p) => p.size == StudioPresetSize.social)
            .every((p) => p.pages == 1),
        isTrue,
      );
      expect(
        allStudioPresets
            .where((p) => p.size == StudioPresetSize.wall)
            .every((p) => p.pages == 12),
        isTrue,
      );
    });
  });

  group('Studio project persistence', () {
    test('project JSON round-trips', () {
      final project = _sampleProject();
      final restored = StudioProject.fromJson(
        jsonDecode(jsonEncode(project.toJson())) as Map<String, dynamic>,
      );
      expect(restored.id, project.id);
      expect(restored.presetId, project.presetId);
      expect(restored.span, project.span);
      expect(restored.year, project.year);
      expect(restored.startMonth, project.startMonth);
      expect(restored.weekStart, project.weekStart);
      expect(restored.language, project.language);
      expect(restored.showMoonPhases, project.showMoonPhases);
      expect(restored.themeId, project.themeId);
      expect(restored.headingFont, project.headingFont);
      expect(restored.bodyFont, project.bodyFont);
      expect(restored.pageSize, project.pageSize);
      expect(restored.bleed, project.bleed);
      expect(restored.safeMargin, project.safeMargin);
      expect(restored.output, project.output);
      expect(restored.displayNameMy, project.displayNameMy);
    });

    test('service save / load / delete', () async {
      SharedPreferences.setMockInitialValues({});
      const service = StudioProjectService();
      expect(await service.loadAll(), isEmpty);
      final project = _sampleProject();
      await service.save(project);
      var loaded = await service.loadAll();
      expect(loaded.length, 1);
      expect(loaded.first.id, project.id);
      // Saving again replaces instead of duplicating.
      await service.save(project);
      loaded = await service.loadAll();
      expect(loaded.length, 1);
      await service.delete(project.id);
      expect(await service.loadAll(), isEmpty);
    });

    test('wizard page size follows the preset size', () {
      expect(
        wizardPageSizeForPreset(StudioPresetSize.wall),
        StudioWizardPageSize.a3Portrait,
      );
      expect(
        wizardPageSizeForPreset(StudioPresetSize.desk),
        StudioWizardPageSize.a4Landscape,
      );
      expect(
        wizardPageSizeForPreset(StudioPresetSize.social),
        StudioWizardPageSize.square,
      );
      expect(
        wizardPageSizeForPreset(StudioPresetSize.story),
        StudioWizardPageSize.story,
      );
      expect(
        wizardPageSizeForPreset(StudioPresetSize.annual),
        StudioWizardPageSize.a4Landscape,
      );
    });
  });

  group('settings screen still routes', () {
    testWidgets('Calendar Studio row opens the Studio shell',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings({});
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Calendar Studio'));
      await tester.pumpAndSettle();
      expect(find.byType(StudioScreen), findsOneWidget);
    });
  });
}
