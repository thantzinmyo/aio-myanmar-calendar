// Event storage (SharedPreferences) and timetable expansion.
// Pure logic: no Flutter widgets, no other I/O.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_event.dart';

/// Storage key for the JSON list of events.
const String kEventsStorageKey = 'aio_calendar_events_v1';

/// Persists [CalendarEvent]s in SharedPreferences as one JSON list.
class EventService {
  const EventService();

  Future<List<CalendarEvent>> loadAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(kEventsStorageKey);
    if (raw == null || raw.isEmpty) return <CalendarEvent>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <CalendarEvent>[];
      final List<CalendarEvent> events = decoded
          .whereType<Map<String, dynamic>>()
          .map(CalendarEvent.fromJson)
          .toList();
      events.sort(
          (CalendarEvent a, CalendarEvent b) => a.start.compareTo(b.start));
      return events;
    } catch (_) {
      return <CalendarEvent>[];
    }
  }

  Future<void> saveAll(List<CalendarEvent> events) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = jsonEncode(
      events.map((CalendarEvent e) => e.toJson()).toList(),
    );
    await prefs.setString(kEventsStorageKey, raw);
  }

  Future<void> add(CalendarEvent event) async {
    final List<CalendarEvent> events = await loadAll();
    events.removeWhere((CalendarEvent e) => e.id == event.id);
    events.add(event);
    await saveAll(events);
  }

  Future<void> update(CalendarEvent event) async {
    final List<CalendarEvent> events = await loadAll();
    final int index =
        events.indexWhere((CalendarEvent e) => e.id == event.id);
    if (index >= 0) {
      events[index] = event;
    } else {
      events.add(event);
    }
    await saveAll(events);
  }

  Future<void> delete(String id) async {
    final List<CalendarEvent> events = await loadAll();
    events.removeWhere((CalendarEvent e) => e.id == id);
    await saveAll(events);
  }

  /// Events occurring on the calendar day [day], sorted by start time.
  Future<List<CalendarEvent>> eventsOn(DateTime day) async {
    final List<CalendarEvent> events = await loadAll();
    final List<CalendarEvent> result =
        events.where((CalendarEvent e) => e.occursOn(day)).toList();
    result.sort((CalendarEvent a, CalendarEvent b) {
      final DateTime aNext = _firstOccurrenceOnOrAfter(a, day);
      final DateTime bNext = _firstOccurrenceOnOrAfter(b, day);
      return aNext.compareTo(bNext);
    });
    return result;
  }

  /// The earliest calendar day any saved event covers — its [start]
  /// day or any of its [CalendarEvent.extraDates], whichever is
  /// first. Null when no events are saved. The Events day strip
  /// scrolls back to this day so past events stay reachable.
  Future<DateTime?> earliestEventDate() async {
    final List<CalendarEvent> events = await loadAll();
    DateTime? earliest;
    for (final CalendarEvent event in events) {
      for (final DateTime d in <DateTime>[
        event.start,
        ...event.extraDates,
      ]) {
        final DateTime day = DateTime(d.year, d.month, d.day);
        if (earliest == null || day.isBefore(earliest)) {
          earliest = day;
        }
      }
    }
    return earliest;
  }

  /// Events with at least one occurrence in the [days] days starting
  /// at [from] (inclusive), sorted by their first occurrence in that
  /// window.
  Future<List<CalendarEvent>> upcoming(DateTime from, int days) async {
    if (days <= 0) return <CalendarEvent>[];
    final DateTime fromDay = DateTime(from.year, from.month, from.day);
    final DateTime toDay = fromDay.add(Duration(days: days - 1));
    final List<CalendarEvent> events = await loadAll();
    final List<CalendarEvent> result = <CalendarEvent>[];
    final Map<String, DateTime> firstOccurrence = <String, DateTime>{};
    for (final CalendarEvent event in events) {
      final List<DateTime> occurrences =
          event.occurrencesBetween(fromDay, toDay);
      if (occurrences.isNotEmpty) {
        result.add(event);
        firstOccurrence[event.id] = occurrences.first;
      }
    }
    result.sort((CalendarEvent a, CalendarEvent b) {
      final DateTime aFirst =
          firstOccurrence[a.id] ?? a.start;
      final DateTime bFirst =
          firstOccurrence[b.id] ?? b.start;
      final int byDate = aFirst.compareTo(bFirst);
      if (byDate != 0) return byDate;
      return a.start.compareTo(b.start);
    });
    return result;
  }

  static DateTime _firstOccurrenceOnOrAfter(CalendarEvent event, DateTime day) {
    final DateTime d = DateTime(day.year, day.month, day.day);
    final List<DateTime> occurrences =
        event.occurrencesBetween(d, d);
    if (occurrences.isNotEmpty) return occurrences.first;
    return event.start;
  }
}

/// A recurring weekly timetable entry (e.g. a class or work shift).
///
/// [weekdays] uses [DateTime.weekday] (1 = Monday .. 7 = Sunday).
/// [timeByWeekday] maps a weekday to a start time written "HH:mm"
/// (24-hour clock), e.g. `{1: '09:00', 3: '14:30'}`. A weekday listed
/// in [weekdays] but missing from [timeByWeekday] produces no event.
/// [everyNWeeks] is the repeat interval in weeks (1 = every week).
/// Occurrences run from [startDate] to [endDate] inclusive; when
/// [endDate] is null the expansion is capped at one year / 366 events.
class TimetableEntry {
  String id;
  String title;
  String? notes;
  List<int> weekdays;
  int everyNWeeks;
  DateTime startDate;
  DateTime? endDate;
  Map<int, String> timeByWeekday;
  EventCategory category;
  EventPriority priority;
  String? location;
  int reminderMinutesBefore;
  bool hasReminder;

  TimetableEntry({
    required this.id,
    required this.title,
    this.notes,
    List<int>? weekdays,
    this.everyNWeeks = 1,
    required this.startDate,
    this.endDate,
    Map<int, String>? timeByWeekday,
    this.category = EventCategory.personal,
    this.priority = EventPriority.normal,
    this.location,
    this.reminderMinutesBefore = 15,
    this.hasReminder = false,
  })  : weekdays = weekdays ?? <int>[],
        timeByWeekday = timeByWeekday ?? <int, String>{};

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'notes': notes,
      'weekdays': weekdays,
      'everyNWeeks': everyNWeeks,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'timeByWeekday': timeByWeekday
          .map((int k, String v) => MapEntry('$k', v)),
      'category': category.name,
      'priority': priority.name,
      'location': location,
      'reminderMinutesBefore': reminderMinutesBefore,
      'hasReminder': hasReminder,
    };
  }

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(Object? value) {
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final Map<int, String> times = <int, String>{};
    final Object? rawTimes = json['timeByWeekday'];
    if (rawTimes is Map) {
      rawTimes.forEach((Object? k, Object? v) {
        final int? weekday = int.tryParse('$k');
        if (weekday != null) times[weekday] = '$v';
      });
    }

    return TimetableEntry(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      notes: json['notes'] as String?,
      weekdays: json['weekdays'] is List
          ? (json['weekdays'] as List)
              .map((Object? e) => int.tryParse('$e') ?? 0)
              .where((int e) => e >= 1 && e <= 7)
              .toList()
          : <int>[],
      everyNWeeks: json['everyNWeeks'] is int
          ? json['everyNWeeks'] as int
          : int.tryParse('${json['everyNWeeks']}') ?? 1,
      startDate: parseDate(json['startDate']) ?? DateTime.now(),
      endDate: parseDate(json['endDate']),
      timeByWeekday: times,
      category: json['category'] is String
          ? EventCategory.values.firstWhere(
              (EventCategory e) => e.name == json['category'],
              orElse: () => EventCategory.personal,
            )
          : EventCategory.personal,
      priority: json['priority'] is String
          ? EventPriority.values.firstWhere(
              (EventPriority e) => e.name == json['priority'],
              orElse: () => EventPriority.normal,
            )
          : EventPriority.normal,
      location: json['location'] as String?,
      reminderMinutesBefore: json['reminderMinutesBefore'] is int
          ? json['reminderMinutesBefore'] as int
          : int.tryParse('${json['reminderMinutesBefore']}') ?? 15,
      hasReminder: json['hasReminder'] == true,
    );
  }

  TimetableEntry copyWith({
    String? id,
    String? title,
    String? notes,
    List<int>? weekdays,
    int? everyNWeeks,
    DateTime? startDate,
    DateTime? endDate,
    Map<int, String>? timeByWeekday,
    EventCategory? category,
    EventPriority? priority,
    String? location,
    int? reminderMinutesBefore,
    bool? hasReminder,
  }) {
    return TimetableEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      weekdays: weekdays ?? List<int>.from(this.weekdays),
      everyNWeeks: everyNWeeks ?? this.everyNWeeks,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      timeByWeekday:
          timeByWeekday ?? Map<int, String>.from(this.timeByWeekday),
      category: category ?? this.category,
      priority: priority ?? this.priority,
      location: location ?? this.location,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      hasReminder: hasReminder ?? this.hasReminder,
    );
  }
}

/// Parse a "HH:mm" time string. Returns null when malformed.
({int hour, int minute})? _parseTime(String value) {
  final List<String> parts = value.split(':');
  if (parts.length != 2) return null;
  final int? hour = int.tryParse(parts[0].trim());
  final int? minute = int.tryParse(parts[1].trim());
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return (hour: hour, minute: minute);
}

/// Expand a [TimetableEntry] into one [CalendarEvent] per occurrence
/// day, each a non-repeating event starting at the time given for its
/// weekday. The end of each generated event is one hour after its
/// start. At most 366 events are generated.
List<CalendarEvent> expandTimetable(TimetableEntry t) {
  final List<CalendarEvent> events = <CalendarEvent>[];
  final Set<int> days =
      t.weekdays.where((int w) => w >= 1 && w <= 7).toSet();
  if (days.isEmpty) return events;

  final int everyN = t.everyNWeeks < 1 ? 1 : t.everyNWeeks;
  final DateTime startDay =
      DateTime(t.startDate.year, t.startDate.month, t.startDate.day);
  final DateTime endDay = t.endDate != null
      ? DateTime(t.endDate!.year, t.endDate!.month, t.endDate!.day)
      : startDay.add(const Duration(days: 364));
  if (endDay.isBefore(startDay)) return events;

  DateTime cursor = startDay;
  while (!cursor.isAfter(endDay) && events.length < 366) {
    final int weeksSinceStart = cursor.difference(startDay).inDays ~/ 7;
    if (days.contains(cursor.weekday) && weeksSinceStart % everyN == 0) {
      final String? timeText = t.timeByWeekday[cursor.weekday];
      if (timeText != null) {
        final ({int hour, int minute})? parsed = _parseTime(timeText);
        if (parsed != null) {
          final DateTime start = DateTime(
            cursor.year,
            cursor.month,
            cursor.day,
            parsed.hour,
            parsed.minute,
          );
          final String suffix =
              '${start.year}${start.month.toString().padLeft(2, '0')}'
              '${start.day.toString().padLeft(2, '0')}';
          events.add(CalendarEvent(
            id: '${t.id}_$suffix',
            title: t.title,
            notes: t.notes,
            start: start,
            end: start.add(const Duration(hours: 1)),
            repeat: EventRepeat.none,
            category: t.category,
            priority: t.priority,
            location: t.location,
            reminderMinutesBefore: t.reminderMinutesBefore,
            hasReminder: t.hasReminder,
          ));
        }
      }
    }
    cursor = cursor.add(const Duration(days: 1));
  }
  return events;
}
