// Pure date helpers for the calendar UI. No imports, no I/O.

/// The date part of [d] only (midnight, local time).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// True when [a] and [b] fall on the same calendar day.
bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Whole days from [a] to [b], ignoring time of day.
/// Positive when [b] is after [a], negative when before.
int daysBetween(DateTime a, DateTime b) {
  return dateOnly(b).difference(dateOnly(a)).inDays;
}

/// True when [year] is a leap year (Gregorian rules).
bool isLeapYear(int year) {
  return year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
}

/// Number of days in [month] (1-12) of [year].
int daysInMonth(int year, int month) {
  return DateTime(year, month + 1, 0).day;
}

/// [d] shifted by [n] months, with the day clamped to the last day of
/// the target month (31 Jan + 1 month = 28 Feb in a non-leap year).
/// The time of day is preserved.
DateTime addMonths(DateTime d, int n) {
  final int totalMonths = (d.year * 12 + (d.month - 1)) + n;
  final int year = totalMonths ~/ 12;
  final int month = totalMonths % 12 + 1;
  final int day = d.day.clamp(1, daysInMonth(year, month));
  return DateTime(
    year,
    month,
    day,
    d.hour,
    d.minute,
    d.second,
    d.millisecond,
    d.microsecond,
  );
}

const List<String> _monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthNamesFull = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Short western date, e.g. "2 Dec 2026".
String formatWestern(DateTime d) {
  return '${d.day} ${_monthNames[d.month - 1]} ${d.year}';
}

/// Full western date, e.g. "2 December 2026".
String formatWesternLong(DateTime d) {
  return '${d.day} ${_monthNamesFull[d.month - 1]} ${d.year}';
}

/// All days to display for the month grid of [year]/[month].
///
/// The grid starts on [weekStart] (a [DateTime.weekday] value:
/// 1 = Monday, the default, or 7 = Sunday) and covers whole weeks,
/// so it returns 35 days when the month fits in 5 weeks and 42 days
/// when it needs 6 weeks. Days before/after the month are included,
/// as a calendar grid shows them.
List<DateTime> daysInMonthGrid(int year, int month, {int weekStart = 1}) {
  final int startWeekday = weekStart >= 1 && weekStart <= 7
      ? weekStart
      : DateTime.monday;
  final DateTime first = DateTime(year, month, 1);
  final int offset = (first.weekday - startWeekday + 7) % 7;
  final DateTime gridStart = first.subtract(Duration(days: offset));
  final int total = offset + daysInMonth(year, month);
  final int cellCount = total <= 35 ? 35 : 42;
  return List<DateTime>.generate(
    cellCount,
    (int i) => gridStart.add(Duration(days: i)),
  );
}
