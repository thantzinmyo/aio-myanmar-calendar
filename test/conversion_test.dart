import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_calendar_dart/myanmar_calendar_dart.dart';

void main() {
  setUpAll(() {
    MyanmarCalendar.configure(
      language: Language.myanmar,
      timezoneOffset: 6.5,
    );
  });

  test('2026-12-02 is Myanmar 1388, month 8, day 23 (waning 8)', () {
    // Month day is 23; the fortnight day is 8 (လဆုတ် ၈ ရက်).
    // formatMyanmar() confirms: ၁၃၈၈ တန်ဆောင်မုန်း လဆုတ် ၀၈
    final MyanmarDateTime t = MyanmarCalendar.fromWestern(2026, 12, 2);
    expect(t.myanmarYear, 1388);
    expect(t.myanmarMonth, 8);
    expect(t.myanmarDay, 23);
    expect(t.fortnightDay, 8);
    expect(t.phase, MoonPhase.waning);
    expect(t.isSabbath, isTrue);
    expect(t.formatMyanmar(), contains('လဆုတ်'));
  });

  test('round-trip 2026-12-02 -> Myanmar -> western returns 2026-12-02', () {
    final MyanmarDateTime t = MyanmarCalendar.fromWestern(2026, 12, 2);
    final MyanmarDateTime back = MyanmarCalendar.fromMyanmar(
      t.myanmarYear,
      t.myanmarMonth,
      t.myanmarDay,
    );
    expect(back.westernYear, 2026);
    expect(back.westernMonth, 12);
    expect(back.westernDay, 2);
  });

  test('2024-01-04 is Myanmar year 1385, month 9, day 23', () {
    final MyanmarDateTime t = MyanmarCalendar.fromWestern(2024, 1, 4);
    expect(t.myanmarYear, 1385);
    expect(t.myanmarMonth, 9);
    expect(t.myanmarDay, 23);
  });

  test('round-trip for 2024-01-04 returns the same western date', () {
    final MyanmarDateTime t = MyanmarCalendar.fromWestern(2024, 1, 4);
    final MyanmarDateTime back = MyanmarCalendar.fromMyanmar(
      t.myanmarYear,
      t.myanmarMonth,
      t.myanmarDay,
    );
    expect(back.westernYear, 2024);
    expect(back.westernMonth, 1);
    expect(back.westernDay, 4);
  });
}
