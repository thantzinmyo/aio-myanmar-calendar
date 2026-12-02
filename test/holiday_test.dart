import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart' hide Holiday;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/data/holidays.dart';
import 'package:aio_myanmar_calendar/screens/holidays_screen.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';

void main() {
  setUpAll(() {
    MyanmarCalendar.configure(
      language: Language.myanmar,
      timezoneOffset: 6.5,
    );
  });

  test('Independence Day is found on 2024-01-04', () {
    final List<Holiday> found = holidaysOnWestern(DateTime(2024, 1, 4));
    expect(
      found.any((Holiday h) => h.id == 'independence-day'),
      isTrue,
    );
    expect(
      found.firstWhere((Holiday h) => h.id == 'independence-day').nameEn,
      'Independence Day',
    );
    expect(isPublicHoliday(DateTime(2024, 1, 4)), isTrue);
  });

  test('Thingyan / Myanmar New Year is found on 2026-04-17', () {
    final List<Holiday> found = holidaysOnWestern(DateTime(2026, 4, 17));
    expect(
      found.any((Holiday h) => h.id == 'myanmar-new-year'),
      isTrue,
    );
    expect(isPublicHoliday(DateTime(2026, 4, 17)), isTrue);
    // The Thingyan days immediately before it are public too.
    expect(isPublicHoliday(DateTime(2026, 4, 13)), isTrue);
    expect(isPublicHoliday(DateTime(2026, 4, 16)), isTrue);
  });

  test('a non-holiday date returns an empty list', () {
    // 2024-01-09 is a plain Tuesday: no western fixed holiday and no
    // Myanmar fixed holiday (Myanmar 1385 Natdaw, waning 13).
    expect(holidaysOnWestern(DateTime(2024, 1, 9)), isEmpty);
    expect(isPublicHoliday(DateTime(2024, 1, 9)), isFalse);
  });

  test('Myanmar-date lookup finds the Kasone full moon', () {
    final List<Holiday> found = holidaysOnMyanmar(2, 15);
    expect(
      found.any((Holiday h) => h.id == 'full-moon-kasone'),
      isTrue,
    );
  });

  test('holidaysInMonth lists Independence Day in January 2024', () {
    final List<Holiday> found = holidaysInMonth(2024, 1);
    expect(
      found.any((Holiday h) => h.id == 'independence-day'),
      isTrue,
    );
  });

  test('upcomingHolidays finds Independence Day from 2024-01-01', () {
    final List<Holiday> found =
        upcomingHolidays(DateTime(2024, 1, 1), 7);
    expect(
      found.any((Holiday h) => h.id == 'independence-day'),
      isTrue,
    );
    expect(upcomingHolidays(DateTime(2024, 1, 1), 0), isEmpty);
  });

  test('variable-date holidays have no next occurrence (never a fake date)', () {
    final now = DateTime(2026, 12, 2);
    for (final id in [
      'eid-al-fitr',
      'eid-al-adha',
      'deepavali',
      'chinese-new-year',
      'shan-new-year',
    ]) {
      final h = allHolidays.firstWhere((Holiday x) => x.id == id);
      expect(h.isVariableDate, isTrue, reason: id);
      expect(nextOccurrence(h, now), isNull, reason: id);
    }
    // Dated holidays still resolve.
    final ind = allHolidays.firstWhere((Holiday h) => h.id == 'independence-day');
    expect(nextOccurrence(ind, DateTime(2026, 12, 2)), DateTime(2027, 1, 4));
  });

  test('variable-date holidays sort after every dated holiday', () {
    final sorted = sortHolidaysByNextOccurrence(allHolidays, DateTime(2026, 12, 2));
    final firstVariable = sorted.indexWhere((Holiday h) => h.isVariableDate);
    final lastDated = sorted.lastIndexWhere((Holiday h) => !h.isVariableDate);
    expect(firstVariable, greaterThan(lastDated));
    expect(
      sorted.where((Holiday h) => h.isVariableDate).map((Holiday h) => h.id).toList(),
      ['eid-al-fitr', 'eid-al-adha', 'deepavali', 'chinese-new-year', 'shan-new-year'],
    );
  });

  testWidgets('holidays screen shows no fake date for variable holidays', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    await settings.load();
    // Tall viewport so the whole list builds at once (no scrolling:
    // scrollUntilVisible trips over duplicate transient matches).
    tester.view.physicalSize = const Size(390 * 3, 6000 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: const MaterialApp(home: HolidaysScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Inspect the Eid al-Fitr tile directly: its circle must be '—'
    // and its subtitle the "date changes yearly" line — never a date.
    // (Note: '1/1/2027' on its own is a real date — New Year Day — so
    // the check is per-tile, not a global string search.)
    final tileFinder = find.ancestor(
      of: find.text('အီးဒ်နေ့ (ရမဿွာန်ပွဲတော်)'),
      matching: find.byType(ListTile),
    );
    expect(tileFinder, findsOneWidget);
    final tile = tester.widget<ListTile>(tileFinder);
    expect((tile.subtitle as Text).data, 'ရက်စွဲ နှစ်စဉ် ပြောင်းလဲသည်');
    final avatar = tester.widget<CircleAvatar>(
      find.descendant(of: tileFinder, matching: find.byType(CircleAvatar)),
    );
    expect((avatar.child as Text).data, '—');

    // All five variable holidays carry the same subtitle.
    expect(find.text('ရက်စွဲ နှစ်စဉ် ပြောင်းလဲသည်'), findsNWidgets(5));
    expect(find.text('—'), findsNWidgets(5));
  });
}
