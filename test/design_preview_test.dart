import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/ads/promo_banner.dart';
import 'package:aio_myanmar_calendar/ads/promo_service.dart';
import 'package:aio_myanmar_calendar/data/holidays.dart';
import 'package:aio_myanmar_calendar/models/calendar_event.dart';
import 'package:aio_myanmar_calendar/models/day_note.dart';
import 'package:aio_myanmar_calendar/screens/about_screen.dart';
import 'package:aio_myanmar_calendar/screens/converter_screen.dart';
import 'package:aio_myanmar_calendar/screens/day_detail_screen.dart';
import 'package:aio_myanmar_calendar/screens/event_form_screen.dart';
import 'package:aio_myanmar_calendar/screens/events_screen.dart';
import 'package:aio_myanmar_calendar/screens/font_screen.dart';
import 'package:aio_myanmar_calendar/screens/holidays_screen.dart';
import 'package:aio_myanmar_calendar/screens/home_screen.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_editor_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_gallery_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_screen.dart';
import 'package:aio_myanmar_calendar/screens/studio_wizard_screen.dart';
import 'package:aio_myanmar_calendar/screens/theme_screen.dart';
import 'package:aio_myanmar_calendar/screens/views_screen.dart';
import 'package:aio_myanmar_calendar/screens/widgets_screen.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/studio/studio_project.dart';
import 'package:aio_myanmar_calendar/studio/studio_templates.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:aio_myanmar_calendar/widgets/day_share_card.dart';
import 'package:aio_myanmar_calendar/widgets/live_clock.dart';

/// Design preview: renders the real screens and captures golden PNGs.
/// Run with: flutter test --update-goldens test/design_preview_test.dart
/// Goldens land in test/goldens/ and are the design checkpoint for Alexander.
Future<void> _loadFonts() async {
  final regular = FontLoader('Padauk')
    ..addFont(rootBundle.load('assets/fonts/Padauk-Regular.ttf'));
  await regular.load();
  final bold = FontLoader('Padauk')
    ..addFont(rootBundle.load('assets/fonts/Padauk-Bold.ttf'));
  await bold.load();
}

Widget _wrap(Widget child, AppSettings settings) {
  final theme = settings.currentTheme;
  // Mirror lib/main.dart: the glass flag follows the app style
  // (Automatic is Material on the Android test platform, so glass
  // is off there — the goldens show the Android default look).
  final base = toThemeData(theme, glass: settings.useGlass);
  // Flutter 3.51 removed fontFamily from ThemeData.copyWith; apply via textTheme.
  // Mirror lib/main.dart: the component themes carry explicit text styles
  // (AppBar title, ListTile title/subtitle, input hint/label, chip label,
  // bottom-nav labels, snackbar) which REPLACE the ambient text style, so
  // the family must be applied to them too or those rows render as
  // tofu/Ahem in the goldens instead of Padauk.
  TextStyle? withFamily(TextStyle? s) =>
      s?.apply(fontFamily: 'Padauk');
  ThemeData withFont(ThemeData t) => t.copyWith(
        textTheme: t.textTheme.apply(fontFamily: 'Padauk'),
        primaryTextTheme: t.primaryTextTheme.apply(fontFamily: 'Padauk'),
        appBarTheme: t.appBarTheme.copyWith(
          titleTextStyle: withFamily(t.appBarTheme.titleTextStyle),
        ),
        listTileTheme: t.listTileTheme.copyWith(
          titleTextStyle: withFamily(t.listTileTheme.titleTextStyle),
          subtitleTextStyle: withFamily(t.listTileTheme.subtitleTextStyle),
        ),
        inputDecorationTheme: t.inputDecorationTheme.copyWith(
          hintStyle: withFamily(t.inputDecorationTheme.hintStyle),
          labelStyle: withFamily(t.inputDecorationTheme.labelStyle),
          floatingLabelStyle:
              withFamily(t.inputDecorationTheme.floatingLabelStyle),
        ),
        chipTheme: t.chipTheme.copyWith(
          labelStyle: withFamily(t.chipTheme.labelStyle),
        ),
        bottomNavigationBarTheme: t.bottomNavigationBarTheme.copyWith(
          selectedLabelStyle:
              withFamily(t.bottomNavigationBarTheme.selectedLabelStyle),
          unselectedLabelStyle:
              withFamily(t.bottomNavigationBarTheme.unselectedLabelStyle),
        ),
        snackBarTheme: t.snackBarTheme.copyWith(
          contentTextStyle: withFamily(t.snackBarTheme.contentTextStyle),
        ),
      );
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: withFont(base),
      darkTheme: withFont(base),
      themeMode: settings.themeMode == 'dark'
          ? ThemeMode.dark
          : settings.themeMode == 'light'
              ? ThemeMode.light
              : (theme.isDark ? ThemeMode.dark : ThemeMode.light),
      // Same global font-size scale as lib/main.dart.
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(settings.fontScale),
        ),
        child: c!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

// Fresh-install default is AIO Gold (Alexander, 2026-12-07).
Future<AppSettings> _settings({String themeId = 'aio_gold'}) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppSettings();
  await s.load();
  s.themeId = themeId;
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Freeze the Home hero live clock so goldens are deterministic.
    LiveClock.debugFrozenTime = DateTime(2026, 12, 2, 18, 13, 22);
    // Freeze "today" too, same instant: the screens read the date
    // through LiveClock.now(), so the goldens (drawn Dec 2) match
    // on any later day instead of drifting at midnight.
    LiveClock.debugFrozenNow = DateTime(2026, 12, 2, 18, 13, 22);
    await _loadFonts();
  });

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget child,
    AppSettings settings,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(child, settings));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    // Let the AppBar icon image finish its real async load/decode: fake
    // -time pumps alone never deliver it in the first test of the file
    // (the slot screenshots empty), while later tests find it cached.
    await tester.runAsync(
      () async => await Future<void>.delayed(
        const Duration(milliseconds: 300),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('design: home default (AIO Gold) with promo banner', (tester) async {
    final s = await _settings();
    await shot(
      tester,
      'home_default',
      Column(
        children: const [
          Expanded(child: HomeScreen()),
          PromoBanner(promos: fallbackPromos),
        ],
      ),
      s,
    );
  });

  testWidgets('design: home AIO Gold with promo banner', (tester) async {
    final s = await _settings(themeId: 'aio_gold');
    await shot(
      tester,
      'home_gold',
      Column(
        children: const [
          Expanded(child: HomeScreen()),
          PromoBanner(promos: fallbackPromos),
        ],
      ),
      s,
    );
  });

  testWidgets('design: home Jade theme', (tester) async {
    final s = await _settings(themeId: 'jade');
    await shot(tester, 'home_jade', const HomeScreen(), s);
  });

  testWidgets('design: home Thadingyut theme', (tester) async {
    final s = await _settings(themeId: 'thingyan');
    await shot(tester, 'home_thingyan', const HomeScreen(), s);
  });

  testWidgets('design: day details', (tester) async {
    final s = await _settings();
    await shot(
      tester,
      'day_detail',
      DayDetailScreen(date: DateTime(2026, 12, 2)),
      s,
    );
  });

  testWidgets('design: day share card', (tester) async {
    final s = await _settings();
    final date = DateTime(2026, 12, 2);
    await shot(
      tester,
      'day_share_card',
      Center(
        child: DayShareCard(
          date: date,
          day: CalendarService.dayFor(date),
          holidays: const <Holiday>[
            Holiday(
              id: 'sample-new-year',
              nameMy: 'နှစ်သစ်ကူးနေ့',
              nameEn: 'New Year Day',
              type: HolidayType.public,
              westernMonth: 12,
              westernDay: 2,
              descriptionMy: 'နှစ်သစ်ကူးပိတ်ရက်',
              descriptionEn: 'New Year holiday',
            ),
          ],
          events: <CalendarEvent>[
            CalendarEvent(
              id: 'e1',
              title: 'မိသားစု ထမင်းစားပွဲ',
              start: DateTime(2026, 12, 2, 18, 30),
            ),
          ],
          note: DayNote(
            id: 'n1',
            date: date,
            text: 'ဒီနေ့ မှတ်စု — မနက်က ဆွမ်းကပ်ခဲ့တယ်။',
          ),
        ),
      ),
      s,
    );
  });

  testWidgets('design: holidays', (tester) async {
    final s = await _settings();
    await shot(tester, 'holidays', const HolidaysScreen(), s);
  });

  testWidgets('design: converter', (tester) async {
    final s = await _settings();
    await shot(tester, 'converter', const ConverterScreen(), s);
  });

  testWidgets('design: studio', (tester) async {
    final s = await _settings();
    await shot(tester, 'studio', const StudioScreen(), s);
  });

  testWidgets('design: studio_gallery', (tester) async {
    final s = await _settings();
    await shot(tester, 'studio_gallery', const StudioGalleryScreen(), s);
  });

  testWidgets('design: studio_wizard', (tester) async {
    final s = await _settings();
    await shot(
      tester,
      'studio_wizard',
      StudioWizardScreen(preset: allStudioPresets.first),
      s,
    );
  });

  testWidgets('design: studio_editor', (tester) async {
    final s = await _settings();
    final now = DateTime(2026, 12, 2);
    final project = StudioProject(
      id: 'golden-project',
      presetId: allStudioPresets.first.id,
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
    await shot(tester, 'studio_editor', StudioEditorScreen(project: project), s);
  });

  testWidgets('design: events', (tester) async {
    final s = await _settings();
    await shot(tester, 'events', const EventsScreen(), s);
  });

  testWidgets('design: events with event', (tester) async {
    // Seed one all-day event on the frozen "today" (2 Dec 2026).
    SharedPreferences.setMockInitialValues(<String, Object>{
      'aio_calendar_events_v1': jsonEncode(<Map<String, dynamic>>[
        CalendarEvent(
          id: 'golden-1',
          title: 'မိသားစု ထမင်းစားပွဲ',
          start: DateTime(2026, 12, 2, 18, 30),
          end: DateTime(2026, 12, 2, 20, 0),
          category: EventCategory.family,
          priority: EventPriority.high,
          location: 'အိမ်',
          tags: <String>['မိသားစု'],
        ).toJson(),
      ]),
    });
    final s = AppSettings();
    await s.load();
    s.themeId = 'aio_gold'; // same theme as the other design shots
    await shot(tester, 'events_with_event', const EventsScreen(), s);
  });

  testWidgets('design: event_form', (tester) async {
    final s = await _settings();
    await shot(
      tester,
      'event_form',
      EventFormScreen(initialDate: DateTime(2026, 12, 2)),
      s,
    );
  });

  testWidgets('design: settings', (tester) async {
    final s = await _settings();
    await shot(tester, 'settings', const SettingsScreen(), s);
  });

  testWidgets('design: theme screen', (tester) async {
    final s = await _settings();
    await shot(tester, 'theme', const ThemeScreen(), s);
  });

  testWidgets('design: widgets screen', (tester) async {
    final s = await _settings();
    await shot(tester, 'widgets', const WidgetsScreen(), s);
  });

  testWidgets('design: settings font size section', (tester) async {
    final s = await _settings();
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // Batch 4: the font-size controls moved from Settings into the
    // dedicated Font screen — the golden now captures that screen.
    await tester.pumpWidget(_wrap(const FontScreen(), s));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(
      find.text('စာလုံးအရွယ်အစား'),
      300,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_font_size.png'),
    );
  });

  testWidgets('design: about', (tester) async {
    final s = await _settings();
    await shot(tester, 'about', const AboutScreen(), s);
  });

  testWidgets('design: views hub', (tester) async {
    final s = await _settings();
    await shot(tester, 'views', const ViewsScreen(), s);
  });

  test('design: theme palette sanity', () {
    // Five palettes (2026-12-07), each in a light and a dark variant.
    expect(allCalendarThemes.length, 10);
    expect(paletteIds, ['aio_gold', 'red', 'blue', 'jade', 'thingyan']);
    expect(allCalendarThemes.first.id, 'aio_gold');
    expect(themeById('aio_gold').isGlass, isTrue);
    expect(themeById('aio_gold').isDark, isTrue);
    expect(themeById('aio_gold_light').isDark, isFalse);
    expect(themeById('nope').id, 'aio_gold');
    // Legacy ids land on their palette (Ruby -> Red, Sapphire -> Blue);
    // removed palettes fall back to Gold.
    expect(paletteOf('ruby'), 'red');
    expect(paletteOf('sapphire'), 'blue');
    expect(paletteOf('soft_glass'), 'aio_gold');
    expect(resolveThemeId('red', mode: 'dark', platformDark: false),
        'red_dark');
    expect(resolveThemeId('blue', mode: 'system', platformDark: false),
        'blue_light');
    expect(resolveThemeId('aio_gold', mode: 'system', platformDark: true),
        'aio_gold');
  });
}
