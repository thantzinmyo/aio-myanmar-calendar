// Location picker tests (v1.3.0): the Settings Location row opens
// its own LocationScreen (not CalendarConfigScreen), the town list
// covers all of Myanmar, nearest-town mapping works, and a denied
// GPS permission never throws — the screen stays usable for manual
// picking.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/data/myanmar_locations.dart';
import 'package:aio_myanmar_calendar/screens/location_screen.dart';
import 'package:aio_myanmar_calendar/screens/settings_screen.dart';
import 'package:aio_myanmar_calendar/services/location_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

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

Future<AppSettings> _settings() async {
  SharedPreferences.setMockInitialValues({});
  final settings = AppSettings();
  await settings.load();
  return settings;
}

/// Tall viewport: both screens build long lazy lists, so the rows
/// under test only exist when they are on screen. 30,000px fits the
/// full 334-town list (Batch 4); 10,000px only covered the old
/// 105-town list and left Mandalay below the fold.
void _tallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 30000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('town list coverage', () {
    test('covers all 7 states + 7 regions + Naypyidaw', () {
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
      // Comprehensive, not just the two big cities.
      expect(myanmarLocations.length, greaterThanOrEqualTo(85));
    });

    test('every town has valid coords inside Myanmar and a unique id',
        () {
      final ids = <String>{};
      for (final loc in myanmarLocations) {
        expect(loc.id, isNotEmpty);
        expect(ids.add(loc.id), isTrue, reason: 'duplicate id ${loc.id}');
        expect(loc.nameMy, isNotEmpty);
        expect(loc.nameEn, isNotEmpty);
        expect(loc.stateMy, isNotEmpty);
        expect(loc.stateEn, isNotEmpty);
        expect(
          loc.lat,
          inInclusiveRange(9.5, 28.5),
          reason: '${loc.id} lat ${loc.lat} out of Myanmar',
        );
        expect(
          loc.lng,
          inInclusiveRange(92.0, 101.2),
          reason: '${loc.id} lng ${loc.lng} out of Myanmar',
        );
      }
      expect(locationById('yangon')?.nameMy, 'ရန်ကုန်');
      expect(locationById('no-such-town'), isNull);
    });
  });

  group('nearest town', () {
    test('Yangon coords map to yangon', () {
      expect(nearestLocation(16.84, 96.17).id, 'yangon');
    });

    test('Mandalay coords map to mandalay', () {
      expect(nearestLocation(21.96, 96.09).id, 'mandalay');
    });

    test('Myitkyina coords map to myitkyina', () {
      expect(nearestLocation(25.38, 97.40).id, 'myitkyina');
    });

    test('a fix just outside a town maps to that town', () {
      // Just north-east of Bago town — far closer to Bago than to
      // Yangon or Thanlyin.
      expect(nearestLocation(17.30, 96.45).id, 'bago');
    });
  });

  group('detect flow (fake provider — no GPS)', () {
    test('granted permission + Yangon fix finds yangon', () async {
      final result = await LocationDetector(
        provider: FakeLocationProvider(position: (16.84, 96.17)),
      ).detect();
      expect(result, isA<LocationFound>());
      expect((result as LocationFound).location.id, 'yangon');
      expect(result.distanceKm, lessThan(1));
    });

    test('permission denied stays denied (no throw)', () async {
      final result = await LocationDetector(
        provider: FakeLocationProvider(
          permission: LocationPermissionState.denied,
          requestResult: LocationPermissionState.denied,
        ),
      ).detect();
      expect(result, isA<LocationPermissionDenied>());
    });

    test('permission denied forever reports forever (no throw)', () async {
      final result = await LocationDetector(
        provider: FakeLocationProvider(
          permission: LocationPermissionState.deniedForever,
        ),
      ).detect();
      expect(result, isA<LocationPermissionDeniedForever>());
    });

    test('GPS switched off reports service disabled (no throw)', () async {
      final result = await LocationDetector(
        provider: FakeLocationProvider(serviceEnabled: false),
      ).detect();
      expect(result, isA<LocationServiceDisabled>());
    });

    test('a failing GPS fix reports an error (no throw)', () async {
      final result = await LocationDetector(
        provider: FakeLocationProvider(throwOnPosition: true),
      ).detect();
      expect(result, isA<LocationDetectError>());
    });
  });

  group('Settings → Location navigation', () {
    testWidgets('the Location row opens LocationScreen, NOT CalendarConfigScreen',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();

      // The row shows the current town + timezone.
      expect(find.text('ရန်ကုန် | ရန်ကုန်တိုင်းဒေသကြီး (UTC+6:30)'),
          findsOneWidget);

      await tester.tap(find.text('တည်နေရာ'));
      await tester.pumpAndSettle();

      // The picker's own screen: AppBar + GPS button + search box.
      expect(find.text('တည်နေရာ ရွေးပါ'), findsOneWidget);
      expect(find.text('GPS နဲ့ အလိုအလျောက် ရှာပါ'), findsOneWidget);
      expect(find.text('မြို့နာမည် ရှာပါ…'), findsOneWidget);
      // CalendarConfigScreen's timezone card must NOT be here — that
      // was the bug (the row used to open the config screen).
      expect(find.text('မြန်မာ စံတော်ချိန် — UTC+6:30'), findsNothing);
    });

    testWidgets('picking a town saves it and the Settings row updates',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(_wrap(const SettingsScreen(), settings));
      await tester.pump();

      await tester.tap(find.text('တည်နေရာ'));
      await tester.pumpAndSettle();

      // Search narrows the list to Mandalay, then tap its row.
      // (find.text would also match the search box's own text, so
      // the row is found as a ListTile.)
      await tester.enterText(find.byType(TextField), 'မန္တလေး');
      await tester.pump();
      expect(find.widgetWithText(ListTile, 'မန္တလေး'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'မန္တလေး'));
      await tester.pumpAndSettle();

      // Back on Settings, with the new town in the row.
      expect(settings.locationId, 'mandalay');
      expect(find.text('တည်နေရာ ရွေးပါ'), findsNothing);
      expect(
        find.text('မန္တလေး | မန္တလေးတိုင်းဒေသကြီး (UTC+6:30)'),
        findsOneWidget,
      );
    });
  });

  group('LocationScreen with a denied fake provider', () {
    testWidgets(
        'auto-detect explains the denial and the screen stays usable',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(
        _wrap(
          LocationScreen(
            locationProvider: FakeLocationProvider(
              permission: LocationPermissionState.denied,
              requestResult: LocationPermissionState.denied,
            ),
          ),
          settings,
        ),
      );
      await tester.pump();

      await tester.tap(find.text('GPS နဲ့ အလိုအလျောက် ရှာပါ'));
      await tester.pumpAndSettle();

      // A Burmese explanation, not a crash — and nothing was picked.
      expect(find.textContaining('ခွင့်ပြုချက် မပေးထားပါ'), findsOneWidget);
      expect(settings.locationId, 'yangon');
      // Still on the picker, manual list intact.
      expect(find.text('တည်နေရာ ရွေးပါ'), findsOneWidget);
      expect(find.text('ရန်ကုန်'), findsWidgets);
      expect(find.text('မန္တလေး'), findsWidgets);
    });

    testWidgets('auto-detect success picks the nearest town and pops',
        (tester) async {
      final settings = await _settings();
      _tallViewport(tester);
      await tester.pumpWidget(
        _wrap(
          LocationScreen(
            locationProvider: FakeLocationProvider(
              position: (21.96, 96.09),
            ),
          ),
          settings,
        ),
      );
      await tester.pump();

      await tester.tap(find.text('GPS နဲ့ အလိုအလျောက် ရှာပါ'));
      await tester.pumpAndSettle();

      expect(settings.locationId, 'mandalay');
      expect(find.text('တည်နေရာ ရွေးပါ'), findsNothing);
    });
  });
}
