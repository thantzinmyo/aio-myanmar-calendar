import 'package:flutter_test/flutter_test.dart';

import 'package:aio_myanmar_calendar/models/calendar_event.dart';

CalendarEvent _event({
  required DateTime start,
  EventRepeat repeat = EventRepeat.none,
  int repeatInterval = 1,
  List<int> weekdays = const <int>[],
  List<DateTime> extraDates = const <DateTime>[],
  List<DateTime> skippedDates = const <DateTime>[],
  DateTime? repeatUntil,
}) {
  return CalendarEvent(
    id: 'test',
    title: 'Test',
    start: start,
    repeat: repeat,
    repeatInterval: repeatInterval,
    weekdays: weekdays,
    extraDates: extraDates,
    skippedDates: skippedDates,
    repeatUntil: repeatUntil,
  );
}

List<String> _iso(List<DateTime> dates) =>
    dates.map((DateTime d) => d.toIso8601String().substring(0, 10)).toList();

void main() {
  test('daily repeat gives 3 occurrences over 3 days', () {
    final CalendarEvent event = _event(
      start: DateTime(2026, 12, 2, 9, 0),
      repeat: EventRepeat.daily,
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 4),
    );
    expect(_iso(occurrences), <String>[
      '2026-12-02',
      '2026-12-03',
      '2026-12-04',
    ]);
    expect(occurrences.first.hour, 9);
  });

  test('weekly repeat on Monday and Wednesday', () {
    // 2026-11-30 is a Monday.
    final CalendarEvent event = _event(
      start: DateTime(2026, 11, 30, 9, 0),
      repeat: EventRepeat.weekly,
      weekdays: <int>[DateTime.monday, DateTime.wednesday],
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 11, 30),
      DateTime(2026, 12, 9),
    );
    expect(_iso(occurrences), <String>[
      '2026-11-30',
      '2026-12-02',
      '2026-12-07',
      '2026-12-09',
    ]);
  });

  test('monthly repeat clamps 31 Jan to 28 Feb', () {
    final CalendarEvent event = _event(
      start: DateTime(2026, 1, 31, 9, 0),
      repeat: EventRepeat.monthly,
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 1, 31),
      DateTime(2026, 3, 31),
    );
    expect(_iso(occurrences), <String>[
      '2026-01-31',
      '2026-02-28',
      '2026-03-31',
    ]);
  });

  test('yearly repeat maps 29 Feb to 28 Feb in non-leap years', () {
    final CalendarEvent event = _event(
      start: DateTime(2024, 2, 29, 9, 0),
      repeat: EventRepeat.yearly,
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2024, 2, 29),
      DateTime(2026, 3, 1),
    );
    expect(_iso(occurrences), <String>[
      '2024-02-29',
      '2025-02-28',
      '2026-02-28',
    ]);
  });

  test('repeatUntil bounds a daily series', () {
    final CalendarEvent event = _event(
      start: DateTime(2026, 12, 2, 9, 0),
      repeat: EventRepeat.daily,
      repeatUntil: DateTime(2026, 12, 3),
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 10),
    );
    expect(_iso(occurrences), <String>['2026-12-02', '2026-12-03']);
  });

  test('skippedDates removes a single occurrence', () {
    final CalendarEvent event = _event(
      start: DateTime(2026, 12, 2, 9, 0),
      repeat: EventRepeat.daily,
      skippedDates: <DateTime>[DateTime(2026, 12, 3)],
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 4),
    );
    expect(_iso(occurrences), <String>['2026-12-02', '2026-12-04']);
    expect(event.occursOn(DateTime(2026, 12, 3)), isFalse);
    expect(event.occursOn(DateTime(2026, 12, 4)), isTrue);
  });

  test('extraDates adds a one-off occurrence to a non-repeating event', () {
    final CalendarEvent event = _event(
      start: DateTime(2026, 12, 2, 9, 0),
      extraDates: <DateTime>[DateTime(2026, 12, 10, 9, 0)],
    );
    final List<DateTime> occurrences = event.occurrencesBetween(
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 31),
    );
    expect(_iso(occurrences), <String>['2026-12-02', '2026-12-10']);
  });

  test('toJson/fromJson round-trip preserves repeat settings', () {
    final CalendarEvent original = _event(
      start: DateTime(2026, 12, 2, 9, 0),
      repeat: EventRepeat.weekly,
      weekdays: <int>[DateTime.monday, DateTime.wednesday],
      skippedDates: <DateTime>[DateTime(2026, 12, 7)],
    );
    final CalendarEvent restored =
        CalendarEvent.fromJson(original.toJson());
    expect(restored.repeat, EventRepeat.weekly);
    expect(restored.weekdays, <int>[1, 3]);
    expect(restored.skippedDates.length, 1);
    expect(restored.occursOn(DateTime(2026, 12, 7)), isFalse);
  });
}
