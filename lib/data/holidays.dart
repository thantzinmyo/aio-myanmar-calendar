// Original Myanmar holiday data for AIO Myanmar Calendar.
//
// All entries were written from general knowledge of Myanmar public,
// religious and cultural holidays. Dates that move every year (Eid,
// Deepavali, Chinese New Year, Shan New Year) are listed with no fixed
// western or Myanmar date: their dates are announced annually and must
// not be guessed here.
//
// Myanmar months (as used by myanmar_calendar_dart, 1-12):
//   1 Tagu, 2 Kason, 3 Nayon, 4 Waso, 5 Wagaung, 6 Tawthalin,
//   7 Thadingyut, 8 Tazaungmon, 9 Natdaw, 10 Pyatho, 11 Tabodwe, 12 Tabaung
// A full-moon day is day 15 of the Myanmar month. The 1st waning day is
// day 16, so e.g. the 10th waning day of a month is day 25.

import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';

/// Kind of holiday, used for colouring / filtering in the UI.
enum HolidayType { public, religious, cultural, international, observance }

/// One holiday.
///
/// Exactly one of the two date forms is expected:
/// * [westernMonth]/[westernDay] — a fixed Gregorian date, or
/// * [myanmarMonth]/[myanmarDay] — a fixed Myanmar-calendar date.
///
/// Entries with neither form are variable-date holidays (Eid,
/// Deepavali, Chinese New Year, Shan New Year). They appear in
/// [allHolidays] for reference but are never returned by the
/// date-matching helpers.
class Holiday {
  final String id;
  final String nameMy;
  final String nameEn;
  final HolidayType type;
  final int? westernMonth;
  final int? westernDay;
  final int? myanmarMonth;
  final int? myanmarDay;
  final String descriptionMy;
  final String descriptionEn;

  const Holiday({
    required this.id,
    required this.nameMy,
    required this.nameEn,
    required this.type,
    this.westernMonth,
    this.westernDay,
    this.myanmarMonth,
    this.myanmarDay,
    this.descriptionMy = '',
    this.descriptionEn = '',
  });

  /// True when this holiday falls on a fixed western (Gregorian) date.
  bool get isWesternFixed => westernMonth != null && westernDay != null;

  /// True when this holiday falls on a fixed Myanmar-calendar date.
  bool get isMyanmarFixed => myanmarMonth != null && myanmarDay != null;

  /// True when the date moves every year and is announced annually.
  bool get isVariableDate => !isWesternFixed && !isMyanmarFixed;
}

/// Every holiday known to the app, in calendar order (western fixed
/// dates first, then Myanmar full-moon days, then other Myanmar dates,
/// then variable-date holidays).
const List<Holiday> allHolidays = <Holiday>[
  // ------------------------------------------------------------------
  // Fixed western (Gregorian) dates — public holidays.
  // ------------------------------------------------------------------
  Holiday(
    id: 'new-year-day',
    nameMy: 'နှစ်သစ်ကူးနေ့',
    nameEn: 'New Year Day',
    type: HolidayType.international,
    westernMonth: 1,
    westernDay: 1,
    descriptionMy: 'ခရစ်နှစ် နှစ်သစ်ကူးနေ့။',
    descriptionEn: 'The first day of the Gregorian new year.',
  ),
  Holiday(
    id: 'independence-day',
    nameMy: 'လွတ်လပ်ရေးနေ့',
    nameEn: 'Independence Day',
    type: HolidayType.public,
    westernMonth: 1,
    westernDay: 4,
    descriptionMy: '၁၉၄၈ ခုနှစ် ဇန်နဝါရီလ ၄ ရက်နေ့တွင် မြန်မာနိုင်ငံ လွတ်လပ်ရေးရရှိခဲ့သည်။',
    descriptionEn:
        'Myanmar gained independence on 4 January 1948. A public holiday.',
  ),
  Holiday(
    id: 'kachin-manau',
    nameMy: 'ကချင်မနောပွဲနေ့',
    nameEn: 'Kachin Manau Festival',
    type: HolidayType.cultural,
    westernMonth: 1,
    westernDay: 10,
    descriptionMy: 'ကချင်တိုင်းရင်းသားတို့၏ မနောပွဲတော်နေ့။',
    descriptionEn: 'Traditional festival day of the Kachin people.',
  ),
  Holiday(
    id: 'naga-new-year',
    nameMy: 'နာဂနှစ်သစ်ကူးနေ့',
    nameEn: 'Naga New Year Day',
    type: HolidayType.cultural,
    westernMonth: 1,
    westernDay: 15,
    descriptionMy: 'နာဂတိုင်းရင်းသားတို့၏ နှစ်သစ်ကူးနေ့။',
    descriptionEn: 'New Year festival of the Naga people.',
  ),
  Holiday(
    id: 'union-day',
    nameMy: 'ပြည်ထောင်စုနေ့',
    nameEn: 'Union Day',
    type: HolidayType.public,
    westernMonth: 2,
    westernDay: 12,
    descriptionMy: '၁၉၄၇ ခုနှစ် ပင်လုံစာချုပ်ကို အမှတ်ရသော ပြည်ထောင်စုနေ့။',
    descriptionEn:
        'Commemorates the 1947 Panglong Agreement. A public holiday.',
  ),
  Holiday(
    id: 'chin-national-day',
    nameMy: 'ချင်းအမျိုးသားနေ့',
    nameEn: 'Chin National Day',
    type: HolidayType.cultural,
    westernMonth: 2,
    westernDay: 20,
    descriptionMy: 'ချင်းတိုင်းရင်းသားတို့၏ အမျိုးသားနေ့။',
    descriptionEn: 'National day of the Chin people.',
  ),
  Holiday(
    id: 'peasants-day',
    nameMy: 'တောင်သူလယ်သမားနေ့',
    nameEn: 'Peasants Day',
    type: HolidayType.public,
    westernMonth: 3,
    westernDay: 2,
    descriptionMy: 'တောင်သူလယ်သမားများနေ့။',
    descriptionEn: 'Day honouring farmers and peasants. A public holiday.',
  ),
  Holiday(
    id: 'womens-day',
    nameMy: 'အပြည်ပြည်ဆိုင်ရာ အမျိုးသမီးများနေ့',
    nameEn: "International Women's Day",
    type: HolidayType.international,
    westernMonth: 3,
    westernDay: 8,
    descriptionMy: 'အပြည်ပြည်ဆိုင်ရာ အမျိုးသမီးများနေ့။',
    descriptionEn: "International Women's Day.",
  ),
  Holiday(
    id: 'armed-forces-day',
    nameMy: 'တပ်မတော်နေ့',
    nameEn: 'Armed Forces Day',
    type: HolidayType.public,
    westernMonth: 3,
    westernDay: 27,
    descriptionMy: 'တပ်မတော်နေ့။',
    descriptionEn: 'Armed Forces Day. A public holiday.',
  ),
  Holiday(
    id: 'thingyan-day-1',
    nameMy: 'သင်္ကြန်အကြိုနေ့',
    nameEn: 'Thingyan Day 1 (A-kyo)',
    type: HolidayType.public,
    westernMonth: 4,
    westernDay: 13,
    descriptionMy: 'မြန်မာ့ရိုးရာ သင်္ကြန်ပွဲတော် ပထမနေ့။',
    descriptionEn: 'First day of the Thingyan water festival.',
  ),
  Holiday(
    id: 'thingyan-day-2',
    nameMy: 'သင်္ကြန်အကျနေ့',
    nameEn: 'Thingyan Day 2 (A-kya)',
    type: HolidayType.public,
    westernMonth: 4,
    westernDay: 14,
    descriptionMy: 'မြန်မာ့ရိုးရာ သင်္ကြန်ပွဲတော် ဒုတိယနေ့။',
    descriptionEn: 'Second day of the Thingyan water festival.',
  ),
  Holiday(
    id: 'thingyan-day-3',
    nameMy: 'သင်္ကြန်အကြတ်နေ့',
    nameEn: 'Thingyan Day 3 (A-kyat)',
    type: HolidayType.public,
    westernMonth: 4,
    westernDay: 15,
    descriptionMy: 'မြန်မာ့ရိုးရာ သင်္ကြန်ပွဲတော် တတိယနေ့။',
    descriptionEn: 'Third day of the Thingyan water festival.',
  ),
  Holiday(
    id: 'thingyan-day-4',
    nameMy: 'သင်္ကြန်အတက်နေ့',
    nameEn: 'Thingyan Day 4 (A-tet)',
    type: HolidayType.public,
    westernMonth: 4,
    westernDay: 16,
    descriptionMy: 'မြန်မာ့ရိုးရာ သင်္ကြန်ပွဲတော် စတုတ္ထနေ့။',
    descriptionEn: 'Fourth day of the Thingyan water festival.',
  ),
  Holiday(
    id: 'myanmar-new-year',
    nameMy: 'မြန်မာ့နှစ်သစ်ကူးနေ့',
    nameEn: 'Myanmar New Year Day',
    type: HolidayType.public,
    westernMonth: 4,
    westernDay: 17,
    descriptionMy: 'မြန်မာ့နှစ်သစ်ကူးနေ့။ သင်္ကြန်ပြီးနောက် နှစ်သစ်ကို ကြိုဆိုသည်။',
    descriptionEn:
        'Myanmar New Year Day, the day after Thingyan. A public holiday.',
  ),
  Holiday(
    id: 'may-day',
    nameMy: 'အလုပ်သမားနေ့',
    nameEn: 'May Day',
    type: HolidayType.public,
    westernMonth: 5,
    westernDay: 1,
    descriptionMy: 'အပြည်ပြည်ဆိုင်ရာ အလုပ်သမားနေ့။',
    descriptionEn: 'International Workers Day. A public holiday.',
  ),
  Holiday(
    id: 'martyrs-day',
    nameMy: 'အာဇာနည်နေ့',
    nameEn: "Martyrs' Day",
    type: HolidayType.public,
    westernMonth: 7,
    westernDay: 19,
    descriptionMy: '၁၉၄၇ ခုနှစ် ဇူလိုင်လ ၁၉ ရက်နေ့တွင် ကျဆုံးခဲ့သော အာဇာနည်ခေါင်းဆောင်များကို အမှတ်ရသောနေ့။',
    descriptionEn:
        "Commemorates the leaders assassinated on 19 July 1947. "
        'A public holiday.',
  ),
  Holiday(
    id: 'christmas-day',
    nameMy: 'ခရစ္စမတ်နေ့',
    nameEn: 'Christmas Day',
    type: HolidayType.public,
    westernMonth: 12,
    westernDay: 25,
    descriptionMy: 'ခရစ္စမတ်နေ့။',
    descriptionEn: 'Christmas Day. A public holiday.',
  ),

  // ------------------------------------------------------------------
  // Full-moon days, by Myanmar month (day 15 of each month).
  // ------------------------------------------------------------------
  Holiday(
    id: 'full-moon-tagu',
    nameMy: 'တန်ခူးလပြည့်နေ့',
    nameEn: 'Full Moon Day of Tagu',
    type: HolidayType.religious,
    myanmarMonth: 1,
    myanmarDay: 15,
    descriptionMy: 'တန်ခူးလပြည့်နေ့။',
    descriptionEn: 'Full moon day of Tagu, the first Myanmar month.',
  ),
  Holiday(
    id: 'full-moon-kasone',
    nameMy: 'ကဆုန်လပြည့်နေ့',
    nameEn: 'Full Moon Day of Kasone',
    type: HolidayType.public,
    myanmarMonth: 2,
    myanmarDay: 15,
    descriptionMy: 'ကဆုန်လပြည့် ဗုဒ္ဓနေ့။ ဘုရားဖွား၊ ဘုရားဖြစ်တော်မူခြင်း၊ ပရိနိဗ္ဗာန်ပြုခြင်းတို့ကို အမှတ်ရသည်။',
    descriptionEn:
        'Full Moon Day of Kasone (Buddha Day): the birth, enlightenment '
        'and passing of the Buddha. A public holiday.',
  ),
  Holiday(
    id: 'full-moon-nayon',
    nameMy: 'နယုန်လပြည့်နေ့',
    nameEn: 'Full Moon Day of Nayon',
    type: HolidayType.religious,
    myanmarMonth: 3,
    myanmarDay: 15,
    descriptionMy: 'နယုန်လပြည့်နေ့။',
    descriptionEn: 'Full moon day of Nayon.',
  ),
  Holiday(
    id: 'full-moon-waso',
    nameMy: 'ဝါဆိုလပြည့်နေ့',
    nameEn: 'Full Moon Day of Waso',
    type: HolidayType.public,
    myanmarMonth: 4,
    myanmarDay: 15,
    descriptionMy: 'ဝါဆိုလပြည့် ဓမ္မစကြာနေ့။ ဝါဆိုသင်္ကန်းကပ်လှူပွဲနှင့် ဝါတွင်းကာလ အစဖြစ်သည်။',
    descriptionEn:
        'Full Moon Day of Waso (Dhamma Day), the start of Buddhist Lent. '
        'A public holiday.',
  ),
  Holiday(
    id: 'full-moon-wagaung',
    nameMy: 'ဝါခေါင်လပြည့်နေ့',
    nameEn: 'Full Moon Day of Wagaung',
    type: HolidayType.religious,
    myanmarMonth: 5,
    myanmarDay: 15,
    descriptionMy: 'ဝါခေါင်လပြည့် မေတ္တာအခါတော်နေ့။',
    descriptionEn: 'Full moon day of Wagaung (Metta Day).',
  ),
  Holiday(
    id: 'full-moon-tawthalin',
    nameMy: 'တော်သလင်းလပြည့်နေ့',
    nameEn: 'Full Moon Day of Tawthalin',
    type: HolidayType.religious,
    myanmarMonth: 6,
    myanmarDay: 15,
    descriptionMy: 'တော်သလင်းလပြည့်နေ့။',
    descriptionEn: 'Full moon day of Tawthalin.',
  ),
  Holiday(
    id: 'full-moon-thadingyut',
    nameMy: 'သီတင်းကျွတ်လပြည့်နေ့',
    nameEn: 'Full Moon Day of Thadingyut',
    type: HolidayType.public,
    myanmarMonth: 7,
    myanmarDay: 15,
    descriptionMy: 'သီတင်းကျွတ်လပြည့် အဘိဓမ္မာနေ့။ ဝါတွင်းကာလ ပြီးဆုံးသော နေ့ဖြစ်သည်။',
    descriptionEn:
        'Full Moon Day of Thadingyut (Abhidhamma Day), the end of '
        'Buddhist Lent. A public holiday.',
  ),
  Holiday(
    id: 'full-moon-tazaungmon',
    nameMy: 'တန်ဆောင်မုန်းလပြည့်နေ့',
    nameEn: 'Full Moon Day of Tazaungmon',
    type: HolidayType.public,
    myanmarMonth: 8,
    myanmarDay: 15,
    descriptionMy: 'တန်ဆောင်မုန်းလပြည့် တန်ဆောင်တိုင်မီးထွန်းပွဲတော်နေ့။',
    descriptionEn:
        'Full Moon Day of Tazaungmon (Tazaungdaing Festival of Lights). '
        'A public holiday.',
  ),
  Holiday(
    id: 'full-moon-natdaw',
    nameMy: 'နတ်တော်လပြည့်နေ့',
    nameEn: 'Full Moon Day of Natdaw',
    type: HolidayType.religious,
    myanmarMonth: 9,
    myanmarDay: 15,
    descriptionMy: 'နတ်တော်လပြည့်နေ့။',
    descriptionEn: 'Full moon day of Natdaw.',
  ),
  Holiday(
    id: 'full-moon-pyatho',
    nameMy: 'ပြာသိုလပြည့်နေ့',
    nameEn: 'Full Moon Day of Pyatho',
    type: HolidayType.religious,
    myanmarMonth: 10,
    myanmarDay: 15,
    descriptionMy: 'ပြာသိုလပြည့်နေ့။',
    descriptionEn: 'Full moon day of Pyatho.',
  ),
  Holiday(
    id: 'full-moon-tabodwe',
    nameMy: 'တပို့တွဲလပြည့်နေ့',
    nameEn: 'Full Moon Day of Tabodwe',
    type: HolidayType.religious,
    myanmarMonth: 11,
    myanmarDay: 15,
    descriptionMy: 'တပို့တွဲလပြည့် ထမနဲပွဲနေ့။',
    descriptionEn: 'Full moon day of Tabodwe (Htamane Festival).',
  ),
  Holiday(
    id: 'full-moon-tabaung',
    nameMy: 'တပေါင်းလပြည့်နေ့',
    nameEn: 'Full Moon Day of Tabaung',
    type: HolidayType.religious,
    myanmarMonth: 12,
    myanmarDay: 15,
    descriptionMy: 'တပေါင်းလပြည့်နေ့။',
    descriptionEn: 'Full moon day of Tabaung.',
  ),

  // ------------------------------------------------------------------
  // Other Myanmar-calendar dates.
  // ------------------------------------------------------------------
  Holiday(
    id: 'myanmar-national-day',
    nameMy: 'အမျိုးသားနေ့',
    nameEn: 'National Day',
    type: HolidayType.public,
    myanmarMonth: 8,
    myanmarDay: 25,
    descriptionMy: 'တန်ဆောင်မုန်းလဆုတ် ၁၀ ရက်နေ့ အမျိုးသားနေ့။',
    descriptionEn:
        'National Day, the 10th waning day of Tazaungmon. '
        'A public holiday.',
  ),
  Holiday(
    id: 'kayin-new-year',
    nameMy: 'ကရင်နှစ်သစ်ကူးနေ့',
    nameEn: 'Kayin New Year Day',
    type: HolidayType.public,
    myanmarMonth: 10,
    myanmarDay: 1,
    descriptionMy: 'ပြာသိုလဆန်း ၁ ရက်နေ့ ကရင်နှစ်သစ်ကူးနေ့။',
    descriptionEn:
        'Kayin New Year Day, the 1st waxing day of Pyatho. '
        'A public holiday.',
  ),
  Holiday(
    id: 'mon-national-day',
    nameMy: 'မွန်အမျိုးသားနေ့',
    nameEn: 'Mon National Day',
    type: HolidayType.cultural,
    myanmarMonth: 11,
    myanmarDay: 16,
    descriptionMy: 'တပို့တွဲလဆုတ် ၁ ရက်နေ့ မွန်အမျိုးသားနေ့။',
    descriptionEn:
        'Mon National Day, the 1st waning day of Tabodwe.',
  ),

  // ------------------------------------------------------------------
  // Variable-date holidays: no fixed date — announced annually.
  // ------------------------------------------------------------------
  Holiday(
    id: 'eid-al-fitr',
    nameMy: 'အီးဒ်နေ့ (ရမဿွာန်ပွဲတော်)',
    nameEn: 'Eid al-Fitr',
    type: HolidayType.public,
    descriptionMy: 'ရမဿွာန်လကုန်၍ ကျင်းပသော အီးဒ်ပွဲတော်။ ရက်စွဲနှစ်စဉ် ပြောင်းလဲသည်။',
    descriptionEn:
        'Festival marking the end of Ramadan. The date moves every year.',
  ),
  Holiday(
    id: 'eid-al-adha',
    nameMy: 'အီးဒ် အဒ်ဟာ',
    nameEn: 'Eid al-Adha',
    type: HolidayType.public,
    descriptionMy: 'အီးဒ် အဒ်ဟာ ပွဲတော်။ ရက်စွဲနှစ်စဉ် ပြောင်းလဲသည်။',
    descriptionEn: 'Eid al-Adha. The date moves every year.',
  ),
  Holiday(
    id: 'deepavali',
    nameMy: 'ဒီပဝလီနေ့',
    nameEn: 'Deepavali (Diwali)',
    type: HolidayType.public,
    descriptionMy: 'ဟိန္ဒူတို့၏ မီးထွန်းပွဲတော်။ ရက်စွဲနှစ်စဉ် ပြောင်းလဲသည်။',
    descriptionEn: 'Hindu festival of lights. The date moves every year.',
  ),
  Holiday(
    id: 'chinese-new-year',
    nameMy: 'တရုတ်နှစ်သစ်ကူးနေ့',
    nameEn: 'Chinese New Year',
    type: HolidayType.cultural,
    descriptionMy: 'တရုတ်နှစ်သစ်ကူးနေ့။ ရက်စွဲနှစ်စဉ် ပြောင်းလဲသည်။',
    descriptionEn: 'Chinese New Year. The date moves every year.',
  ),
  Holiday(
    id: 'shan-new-year',
    nameMy: 'ရှမ်းနှစ်သစ်ကူးနေ့',
    nameEn: 'Shan New Year Day',
    type: HolidayType.cultural,
    descriptionMy: 'ရှမ်းတိုင်းရင်းသားတို့၏ နှစ်သစ်ကူးနေ့။ ရက်စွဲနှစ်စဉ် ကြေညာသည်။',
    descriptionEn:
        'New Year Day of the Shan people. The date is announced annually.',
  ),
];

/// Holidays falling on the given western (Gregorian) date.
///
/// Western fixed-date holidays match [DateTime.month]/[DateTime.day];
/// Myanmar-date holidays are matched by converting [d] with
/// `MyanmarCalendar.fromWestern` and comparing the Myanmar month/day.
/// Variable-date holidays are never returned here. Returns an empty
/// list (never null) when there is no holiday.
List<Holiday> holidaysOnWestern(DateTime d) {
  final List<Holiday> result = <Holiday>[];

  for (final Holiday h in allHolidays) {
    if (h.isWesternFixed &&
        h.westernMonth == d.month &&
        h.westernDay == d.day) {
      result.add(h);
    }
  }

  // Myanmar-date holidays: convert once, then match.
  try {
    final MyanmarDateTime mc =
        MyanmarCalendar.fromWestern(d.year, d.month, d.day);
    for (final Holiday h in allHolidays) {
      if (h.isMyanmarFixed &&
          h.myanmarMonth == mc.myanmarMonth &&
          h.myanmarDay == mc.myanmarDay) {
        result.add(h);
      }
    }
  } catch (_) {
    // If the calendar engine is unavailable, western matches above
    // are still returned.
  }

  return result;
}

/// Holidays falling on the given Myanmar-calendar month/day
/// ([month] 1-12, [day] 1-30). Western fixed-date holidays are not
/// included, because a Myanmar date maps to a different western date
/// every year.
List<Holiday> holidaysOnMyanmar(int month, int day) {
  return allHolidays
      .where((Holiday h) =>
          h.isMyanmarFixed && h.myanmarMonth == month && h.myanmarDay == day)
      .toList();
}

/// All holidays in a western month, in date order. Each holiday that
/// falls in the month appears once, even if it is matched by both
/// forms (a holiday has only one form, so this is a safety net).
List<Holiday> holidaysInMonth(int year, int month) {
  if (month < 1 || month > 12) return <Holiday>[];
  final int daysInMonth = DateTime(year, month + 1, 0).day;
  final Map<String, Holiday> seen = <String, Holiday>{};
  for (int day = 1; day <= daysInMonth; day++) {
    for (final Holiday h in holidaysOnWestern(DateTime(year, month, day))) {
      seen[h.id] = h;
    }
  }
  return seen.values.toList();
}

/// True when [d] is a public holiday ([HolidayType.public]).
bool isPublicHoliday(DateTime d) {
  return holidaysOnWestern(d).any((Holiday h) => h.type == HolidayType.public);
}

/// Holidays in the [days] days starting at [from] (inclusive of the
/// start day). Each holiday appears once per date it falls on, in
/// chronological order. Returns an empty list when [days] <= 0.
List<Holiday> upcomingHolidays(DateTime from, int days) {
  if (days <= 0) return <Holiday>[];
  final List<Holiday> result = <Holiday>[];
  final DateTime start = DateTime(from.year, from.month, from.day);
  for (int i = 0; i < days; i++) {
    result.addAll(holidaysOnWestern(start.add(Duration(days: i))));
  }
  return result;
}

/// A long weekend: a run of days off (weekend days + holidays) that
/// contains at least one holiday and lasts 3+ days.
class LongWeekend {
  final DateTime start;
  final DateTime end;
  final List<Holiday> holidays;

  const LongWeekend({
    required this.start,
    required this.end,
    required this.holidays,
  });

  int get days => end.difference(start).inDays + 1;
}

/// Next occurrence of [h] on or after [now], or `null` for
/// variable-date holidays (Eid, Deepavali, Chinese New Year, Shan New
/// Year) — their date is announced annually and must never be guessed.
/// Callers must handle the `null` case explicitly.
DateTime? holidayNextDate(Holiday h, DateTime now) {
  if (h.isVariableDate) return null;
  if (h.westernMonth != null && h.westernDay != null) {
    var d = DateTime(now.year, h.westernMonth!, h.westernDay!);
    if (d.isBefore(DateTime(now.year, now.month, now.day))) {
      d = DateTime(now.year + 1, h.westernMonth!, h.westernDay!);
    }
    return d;
  }
  // Myanmar-date holidays: scan forward for the match.
  for (var i = 0; i < 400; i++) {
    final d = DateTime(now.year, now.month, now.day).add(Duration(days: i));
    if (holidaysOnWestern(d).any((x) => x.id == h.id)) return d;
  }
  return DateTime(now.year + 1, 1, 1);
}

/// Long weekends of [year]: maximal runs of Saturdays, Sundays and
/// holidays, at least 3 days long, containing at least one holiday.
/// Pure — tested in test/views_gaps_test.dart.
List<LongWeekend> longWeekends(int year) {
  final result = <LongWeekend>[];
  DateTime? runStart;
  var runHolidays = <Holiday>[];
  void closeRun(DateTime end) {
    if (runStart != null &&
        runHolidays.isNotEmpty &&
        end.difference(runStart!).inDays + 1 >= 3) {
      result.add(
        LongWeekend(start: runStart!, end: end, holidays: runHolidays),
      );
    }
    runStart = null;
    runHolidays = <Holiday>[];
  }

  var d = DateTime(year, 1, 1);
  final last = DateTime(year, 12, 31);
  while (!d.isAfter(last)) {
    final hs = holidaysOnWestern(d);
    final isOff = d.weekday == DateTime.saturday ||
        d.weekday == DateTime.sunday ||
        hs.isNotEmpty;
    if (isOff) {
      runStart ??= d;
      runHolidays.addAll(hs);
    } else {
      closeRun(d.subtract(const Duration(days: 1)));
    }
    d = d.add(const Duration(days: 1));
  }
  closeRun(last);
  return result;
}
