import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/models/day_note.dart';
import 'package:aio_myanmar_calendar/models/merit_entry.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/good_days_service.dart';
import 'package:aio_myanmar_calendar/services/merit_service.dart';
import 'package:aio_myanmar_calendar/services/notes_service.dart';
import 'package:aio_myanmar_calendar/services/notification_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/services/widget_service.dart';
import 'package:aio_myanmar_calendar/themes/app_themes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('merit diary', () {
    test('CRUD + monthly summary', () async {
      SharedPreferences.setMockInitialValues({});
      const service = MeritService();
      expect(await service.loadAll(), isEmpty);

      final entry = MeritEntry(
        id: 'm1',
        date: DateTime(2026, 12, 2),
        donationAmount: 5000,
        note: 'ဆွမ်းကပ်',
        fivePrecepts: true,
        meditationMinutes: 30,
      );
      await service.add(entry);
      var all = await service.loadAll();
      expect(all.length, 1);
      expect(all.first.note, 'ဆွမ်းကပ်');

      await service.update(entry.copyWith(donationAmount: 10000));
      all = await service.loadAll();
      expect(all.first.donationAmount, 10000);

      final summary = await service.monthlySummary(2026, 12);
      expect(summary.entries, 1);
      expect(summary.totalDonation, 10000);
      expect(summary.totalMeditationMinutes, 30);
      expect(summary.preceptDays, 1);

      await service.delete('m1');
      expect(await service.loadAll(), isEmpty);
    });
  });

  group('notes', () {
    test('CRUD + one note per day + dots', () async {
      SharedPreferences.setMockInitialValues({});
      const service = NotesService();
      expect(await service.loadAll(), isEmpty);

      await service.saveNote(DayNote(
        id: 'n1',
        date: DateTime(2026, 12, 2),
        text: 'မှတ်စု',
      ));
      var note = await service.noteFor(DateTime(2026, 12, 2));
      expect(note?.text, 'မှတ်စု');

      // Saving again for the same day replaces (one note per day).
      await service.saveNote(DayNote(
        id: 'n2',
        date: DateTime(2026, 12, 2),
        text: 'အသစ်',
      ));
      final all = await service.loadAll();
      expect(all.length, 1);
      expect(all.first.text, 'အသစ်');

      final days = await service.datesWithNotes();
      expect(days.contains(DateTime(2026, 12, 2)), isTrue);

      await service.deleteForDay(DateTime(2026, 12, 2));
      expect(await service.loadAll(), isEmpty);
    });
  });

  group('good days', () {
    test('next 30 days non-empty; all yatyaza without pyathada', () {
      final good = goodDaysInRange(DateTime(2026, 12, 2), 30);
      expect(good, isNotEmpty);
      for (final g in good) {
        expect(isGoodDay(g.day), isTrue);
        expect(g.day.pyathada.isEmpty, isTrue);
      }
      // Chronological order.
      for (var i = 1; i < good.length; i++) {
        expect(good[i].date.isAfter(good[i - 1].date), isTrue);
      }
    });

    test('a pyathada day is never a good day', () {
      // Scan 90 days for a pyathada day; if the engine marks one, it
      // must not be good. (If none appears, the scan itself is vacuous
      // but the good-days test above still covers the positive case.)
      var found = false;
      for (var i = 0; i < 90; i++) {
        final d = DateTime(2026, 12, 2).add(Duration(days: i));
        final day = CalendarService.dayFor(d);
        if (day.pyathada.isNotEmpty) {
          found = true;
          expect(isGoodDay(day), isFalse);
        }
      }
      expect(found, isTrue, reason: 'expected at least one pyathada day in 90 days');
    });
  });

  group('reminder trigger times', () {
    test('event reminder: 1 hour before', () {
      final trigger = NotificationService.reminderTrigger(
        eventStart: DateTime(2026, 12, 25, 9, 0),
        minutesBefore: 60,
      );
      expect(trigger, DateTime(2026, 12, 25, 8, 0));
    });

    test('event reminder: 1 day before', () {
      final trigger = NotificationService.reminderTrigger(
        eventStart: DateTime(2026, 12, 25, 9, 0),
        minutesBefore: 1440,
      );
      expect(trigger, DateTime(2026, 12, 24, 9, 0));
    });

    test('holiday reminder: day before at chosen time', () {
      final trigger = NotificationService.dayBeforeTrigger(
        date: DateTime(2026, 12, 25),
        hour: 7,
        minute: 0,
      );
      expect(trigger, DateTime(2026, 12, 24, 7, 0));
    });

    test('full-moon reminder: same day 07:00', () {
      final trigger = NotificationService.sameDayTrigger(
        date: DateTime(2026, 12, 4),
        hour: 7,
        minute: 0,
      );
      expect(trigger, DateTime(2026, 12, 4, 7, 0));
    });
  });

  group('AIO Gold default theme', () {
    test('fresh install defaults to AIO Gold in System mode', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      await settings.load();
      // System mode resolves Gold to the variant matching the phone;
      // tests run light, so the stored id is the light variant.
      expect(settings.themeId, 'aio_gold_light');
      expect(settings.themeMode, 'system');
      expect(allCalendarThemes.first.id, 'aio_gold');
      expect(themeById('nope').id, 'aio_gold');
      expect(themeById('aio_gold').id, 'aio_gold');
      expect(themeById('aio_gold').isGlass, isTrue);
      expect(allCalendarThemes.length, 10);
    });
  });

  group('widget data', () {
    test('updateTodayWidget saves today keys + updates 4 widgets', () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('home_widget'),
        (call) async {
          calls.add(call);
          return true;
        },
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
          const MethodChannel('home_widget'),
          null,
        );
      });
      await WidgetService.updateTodayWidget();
      bool saved(String key) => calls.any(
            (c) =>
                c.method == 'saveWidgetData' && c.arguments['id'] == key,
          );
      for (final key in WidgetService.widgetKeys.keys) {
        expect(saved(key), isTrue, reason: 'missing widget key $key');
      }
      final updates = calls.where((c) => c.method == 'updateWidget').toList();
      expect(updates.length, WidgetService.androidWidgetNames.length);
      for (final name in WidgetService.androidWidgetNames) {
        expect(
          updates.any((c) => c.arguments['android'] == name),
          isTrue,
          reason: 'missing updateWidget for $name',
        );
      }
    });
  });
}
