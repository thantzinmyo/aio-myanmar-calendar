// User calendar events with repeat expansion.
// Pure Dart: no Flutter imports, no I/O.

/// How an event repeats.
enum EventRepeat { none, daily, weekly, monthly, yearly }

/// What kind of event it is.
enum EventCategory { personal, work, study, religious, family, health, other }

/// How important the event is.
enum EventPriority { low, normal, high, urgent }

/// The five form categories and their colours (ARGB ints — the model
/// stays pure Dart, so the UI wraps them in [Color]).
///
/// Chosen to be distinct and readable as dots, bars and filled chips
/// on both light and dark surfaces:
/// personal blue, work purple, study brown, religious gold,
/// family green, health teal, other slate.
const Map<EventCategory, int> categoryColorValues = <EventCategory, int>{
  EventCategory.personal: 0xFF1976D2,
  EventCategory.work: 0xFF7B1FA2,
  EventCategory.study: 0xFF8D6E63,
  EventCategory.religious: 0xFFB8860B,
  EventCategory.family: 0xFF2E7D32,
  EventCategory.health: 0xFF00897B,
  EventCategory.other: 0xFF78909C,
};

/// The five categories the New Event form offers (single-select chips).
/// `study` and `other` still exist in the model for older saved events
/// but are not offered as form choices.
const List<EventCategory> formCategories = <EventCategory>[
  EventCategory.personal,
  EventCategory.work,
  EventCategory.religious,
  EventCategory.family,
  EventCategory.health,
];

/// A user-created calendar event.
///
/// [start] is the first occurrence (date + time). For a repeating event
/// the time of day of [start] is used for every generated occurrence.
/// [end] is the end of the first occurrence only; generated occurrences
/// keep the same duration (end - start) implicitly via [start].
class CalendarEvent {
  String id;
  String title;
  String? notes;
  DateTime start;
  DateTime? end;
  EventRepeat repeat;
  int repeatInterval;
  DateTime? repeatUntil;
  List<int> weekdays;
  List<DateTime> extraDates;
  List<DateTime> skippedDates;
  EventCategory category;
  EventPriority priority;
  String? location;
  List<String> tags;
  int reminderMinutesBefore;
  bool hasReminder;

  /// True when the event lasts the whole day (no start/end time).
  /// Older saved events have no key and load as false (timed).
  bool isAllDay;

  /// Per-event colour override (ARGB int). Null means "follow the
  /// category colour" ([categoryColorValues]).
  int? colorValue;

  CalendarEvent({
    required this.id,
    required this.title,
    this.notes,
    required this.start,
    this.end,
    this.repeat = EventRepeat.none,
    this.repeatInterval = 1,
    this.repeatUntil,
    List<int>? weekdays,
    List<DateTime>? extraDates,
    List<DateTime>? skippedDates,
    this.category = EventCategory.personal,
    this.priority = EventPriority.normal,
    this.location,
    List<String>? tags,
    this.reminderMinutesBefore = 15,
    this.hasReminder = false,
    this.isAllDay = false,
    this.colorValue,
  })  : weekdays = weekdays ?? <int>[],
        extraDates = extraDates ?? <DateTime>[],
        skippedDates = skippedDates ?? <DateTime>[],
        tags = tags ?? <String>[];

  // ------------------------------------------------------------------
  // JSON
  // ------------------------------------------------------------------

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'notes': notes,
      'start': start.toIso8601String(),
      'end': end?.toIso8601String(),
      'repeat': repeat.name,
      'repeatInterval': repeatInterval,
      'repeatUntil': repeatUntil?.toIso8601String(),
      'weekdays': weekdays,
      'extraDates':
          extraDates.map((DateTime d) => d.toIso8601String()).toList(),
      'skippedDates':
          skippedDates.map((DateTime d) => d.toIso8601String()).toList(),
      'category': category.name,
      'priority': priority.name,
      'location': location,
      'tags': tags,
      'reminderMinutesBefore': reminderMinutesBefore,
      'hasReminder': hasReminder,
      'isAllDay': isAllDay,
      'colorValue': colorValue,
    };
  }

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    EventRepeat parseRepeat(Object? value) {
      if (value is String) {
        return EventRepeat.values.firstWhere(
          (EventRepeat e) => e.name == value,
          orElse: () => EventRepeat.none,
        );
      }
      return EventRepeat.none;
    }

    EventCategory parseCategory(Object? value) {
      if (value is String) {
        return EventCategory.values.firstWhere(
          (EventCategory e) => e.name == value,
          orElse: () => EventCategory.personal,
        );
      }
      return EventCategory.personal;
    }

    EventPriority parsePriority(Object? value) {
      if (value is String) {
        return EventPriority.values.firstWhere(
          (EventPriority e) => e.name == value,
          orElse: () => EventPriority.normal,
        );
      }
      return EventPriority.normal;
    }

    List<int> parseIntList(Object? value) {
      if (value is List) {
        return value
            .map((Object? e) => e is int ? e : int.tryParse('$e') ?? 0)
            .where((int e) => e != 0)
            .toList();
      }
      return <int>[];
    }

    List<DateTime> parseDateList(Object? value) {
      if (value is List) {
        return value
            .map((Object? e) =>
                e is String ? DateTime.tryParse(e) : null)
            .whereType<DateTime>()
            .toList();
      }
      return <DateTime>[];
    }

    List<String> parseStringList(Object? value) {
      if (value is List) {
        return value.map((Object? e) => '$e').toList();
      }
      return <String>[];
    }

    DateTime? parseDate(Object? value) {
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final DateTime start =
        parseDate(json['start']) ?? DateTime.now();
    return CalendarEvent(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      notes: json['notes'] as String?,
      start: start,
      end: parseDate(json['end']),
      repeat: parseRepeat(json['repeat']),
      repeatInterval: json['repeatInterval'] is int
          ? json['repeatInterval'] as int
          : int.tryParse('${json['repeatInterval']}') ?? 1,
      repeatUntil: parseDate(json['repeatUntil']),
      weekdays: parseIntList(json['weekdays']),
      extraDates: parseDateList(json['extraDates']),
      skippedDates: parseDateList(json['skippedDates']),
      category: parseCategory(json['category']),
      priority: parsePriority(json['priority']),
      location: json['location'] as String?,
      tags: parseStringList(json['tags']),
      reminderMinutesBefore: json['reminderMinutesBefore'] is int
          ? json['reminderMinutesBefore'] as int
          : int.tryParse('${json['reminderMinutesBefore']}') ?? 15,
      hasReminder: json['hasReminder'] == true,
      // Migration-safe: old JSON has neither key.
      isAllDay: json['isAllDay'] == true,
      colorValue: json['colorValue'] is int
          ? json['colorValue'] as int
          : int.tryParse('${json['colorValue']}'),
    );
  }

  CalendarEvent copyWith({
    String? id,
    String? title,
    String? notes,
    DateTime? start,
    DateTime? end,
    EventRepeat? repeat,
    int? repeatInterval,
    DateTime? repeatUntil,
    List<int>? weekdays,
    List<DateTime>? extraDates,
    List<DateTime>? skippedDates,
    EventCategory? category,
    EventPriority? priority,
    String? location,
    List<String>? tags,
    int? reminderMinutesBefore,
    bool? hasReminder,
    bool? isAllDay,
    int? colorValue,
    bool clearColorValue = false,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      start: start ?? this.start,
      end: end ?? this.end,
      repeat: repeat ?? this.repeat,
      repeatInterval: repeatInterval ?? this.repeatInterval,
      repeatUntil: repeatUntil ?? this.repeatUntil,
      weekdays: weekdays ?? List<int>.from(this.weekdays),
      extraDates: extraDates ?? List<DateTime>.from(this.extraDates),
      skippedDates: skippedDates ?? List<DateTime>.from(this.skippedDates),
      category: category ?? this.category,
      priority: priority ?? this.priority,
      location: location ?? this.location,
      tags: tags ?? List<String>.from(this.tags),
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      hasReminder: hasReminder ?? this.hasReminder,
      isAllDay: isAllDay ?? this.isAllDay,
      colorValue:
          clearColorValue ? null : (colorValue ?? this.colorValue),
    );
  }

  /// The colour this event displays with: the per-event override when
  /// set, otherwise its category colour.
  int get effectiveColorValue =>
      colorValue ?? categoryColorValues[category] ?? 0xFF78909C;

  // ------------------------------------------------------------------
  // Repeat expansion
  // ------------------------------------------------------------------

  static const int maxOccurrences = 366;

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static DateTime _dateOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  static bool _isLeapYear(int year) {
    return year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  }

  static int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Occurrence [DateTime] for [day] keeping this event's time of day.
  DateTime _withStartTime(DateTime day) {
    return DateTime(
      day.year,
      day.month,
      day.day,
      start.hour,
      start.minute,
      start.second,
    );
  }

  bool _isSkipped(DateTime day) {
    return skippedDates.any((DateTime d) => _isSameDay(d, day));
  }

  bool _afterRepeatUntil(DateTime day) {
    if (repeatUntil == null) return false;
    return _dateOnly(day).isAfter(_dateOnly(repeatUntil!));
  }

  /// All occurrences whose date falls in [from]..[to] (inclusive, by
  /// calendar day), sorted ascending, at most [maxOccurrences] (366).
  ///
  /// * daily: every [repeatInterval] days from [start].
  /// * weekly: on [weekdays] (1 = Monday .. 7 = Sunday, as in
  ///   [DateTime.weekday]; empty means the weekday of [start]),
  ///   every [repeatInterval] weeks from the week of [start].
  /// * monthly: same day-of-month, clamped to the last day of shorter
  ///   months (31 Jan -> 28 Feb).
  /// * yearly: same month/day; 29 Feb becomes 28 Feb in non-leap years.
  /// * [extraDates] are always included (when in range); [skippedDates]
  ///   are always excluded; [repeatUntil] bounds the repeating series.
  List<DateTime> occurrencesBetween(DateTime from, DateTime to) {
    final DateTime fromDay = _dateOnly(from);
    final DateTime toDay = _dateOnly(to);
    if (toDay.isBefore(fromDay)) return <DateTime>[];

    final int interval = repeatInterval < 1 ? 1 : repeatInterval;
    final DateTime startDay = _dateOnly(start);

    // Use a map keyed by date-only so a base occurrence and an extra
    // date on the same day collapse to one entry.
    final Map<DateTime, DateTime> found = <DateTime, DateTime>{};

    void addIfInRange(DateTime day) {
      final DateTime key = _dateOnly(day);
      if (key.isBefore(fromDay) || key.isAfter(toDay)) return;
      if (_isSkipped(day)) return;
      if (_afterRepeatUntil(day)) return;
      found.putIfAbsent(key, () => _withStartTime(day));
    }

    switch (repeat) {
      case EventRepeat.none:
        addIfInRange(startDay);
        break;

      case EventRepeat.daily:
        DateTime cursor = startDay;
        // Jump forward to the first candidate on/after fromDay.
        if (cursor.isBefore(fromDay)) {
          final int diff = fromDay.difference(cursor).inDays;
          final int steps = diff ~/ interval;
          cursor = cursor.add(Duration(days: steps * interval));
          if (cursor.isBefore(fromDay)) {
            cursor = cursor.add(Duration(days: interval));
          }
        }
        while (!cursor.isAfter(toDay) && found.length < maxOccurrences) {
          if (_afterRepeatUntil(cursor)) break;
          addIfInRange(cursor);
          cursor = cursor.add(Duration(days: interval));
        }
        break;

      case EventRepeat.weekly:
        final Set<int> days = weekdays.isEmpty
            ? <int>{start.weekday}
            : weekdays.where((int w) => w >= 1 && w <= 7).toSet();
        if (days.isEmpty) {
          addIfInRange(startDay);
          break;
        }
        DateTime cursor = startDay.isBefore(fromDay) ? fromDay : startDay;
        while (!cursor.isAfter(toDay) && found.length < maxOccurrences) {
          if (_afterRepeatUntil(cursor)) break;
          if (cursor.isBefore(startDay)) {
            cursor = cursor.add(const Duration(days: 1));
            continue;
          }
          final int weeksSinceStart =
              cursor.difference(startDay).inDays ~/ 7;
          if (days.contains(cursor.weekday) &&
              weeksSinceStart % interval == 0) {
            addIfInRange(cursor);
          }
          cursor = cursor.add(const Duration(days: 1));
        }
        break;

      case EventRepeat.monthly:
        int k = 0;
        while (found.length < maxOccurrences) {
          final int totalMonths =
              (start.year * 12 + (start.month - 1)) + k * interval;
          final int year = totalMonths ~/ 12;
          final int month = totalMonths % 12 + 1;
          final int day =
              start.day.clamp(1, _daysInMonth(year, month));
          final DateTime candidate = DateTime(year, month, day);
          if (candidate.isAfter(toDay)) break;
          if (!_afterRepeatUntil(candidate)) {
            addIfInRange(candidate);
          } else {
            break;
          }
          k++;
          // Safety net against an unbounded loop.
          if (k > 1200) break;
        }
        break;

      case EventRepeat.yearly:
        int k = 0;
        while (found.length < maxOccurrences) {
          final int year = start.year + k * interval;
          int day = start.day;
          if (start.month == 2 && start.day == 29 && !_isLeapYear(year)) {
            day = 28;
          }
          final DateTime candidate = DateTime(year, start.month, day);
          if (candidate.isAfter(toDay)) break;
          if (!_afterRepeatUntil(candidate)) {
            addIfInRange(candidate);
          } else {
            break;
          }
          k++;
          if (k > 200) break;
        }
        break;
    }

    // Extra dates are explicit one-offs: include them in range even
    // if they fall outside the repeating series (but still skip any
    // date listed in skippedDates, and de-duplicate by day).
    for (final DateTime extra in extraDates) {
      final DateTime key = _dateOnly(extra);
      if (key.isBefore(fromDay) || key.isAfter(toDay)) continue;
      if (_isSkipped(extra)) continue;
      found.putIfAbsent(key, () {
        // Keep an explicit time if the extra date carries one,
        // otherwise use the event's usual time of day.
        if (extra.hour != 0 ||
            extra.minute != 0 ||
            extra.second != 0) {
          return extra;
        }
        return _withStartTime(extra);
      });
    }

    final List<DateTime> result = found.values.toList()
      ..sort((DateTime a, DateTime b) => a.compareTo(b));
    if (result.length > maxOccurrences) {
      return result.sublist(0, maxOccurrences);
    }
    return result;
  }

  /// True when this event occurs on the calendar day [day].
  bool occursOn(DateTime day) {
    final DateTime d = _dateOnly(day);
    return occurrencesBetween(d, d).isNotEmpty;
  }
}
