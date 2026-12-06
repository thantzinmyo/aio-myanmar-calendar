// Tests for the mmcalendar gap features (2026-12-07): Year view,
// Buddhist Lent, People, long weekends, holidays in search, display
// preferences, meditation timer, privacy screen.
import 'package:aio_myanmar_calendar/data/holidays.dart';
import 'package:aio_myanmar_calendar/screens/display_prefs_screen.dart';
import 'package:aio_myanmar_calendar/screens/meditation_screen.dart';
import 'package:aio_myanmar_calendar/screens/views_screen.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/people_service.dart';
import 'package:aio_myanmar_calendar/services/search_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Buddhist Lent', () {
    test('lentPeriod(2026) spans Waso to Thadingyut full moons', () {
      final lent = lentPeriod(2026);
      final start = CalendarService.dayFor(lent.start);
      final end = CalendarService.dayFor(lent.end);
      expect(start.moonPhase, 'full');
      expect(start.myanmarMonth, 4, reason: 'Waso is Myanmar month 4');
      expect(end.moonPhase, 'full');
      expect(end.myanmarMonth, 7, reason: 'Thadingyut is Myanmar month 7');
      expect(lent.start.isBefore(lent.end), isTrue);
      expect(lent.sabbaths, isNotEmpty);
      for (final s in lent.sabbaths) {
        expect(s.isAfter(lent.start) || s.isAtSameMomentAs(lent.start),
            isTrue);
        expect(s.isBefore(lent.end) || s.isAtSameMomentAs(lent.end),
            isTrue);
        expect(CalendarService.dayFor(s).isSabbath, isTrue);
      }
      expect(lent.fullMoons.first, lent.start);
      expect(lent.fullMoons.last, lent.end);
      expect(lent.fullMoons.length, 4, reason: 'Waso..Thadingyut = 4 months');
    });
  });

  group('Long weekends', () {
    test('longWeekends(2026): every entry is 3+ days with a holiday', () {
      final weekends = longWeekends(2026);
      expect(weekends, isNotEmpty);
      for (final w in weekends) {
        expect(w.days, greaterThanOrEqualTo(3));
        expect(w.holidays, isNotEmpty);
        // Every day in the run is a weekend day or a holiday.
        var d = w.start;
        while (!d.isAfter(w.end)) {
          final isOff = d.weekday == DateTime.saturday ||
              d.weekday == DateTime.sunday ||
              holidaysOnWestern(d).isNotEmpty;
          expect(isOff, isTrue, reason: '$d is not a day off');
          d = d.add(const Duration(days: 1));
        }
      }
    });

    test('Christmas 2026 joins the Natdaw full moon into a 4-day weekend',
        () {
      final weekends = longWeekends(2026);
      // 24 Dec 2026 (Thu) is the Full Moon Day of Natdaw, 25 Dec (Fri)
      // is Christmas Day, then Sat + Sun.
      final christmas = weekends.firstWhere(
        (w) => w.start == DateTime(2026, 12, 24),
      );
      expect(christmas.days, 4);
      expect(christmas.end, DateTime(2026, 12, 27));
      expect(
        christmas.holidays.map((h) => h.nameEn),
        containsAll(['Full Moon Day of Natdaw', 'Christmas Day']),
      );
    });
  });

  group('People', () {
    test('ageOn counts whole years, Feb 29 birthdays on Feb 28', () {
      final p = Person(
        id: '1',
        name: 'A',
        birthDate: DateTime(2000, 6, 15),
      );
      expect(p.ageOn(DateTime(2026, 6, 14)), 25);
      expect(p.ageOn(DateTime(2026, 6, 15)), 26);
      final leap = Person(
        id: '2',
        name: 'B',
        birthDate: DateTime(2000, 2, 29),
      );
      expect(leap.ageOn(DateTime(2026, 2, 27)), 25);
      expect(leap.ageOn(DateTime(2026, 2, 28)), 26);
    });

    test('nextBirthdayFrom rolls to next year once passed', () {
      final p = Person(
        id: '1',
        name: 'A',
        birthDate: DateTime(2000, 6, 15),
      );
      expect(p.nextBirthdayFrom(DateTime(2026, 6, 10)), DateTime(2026, 6, 15));
      expect(p.nextBirthdayFrom(DateTime(2026, 6, 16)), DateTime(2027, 6, 15));
      expect(p.daysUntilBirthday(DateTime(2026, 6, 10)), 5);
      expect(p.daysUntilBirthday(DateTime(2026, 6, 15)), 0);
    });

    test('burmeseWeekdayName matches the birth weekday', () {
      // 2000-06-15 was a Thursday.
      expect(burmeseWeekdayName(DateTime(2000, 6, 15)), 'ကြာသပတေး');
      expect(burmeseWeekdayName(DateTime(2026, 12, 7)), 'တနင်္လာ');
    });

    test('add/loadAll/delete round-trips through SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      const service = PeopleService();
      await service.add(
        Person(id: '1', name: 'A', birthDate: DateTime(2000, 6, 15)),
      );
      await service.add(
        Person(id: '2', name: 'B', birthDate: DateTime(1995, 1, 4)),
      );
      var all = await service.loadAll();
      expect(all.map((p) => p.name).toSet(), {'A', 'B'});
      await service.delete('1');
      all = await service.loadAll();
      expect(all.map((p) => p.name).toList(), ['B']);
    });
  });

  group('Display preferences', () {
    test('fresh settings show everything', () {
      final settings = AppSettings();
      expect(settings.showHolidays, isTrue);
      expect(settings.showSabbath, isTrue);
      expect(settings.showAstrology, isTrue);
      expect(settings.showWesternDates, isTrue);
      expect(settings.showMyanmarDates, isTrue);
    });

    test('setShowHolidays persists across a reload', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final settings = AppSettings();
      await settings.load();
      await settings.setShowHolidays(false);
      await settings.setShowAstrology(false);
      final reloaded = AppSettings();
      await reloaded.load();
      expect(reloaded.showHolidays, isFalse);
      expect(reloaded.showAstrology, isFalse);
      expect(reloaded.showSabbath, isTrue);
      await settings.resetAll();
      final reset = AppSettings();
      await reset.load();
      expect(reset.showHolidays, isTrue);
      expect(reset.showAstrology, isTrue);
    });
  });

  group('Holidays in search', () {
    test('Burmese query finds Christmas Day', () {
      final results = matchSearch(
        events: const [],
        notes: const [],
        merits: const [],
        holidays: allHolidays,
        now: DateTime(2026, 1, 1),
        query: 'ခရစ္စမတ်',
      );
      expect(results.length, 1);
      expect(results.first.type, SearchResultType.holiday);
      expect(results.first.title, 'ခရစ္စမတ်နေ့');
      expect(results.first.date, DateTime(2026, 12, 25));
    });

    test('English query is case-insensitive', () {
      final results = matchSearch(
        events: const [],
        notes: const [],
        merits: const [],
        holidays: allHolidays,
        now: DateTime(2026, 1, 1),
        query: 'independence',
      );
      expect(results.length, 1);
      expect(results.first.type, SearchResultType.holiday);
      expect(results.first.date, DateTime(2026, 1, 4));
    });

    test('variable-date holidays never produce a result', () {
      final results = matchSearch(
        events: const [],
        notes: const [],
        merits: const [],
        holidays: allHolidays,
        now: DateTime(2026, 1, 1),
        query: 'Eid',
      );
      expect(
        results.where((r) => r.type == SearchResultType.holiday),
        isEmpty,
      );
    });
  });

  group('Year view', () {
    testWidgets('shows all 12 months with holiday counts', (tester) async {
      final settings = AppSettings()
        ..themeId = 'aio_gold'
        ..appLanguage = 'my';
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            theme: toThemeData(themeById('aio_gold')),
            home: const YearViewScreen(),
          ),
        ),
      );
      await tester.pump();
      // GridView.builder only builds visible months — scroll December
      // (the 12th card) into view before asserting on it. The screen
      // has 13 Scrollables (the outer grid + 12 mini month grids), so
      // the outer one must be named explicitly.
      await tester.scrollUntilVisible(
        find.text('ဒီဇင်ဘာ'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('ဒီဇင်ဘာ'), findsOneWidget);
      expect(find.textContaining('ပိတ်ရက်'), findsWidgets);
    });
  });

  group('Meditation timer', () {
    testWidgets('shows durations and a start button', (tester) async {
      final settings = AppSettings()
        ..themeId = 'aio_gold'
        ..appLanguage = 'my';
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            theme: toThemeData(themeById('aio_gold')),
            home: const MeditationScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('10 မိနစ်'), findsOneWidget);
      expect(find.text('စတင်ရန်'), findsOneWidget);
      expect(find.text('10:00'), findsOneWidget);
    });
  });

  group('Display preferences screen', () {
    testWidgets('toggling a switch updates the setting', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final settings = AppSettings()
        ..themeId = 'aio_gold'
        ..appLanguage = 'my';
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            theme: toThemeData(themeById('aio_gold')),
            home: const DisplayPrefsScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('ပိတ်ရက်များ ပြရန်'), findsOneWidget);
      expect(find.text('နက္ခတ် ပြရန်'), findsOneWidget);
      await tester.tap(find.text('ပိတ်ရက်များ ပြရန်'));
      await tester.pump();
      expect(settings.showHolidays, isFalse);
    });
  });
}
