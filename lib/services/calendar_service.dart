import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';

/// One day's Myanmar calendar data, resolved through myanmar_calendar_dart.
///
/// All Myanmar strings here are Unicode (not Zawgyi).
///
/// NOTE on the engine API (myanmar_calendar_dart 3.0.3, verified against the
/// published package): `MyanmarCalendar.fromWestern` returns a
/// `MyanmarDateTime` (not a `MyanmarCalendar`). Its getters carry the data:
/// `myanmarYear/myanmarMonth/myanmarDay`, `phase` (MoonPhase enum),
/// `isSabbath`, `sabbath`, `astrologicalDays`, `allHolidays`, `yatyaza`,
/// `pyathada`, `nagahle`, `nakhat`, `yearName`, `sasanaYear`.
class MyanmarDay {
  final DateTime western;
  final int myanmarYear;
  final int myanmarMonth;
  final int myanmarDay;
  final int sasanaYear;
  final int fortnightDay;
  final String moonPhase; // 'waxing' | 'full' | 'waning' | 'new'
  final String sabbath; // '' | 'Sabbath' | 'Sabbath Eve'
  final List<String> astroDays;
  final List<String> holidays;
  final String yatyaza;
  final String pyathada;
  final String nagahle;
  final String nakhat;
  final String yearName;
  final String formattedMyanmar;
  final String formattedComplete;

  const MyanmarDay({
    required this.western,
    required this.myanmarYear,
    required this.myanmarMonth,
    required this.myanmarDay,
    required this.sasanaYear,
    required this.fortnightDay,
    required this.moonPhase,
    required this.sabbath,
    required this.astroDays,
    required this.holidays,
    required this.yatyaza,
    required this.pyathada,
    required this.nagahle,
    required this.nakhat,
    required this.yearName,
    required this.formattedMyanmar,
    required this.formattedComplete,
  });

  bool get isFullMoon => moonPhase == 'full';
  bool get isNewMoon => moonPhase == 'new';
  bool get isSabbath => sabbath == 'Sabbath';
}

/// Myanmar month names (Unicode).
const List<String> myanmarMonthNamesMy = <String>[
  'တန်ခူး', 'ကဆုန်', 'နယုန်', 'ဝါဆို', 'ဝါခေါင်', 'တော်သလင်း',
  'သီတင်းကျွတ်', 'တန်ဆောင်မုန်း', 'နတ်တော်', 'ပြာသို', 'တပို့တွဲ', 'တပေါင်း',
];

const List<String> myanmarMonthNamesEn = <String>[
  'Tagu', 'Kason', 'Nayon', 'Waso', 'Wagaung', 'Tawthalin',
  'Thadingyut', 'Tazaungmon', 'Natdaw', 'Pyatho', 'Tabodwe', 'Tabaung',
];

/// Thin wrapper around myanmar_calendar_dart so the UI never touches the
/// engine directly. Configured once for Myanmar language, UTC+6:30.
class CalendarService {
  static bool _configured = false;

  static void ensureConfigured() {
    if (_configured) return;
    MyanmarCalendar.configure(
      language: Language.myanmar,
      timezoneOffset: 6.5,
    );
    _configured = true;
  }

  static MyanmarDay dayFor(DateTime western) {
    ensureConfigured();
    final d = DateTime(western.year, western.month, western.day);
    final MyanmarDateTime t = MyanmarCalendar.fromWestern(d.year, d.month, d.day);
    final astroDays = <String>[
      ...t.astrologicalDays,
      if (t.isSabbath) 'ဥပုသ်',
    ];
    return MyanmarDay(
      western: d,
      myanmarYear: t.myanmarYear,
      myanmarMonth: t.myanmarMonth,
      myanmarDay: t.myanmarDay,
      sasanaYear: t.sasanaYear,
      fortnightDay: t.fortnightDay,
      moonPhase: _phaseLabel(t.phase),
      sabbath: t.sabbath,
      astroDays: astroDays,
      holidays: List<String>.from(t.allHolidays),
      yatyaza: t.yatyaza,
      pyathada: t.pyathada,
      nagahle: t.nagahle,
      nakhat: t.nakhat,
      yearName: t.yearName,
      formattedMyanmar: _safe(() => t.formatMyanmar('&y &M &P &ff')),
      formattedComplete: _safe(
        () => t.formatComplete(includeAstro: true, includeHolidays: true),
      ),
    );
  }

  static String _phaseLabel(MoonPhase phase) {
    switch (phase) {
      case MoonPhase.fullMoon:
        return 'full';
      case MoonPhase.newMoon:
        return 'new';
      case MoonPhase.waxing:
        return 'waxing';
      case MoonPhase.waning:
        return 'waning';
    }
  }

  static String _safe(String Function() f) {
    try {
      return f();
    } catch (_) {
      return '';
    }
  }

  /// Next full moon on or after [from] (searches up to 40 days).
  static DateTime? nextFullMoon(DateTime from) {
    for (var i = 0; i < 40; i++) {
      final d = DateTime(from.year, from.month, from.day).add(Duration(days: i));
      if (dayFor(d).isFullMoon) return d;
    }
    return null;
  }

  /// Next new moon on or after [from].
  static DateTime? nextNewMoon(DateTime from) {
    for (var i = 0; i < 40; i++) {
      final d = DateTime(from.year, from.month, from.day).add(Duration(days: i));
      if (dayFor(d).isNewMoon) return d;
    }
    return null;
  }

  /// Next Sabbath day on or after [from].
  static DateTime? nextSabbath(DateTime from) {
    for (var i = 0; i < 40; i++) {
      final d = DateTime(from.year, from.month, from.day).add(Duration(days: i));
      if (dayFor(d).isSabbath) return d;
    }
    return null;
  }

  /// Convert a Myanmar date back to Western. Returns null on invalid input.
  static DateTime? myanmarToWestern(int year, int month, int day) {
    ensureConfigured();
    try {
      final MyanmarDateTime t = MyanmarCalendar.fromMyanmar(year, month, day);
      return DateTime(t.westernYear, t.westernMonth, t.westernDay);
    } catch (_) {
      return null;
    }
  }

  /// Shan year for a western date, via the engine's complete date.
  static String shanYear(DateTime western) {
    ensureConfigured();
    try {
      final c = MyanmarCalendar.getCompleteDateFor(
        western.year,
        western.month,
        western.day,
      );
      return '${c.shan.year}';
    } catch (_) {
      return '';
    }
  }
}

/// Burmese name for a moon-phase label ('waxing' | 'full' | 'waning' | 'new').
String moonPhaseName(String phase) {
  switch (phase) {
    case 'full':
      return 'လပြည့်';
    case 'new':
      return 'လကွယ်';
    case 'waxing':
      return 'လဆန်း';
    case 'waning':
      return 'လဆုတ်';
    default:
      return phase;
  }
}
