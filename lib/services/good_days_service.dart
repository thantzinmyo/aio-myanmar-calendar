// Good days: days with an auspicious mark (ရက်ရာဇာ) and no inauspicious
// mark (ပြဿဒါး), from the calendar engine. Pure logic over
// CalendarService — no UI, no I/O.

import 'calendar_service.dart';

/// One good day in the coming window.
class GoodDay {
  final DateTime date;
  final MyanmarDay day;
  final String reasonMy;
  final String reasonEn;

  const GoodDay({
    required this.date,
    required this.day,
    required this.reasonMy,
    required this.reasonEn,
  });
}

/// True when [day] is a good day: it carries ရက်ရာဇာ (yatyaza) and
/// does not carry ပြဿဒါး (pyathada).
bool isGoodDay(MyanmarDay day) {
  final hasYatyaza = day.yatyaza.isNotEmpty ||
      day.astroDays.any((a) => a.contains('ရက်ရာဇာ'));
  final hasPyathada = day.pyathada.isNotEmpty ||
      day.astroDays.any((a) => a.contains('ပြဿဒါး'));
  return hasYatyaza && !hasPyathada;
}

/// Good days in the [days] days starting at [from] (inclusive),
/// in chronological order.
List<GoodDay> goodDaysInRange(DateTime from, int days) {
  if (days <= 0) return <GoodDay>[];
  final start = DateTime(from.year, from.month, from.day);
  final result = <GoodDay>[];
  for (var i = 0; i < days; i++) {
    final d = start.add(Duration(days: i));
    final day = CalendarService.dayFor(d);
    if (isGoodDay(day)) {
      result.add(GoodDay(
        date: d,
        day: day,
        reasonMy: 'ရက်ရာဇာ',
        reasonEn: 'Yatyaza (auspicious day)',
      ));
    }
  }
  return result;
}
