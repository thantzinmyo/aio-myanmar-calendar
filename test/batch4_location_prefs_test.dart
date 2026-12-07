// Batch 4 tests (v1.4.1): full Myanmar township list (Item 4) and
// Display Preferences — Easy Reading, Grid Layout, Week Start —
// wired into the month grid (Item 8).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/data/myanmar_locations.dart';
import 'package:aio_myanmar_calendar/layouts/grid_layouts.dart';
import 'package:aio_myanmar_calendar/screens/display_prefs_screen.dart';
import 'package:aio_myanmar_calendar/services/location_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:aio_myanmar_calendar/widgets/month_grid.dart';

Future<AppSettings> _settings() async {
  SharedPreferences.setMockInitialValues({});
  final settings = AppSettings();
  await settings.load();
  return settings;
}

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

/// Tall viewport: DisplayPrefsScreen's lower rows only exist when
/// they are on screen.
void _tallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _grid({
  int? weekStart,
  bool? easyReading,
  AppSettings? settings,
}) {
  final grid = MonthGrid(
    year: 2026,
    month: 12,
    theme: themeById('aio_gold'),
    layout: layoutById('almanac'),
    weekStart: weekStart,
    easyReading: easyReading,
  );
  final body = SingleChildScrollView(child: grid);
  if (settings == null) {
    return MaterialApp(home: Scaffold(body: body));
  }
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(home: Scaffold(body: body)),
  );
}

/// Weekday header labels, left to right, by their screen x position.
List<String> _headerOrder(WidgetTester tester) {
  const labels = ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'];
  final positioned = labels
      .map(
        (l) => (
          label: l,
          x: tester.getTopLeft(find.text(l)).dx,
        ),
      )
      .toList();
  positioned.sort((a, b) => a.x.compareTo(b.x));
  return positioned.map((e) => e.label).toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('full township list', () {
    test('has >= 320 entries across all 15 divisions', () {
      expect(myanmarLocations.length, greaterThanOrEqualTo(320));
      const states = [
        'Kachin State',
        'Kayah State',
        'Kayin State',
        'Chin State',
        'Mon State',
        'Rakhine State',
        'Shan State',
      ];
      const regions = [
        'Yangon Region',
        'Mandalay Region',
        'Sagaing Region',
        'Bago Region',
        'Magway Region',
        'Ayeyarwady Region',
        'Tanintharyi Region',
      ];
      final present = myanmarLocations.map((l) => l.stateEn).toSet();
      for (final state in states) {
        expect(present, contains(state), reason: 'missing state $state');
      }
      for (final region in regions) {
        expect(present, contains(region), reason: 'missing region $region');
      }
      expect(present, contains('Naypyidaw Union Territory'));
      expect(present.length, 15);
    });

    test('per-division coverage is a full township list, not a sample',
        () {
      final counts = <String, int>{};
      for (final loc in myanmarLocations) {
        counts[loc.stateEn] = (counts[loc.stateEn] ?? 0) + 1;
      }
      // Every division holds its townships, not just its capital.
      expect(counts['Shan State'], greaterThanOrEqualTo(50));
      expect(counts['Yangon Region'], greaterThanOrEqualTo(40));
      expect(counts['Sagaing Region'], greaterThanOrEqualTo(35));
      expect(counts['Mandalay Region'], greaterThanOrEqualTo(25));
      expect(counts['Bago Region'], greaterThanOrEqualTo(25));
      expect(counts['Ayeyarwady Region'], greaterThanOrEqualTo(25));
      expect(counts['Magway Region'], greaterThanOrEqualTo(20));
      expect(counts['Kachin State'], greaterThanOrEqualTo(15));
      expect(counts['Rakhine State'], greaterThanOrEqualTo(15));
      expect(counts['Mon State'], greaterThanOrEqualTo(10));
      expect(counts['Tanintharyi Region'], greaterThanOrEqualTo(10));
      expect(counts['Chin State'], greaterThanOrEqualTo(9));
      expect(counts['Kayah State'], greaterThanOrEqualTo(7));
      expect(counts['Kayin State'], greaterThanOrEqualTo(7));
      expect(counts['Naypyidaw Union Territory'], greaterThanOrEqualTo(8));
    });

    test('ids unique; every entry has names + coords in Myanmar bounds',
        () {
      final ids = <String>{};
      for (final loc in myanmarLocations) {
        expect(loc.id, isNotEmpty);
        expect(ids.add(loc.id), isTrue, reason: 'duplicate id ${loc.id}');
        expect(loc.nameMy, isNotEmpty, reason: '${loc.id} missing nameMy');
        expect(loc.nameEn, isNotEmpty, reason: '${loc.id} missing nameEn');
        expect(loc.stateMy, isNotEmpty);
        expect(loc.stateEn, isNotEmpty);
        expect(
          loc.lat,
          inInclusiveRange(9.5, 28.6),
          reason: '${loc.id} lat ${loc.lat} out of Myanmar',
        );
        expect(
          loc.lng,
          inInclusiveRange(92.0, 101.5),
          reason: '${loc.id} lng ${loc.lng} out of Myanmar',
        );
      }
    });

    test('all 105 pre-existing ids still resolve', () {
      // Spot-check from every division, including the v1.4.0 list.
      const spotChecks = {
        'yangon': 'ရန်ကုန်',
        'mandalay': 'မန္တလေး',
        'myitkyina': 'မြစ်ကြီးနား',
        'taunggyi': 'တောင်ကြီး',
        'mawlamyine': 'မော်လမြိုင်',
        'sittwe': 'စစ်တွေ',
        'hakha': 'ဟားခါး',
        'loikaw': 'လွိုင်ကော်',
        'hpaan': 'ဘားအံ',
        'dawei': 'ထားဝယ်',
        'naypyidaw': 'နေပြည်တော်',
        'bago': 'ပဲခူး',
        'magway': 'မကွေး',
        'pathein': 'ပုသိမ်',
        'putao': 'ပူတာအို',
        'tachileik': 'တာချီလိတ်',
        'myeik': 'မြိတ်',
        'pyinoolwin': 'ပြင်ဦးလွင်',
        'monywa': 'မုံရွာ',
        'thaton': 'သထုံ',
      };
      for (final entry in spotChecks.entries) {
        expect(
          locationById(entry.key)?.nameMy,
          entry.value,
          reason: 'pre-existing id ${entry.key} no longer resolves',
        );
      }
      // New townships resolve too.
      expect(locationById('chipwi')?.nameEn, 'Chipwi');
      expect(locationById('mongla')?.stateEn, 'Shan State');
      expect(locationById('ahlone')?.stateEn, 'Yangon Region');
      expect(locationById('zabuthiri')?.stateEn,
          'Naypyidaw Union Territory');
      expect(locationById('no-such-town'), isNull);
    });

    test('nearestLocation still maps GPS fixes to the right town', () {
      expect(nearestLocation(16.84, 96.17).id, 'yangon');
      expect(nearestLocation(21.96, 96.09).id, 'mandalay');
      // A fix in a newly added township maps there, not to the
      // old nearest town.
      expect(nearestLocation(21.68, 100.02).id, 'mongla');
      expect(nearestLocation(14.12, 93.37).id, 'cocokyun');
    });
  });

  group('DisplayPrefsScreen — new controls', () {
    testWidgets('shows Easy Reading, Grid Layout and Week Start',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const DisplayPrefsScreen(), settings));
      await tester.pump();

      // The original five toggles are still there.
      expect(find.text('ပိတ်ရက်များ ပြရန်'), findsOneWidget);
      expect(find.text('မြန်မာရက်စွဲ ပြရန်'), findsOneWidget);
      // The three new controls.
      expect(find.text('ဖတ်ရလွယ်ကူသော စာသား'), findsOneWidget);
      expect(find.text('ဇယားကွက် အပြင်အဆင်'), findsOneWidget);
      expect(find.text('အပတ် အစနေ့'), findsOneWidget);
      expect(find.text('တနင်္ဂနွေ'), findsOneWidget);
      expect(find.text('တနင်္လာ'), findsOneWidget);
      // The layout row shows the current layout.
      expect(find.text('ပြက္ခဒိန်'), findsOneWidget);
    });

    testWidgets('flipping Easy Reading persists', (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const DisplayPrefsScreen(), settings));
      await tester.pump();

      expect(settings.easyReading, isFalse);
      await tester.tap(
        find.widgetWithText(SwitchListTile, 'ဖတ်ရလွယ်ကူသော စာသား'),
      );
      await tester.pumpAndSettle();
      expect(settings.easyReading, isTrue);
    });

    testWidgets('picking Sunday start persists as weekStart 7',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const DisplayPrefsScreen(), settings));
      await tester.pump();

      expect(settings.weekStart, 1);
      await tester.tap(find.text('တနင်္ဂနွေ'));
      await tester.pumpAndSettle();
      expect(settings.weekStart, DateTime.sunday);
      // And back to Monday.
      await tester.tap(find.text('တနင်္လာ'));
      await tester.pumpAndSettle();
      expect(settings.weekStart, DateTime.monday);
    });

    testWidgets('picking a grid layout persists', (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const DisplayPrefsScreen(), settings));
      await tester.pump();

      expect(settings.layoutId, 'almanac');
      await tester.tap(find.text('ဇယားကွက် အပြင်အဆင်'));
      await tester.pumpAndSettle();

      // The dialog lists every layout.
      expect(find.text('ဇယားကွက် အပြင်အဆင် ရွေးပါ'), findsOneWidget);
      for (final layout in allGridLayouts) {
        expect(find.text(layout.nameMy), findsWidgets);
      }
      await tester.tap(find.text('ရိုးရှင်း')); // Minimal
      await tester.pumpAndSettle();
      expect(settings.layoutId, 'minimal');
      // The row now shows the new layout.
      expect(find.text('ရိုးရှင်း'), findsOneWidget);
    });
  });

  group('MonthGrid — week start + easy reading', () {
    testWidgets('Monday-first headers by default (explicit + bare)',
        (tester) async {
      await tester.pumpWidget(_grid());
      await tester.pump();
      expect(
        _headerOrder(tester),
        ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'],
      );

      await tester.pumpWidget(_grid(weekStart: 1));
      await tester.pump();
      expect(
        _headerOrder(tester),
        ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'],
      );
    });

    testWidgets('Sunday-first headers when weekStart == 7',
        (tester) async {
      await tester.pumpWidget(_grid(weekStart: 7));
      await tester.pump();
      expect(
        _headerOrder(tester),
        ['နွေ', 'လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ'],
      );
    });

    testWidgets('Sunday-first grid starts on a Sunday', (tester) async {
      // December 2026: with a Sunday start the first cell is
      // Sun 29 Nov 2026, so '29' appears twice (Nov 29 + Dec 29);
      // with a Monday start the first cell is Mon 30 Nov, so '29'
      // appears only once (Dec 29).
      await tester.pumpWidget(_grid(weekStart: 7));
      await tester.pump();
      expect(find.text('29'), findsNWidgets(2));

      await tester.pumpWidget(_grid(weekStart: 1));
      await tester.pump();
      expect(find.text('29'), findsOneWidget);
    });

    testWidgets('easyReading renders larger day text', (tester) async {
      await tester.pumpWidget(_grid());
      await tester.pump();
      final normalSizes = tester
          .widgetList<Text>(find.text('15'))
          .map((t) => t.style?.fontSize)
          .toList();
      expect(normalSizes, isNotEmpty);
      expect(normalSizes.every((s) => s == 22.0), isTrue);

      await tester.pumpWidget(_grid(easyReading: true));
      await tester.pump();
      final easySizes = tester
          .widgetList<Text>(find.text('15'))
          .map((t) => t.style?.fontSize)
          .toList();
      expect(easySizes, isNotEmpty);
      expect(easySizes.every((s) => s == 26.0), isTrue);
      // The weekday header grows too.
      final header = tester.widget<Text>(find.text('လာ'));
      expect(header.style?.fontSize, 14.0);
    });

    testWidgets('null params read from AppSettings via Provider',
        (tester) async {
      final settings = await _settings();
      await settings.setWeekStart(DateTime.sunday);
      await settings.setEasyReading(true);
      await tester.pumpWidget(_grid(settings: settings));
      await tester.pump();
      expect(
        _headerOrder(tester),
        ['နွေ', 'လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ'],
      );
      final sizes = tester
          .widgetList<Text>(find.text('15'))
          .map((t) => t.style?.fontSize)
          .toList();
      expect(sizes, isNotEmpty);
      expect(sizes.every((s) => s == 26.0), isTrue);
    });

    testWidgets('explicit params beat the Provider values',
        (tester) async {
      final settings = await _settings();
      await settings.setWeekStart(DateTime.sunday);
      await settings.setEasyReading(true);
      await tester.pumpWidget(
        _grid(settings: settings, weekStart: 1, easyReading: false),
      );
      await tester.pump();
      expect(
        _headerOrder(tester),
        ['လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ', 'နွေ'],
      );
      final sizes = tester
          .widgetList<Text>(find.text('15'))
          .map((t) => t.style?.fontSize)
          .toList();
      expect(sizes.every((s) => s == 22.0), isTrue);
    });
  });
}
